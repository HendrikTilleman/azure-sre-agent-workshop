#requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateSet('orders', 'vm')]
    [string]$Lab,
    [ValidatePattern('^[a-zA-Z0-9_()-][a-zA-Z0-9_.()-]{0,89}(?<!\.)$')]
    [string]$ResourceGroup = "rg-sre-$Lab-$([guid]::NewGuid().ToString('N').Substring(0,8))",
    [hashtable]$ResourceNames = @{},
    [switch]$ReuseResourceGroup
)

$ErrorActionPreference = 'Stop'
if ($ReuseResourceGroup -and !$PSBoundParameters.ContainsKey('ResourceGroup')) {
    throw 'Specify the existing Lite lab group with -ResourceGroup.'
}

function Invoke-Azure {
    & az @args
    if ($LASTEXITCODE -ne 0) { throw "Azure CLI failed: az $($args[0]) $($args[1]). Check the error above." }
}

$template = Join-Path $PSScriptRoot $(if ($Lab -eq 'vm') { 'vm/worker.json' } else { 'orders.json' })
$parameters = (Get-Content -LiteralPath $template -Raw | ConvertFrom-Json -AsHashtable).parameters
$names = @{}
foreach ($key in $parameters.Keys) {
    if ($key -like '*Name') { $names[$key] = $parameters[$key].defaultValue }
}
foreach ($key in $ResourceNames.Keys) {
    if (!$names.ContainsKey($key)) { throw "Unknown name parameter for ${Lab}: $key" }
    $value = $ResourceNames[$key]
    if ($value -isnot [string] -or $value -notmatch '^[a-zA-Z0-9][a-zA-Z0-9_.-]*$' -or
        $value.Length -lt $parameters[$key].minLength -or $value.Length -gt $parameters[$key].maxLength) {
        throw "Invalid resource name for $key."
    }
    $names[$key] = $value
}
$group = $ResourceGroup
Write-Host "Azure SRE Agent Lite: $Lab"
Write-Host 'Use a dedicated lab subscription. This launcher uses an existing SRE Agent.'
$tenant = [guid]::Parse((Read-Host 'Azure tenant ID')).ToString()
Invoke-Azure login --tenant $tenant --use-device-code --output none
Invoke-Azure account list --query "[?tenantId=='$tenant' && state=='Enabled'].{Name:name,ID:id}" --output table
$subscription = [guid]::Parse((Read-Host 'Lab subscription ID')).ToString()
$account = Invoke-Azure account show --subscription $subscription --output json | ConvertFrom-Json
if ($account.id -ne $subscription -or $account.tenantId -ne $tenant -or $account.state -ne 'Enabled') {
    throw 'The selected subscription is not active in the requested tenant.'
}
$location = (Read-Host 'Azure region [westeurope]').Trim()
if (!$location) { $location = 'westeurope' }
if ($location -notmatch '^[a-z][a-z0-9]+$') { throw 'Use a region code such as westeurope.' }
$exists = Invoke-Azure group exists --subscription $subscription -n $group -o tsv
if ($ReuseResourceGroup) {
    if ($exists -ne 'true') { throw "Could not verify existing lab group $group." }
    $inventory = Invoke-Azure resource list --subscription $subscription -g $group --query '[].name' -o json | ConvertFrom-Json
    $conflicts = @($inventory | Where-Object { $_ -in $names.Values })
    if ($conflicts.Count) { throw "Choose unused lab resource names. Already present: $($conflicts -join ', ')" }
    Write-Host "Reusing $group. Existing agent access and role assignments will not be changed."
} elseif ($exists -ne 'false') {
    throw "Could not confirm that $group is unused. To add the other Lite lab, verify the group and specify -ReuseResourceGroup."
}

$identityId = if (!$ReuseResourceGroup) {
    (Read-Host 'Existing SRE Agent user-assigned identity resource ID [Enter to configure access manually]').Trim()
}
if ($identityId) {
    if ($identityId -notmatch "^/subscriptions/$subscription/resourceGroups/[^/]+/providers/Microsoft.ManagedIdentity/userAssignedIdentities/[^/]+$") {
        throw 'Use a user-assigned managed identity resource ID in the selected subscription.'
    }
    $identity = Invoke-Azure identity show --ids $identityId -o json | ConvertFrom-Json
    if ($identity.id -ne $identityId -or $identity.tenantId -ne $tenant -or !$identity.principalId) {
        throw 'Unable to verify the managed identity in this tenant.'
    }
}

Write-Host "`nBillable deployment: $($account.name) ($subscription) / $group / $location"
$autoKeys = $Lab -eq 'vm' -and $ResourceNames.Count -eq 0
if ($autoKeys) {
    Write-Host "VM: $($names.vmName). Azure CLI names the supporting resources."
} else {
    foreach ($key in $names.Keys) { Write-Host "${key}: $($names[$key])" }
}
if ($Lab -eq 'vm') {
    $vmSize = $parameters.vmSize.defaultValue
    Write-Host "Ubuntu 22.04 $vmSize, disk, network, Standard public IP, no SSH allow rule."
    if ($autoKeys) {
        Write-Host 'Azure CLI generates local SSH keys if absent.'
    } else {
        $publicKey = (Read-Host 'OpenSSH public key for the custom VM template').Trim()
        if ($publicKey -notmatch '^ssh-(rsa|ed25519) [A-Za-z0-9+/]+=*($| )') { throw 'Expected an OpenSSH public key.' }
    }
} else {
    Write-Host 'Consumption Logic App running once per minute and a Sev2 failed-run metric alert.'
}
if ($identityId) { Write-Host "Grant Reader on this new group only to $identityId ($($identity.principalId))." }
if ((Read-Host 'Type DEPLOY to create these resources') -cne 'DEPLOY') {
    Write-Host 'Cancelled. No Azure resources created.'
    return
}

Write-Host "If setup fails, inspect $group before retrying. Partial resources can incur charges."
if (!$ReuseResourceGroup) {
    Invoke-Azure group create --subscription $subscription -n $group -l $location -o none
}
if ($autoKeys) {
    $bootstrap = Join-Path $PSScriptRoot 'vm/bootstrap.sh'
    $network = @()
    if ($ReuseResourceGroup) {
        $network = @('--vnet-name', $names.vnetName, '--subnet', $names.subnetName,
            '--nsg', $names.nsgName, '--public-ip-address', $names.publicIpName, '--os-disk-name', $names.osDiskName)
    }
    Invoke-Azure vm create --subscription $subscription -g $group -n $names.vmName `
        --image Ubuntu2204 --size $vmSize --admin-username labadmin --generate-ssh-keys `
        --location $location @network --nsg-rule NONE --public-ip-sku Standard --storage-sku StandardSSD_LRS `
        --custom-data $bootstrap --output none
} else {
    $overrides = @("location=$location", 'createAgent=false')
    $overrides += @(foreach ($key in $ResourceNames.Keys) { "$key=$($names[$key])" })
    if ($Lab -eq 'vm') { $overrides += "sshPublicKey=$publicKey" }
    Invoke-Azure deployment group create --subscription $subscription -g $group -n "lite-$Lab-start" `
        --mode Incremental --template-file $template --parameters @overrides --query properties.outputs -o json
}
if ($identityId) {
    Invoke-Azure role assignment create --subscription $subscription --role Reader `
        --assignee-object-id $identity.principalId --assignee-principal-type ServicePrincipal `
        --scope "/subscriptions/$subscription/resourceGroups/$group" -o none
} else {
    Write-Host "Verify the SRE Agent has read access to $group before investigating."
}
Write-Host "`nDeployment complete. Use these commands in PowerShell from the repository root:"
Write-Host "az account set --subscription $subscription"
if ($Lab -eq 'vm') {
    Write-Host "`$vmGroup = '$group'; `$vm = '$($names.vmName)'"
    Write-Host 'Continue at Check the worker in lite/vm/README.md. Wait for cloud-init to finish.'
} else {
    Write-Host "`$rg = '$group'; `$workflowName = '$($names.workflowName)'"
    Write-Host "Use alert rule $($names.alertName) in your response plan."
    Write-Host 'Continue at Check agent access in lite/README.md.'
}
