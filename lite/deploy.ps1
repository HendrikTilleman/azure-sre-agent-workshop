#requires -Version 7.0
[CmdletBinding()]
param(
    [ValidateSet('orders', 'vm')]
    [string]$Lab = $env:SRE_LAB
)

$ErrorActionPreference = 'Stop'
if ($Lab -notin 'orders','vm') { throw 'Specify -Lab orders or -Lab vm.' }

function Invoke-Azure {
    & az @args
    if ($LASTEXITCODE -ne 0) { throw "Azure CLI failed: az $($args[0]) $($args[1]). Check the error above." }
}

Write-Host "Azure SRE Agent Lite: $Lab"
Write-Host 'Use a dedicated lab subscription. The SRE Agent is separate from this workload.'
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
$group = "rg-sre-$Lab-$([guid]::NewGuid().ToString('N').Substring(0,8))"
if ((Invoke-Azure group exists --subscription $subscription -n $group -o tsv) -ne 'false') {
    throw "Could not confirm that $group is unused."
}

$identityId = (Read-Host 'Existing SRE Agent user-assigned identity resource ID [Enter to configure access manually]').Trim()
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
if ($Lab -eq 'vm') {
    Write-Host 'Ubuntu 22.04 Standard_B1s, disk, network, Standard public IP, no SSH allow rule.'
    Write-Host 'Installs the order worker via cloud-init. Azure CLI generates local SSH keys if absent.'
} else {
    Write-Host 'Consumption Logic App running once per minute and a Sev2 failed-run metric alert.'
}
if ($identityId) { Write-Host "Grant Reader on this new group only to $identityId ($($identity.principalId))." }
if ((Read-Host 'Type DEPLOY to create these resources') -cne 'DEPLOY') {
    Write-Host 'Cancelled. No Azure resources created.'
    return
}

Write-Host "If setup fails, inspect $group before retrying. Partial resources can incur charges."
Invoke-Azure group create --subscription $subscription -n $group -l $location -o none
if ($Lab -eq 'vm') {
    $bootstrap = Join-Path $PSScriptRoot 'vm/bootstrap.sh'
    Invoke-Azure vm create --subscription $subscription -g $group -n sre-orders-vm `
        --image Ubuntu2204 --size Standard_B1s --admin-username labadmin --generate-ssh-keys `
        --nsg-rule NONE --public-ip-sku Standard --storage-sku StandardSSD_LRS `
        --custom-data $bootstrap --output none
} else {
    $template = Join-Path $PSScriptRoot 'main.bicep'
    Invoke-Azure deployment group create --subscription $subscription -g $group -n lite-start `
        --template-file $template --query properties.outputs -o json
}
if ($identityId) {
    Invoke-Azure role assignment create --subscription $subscription --role Reader `
        --assignee-object-id $identity.principalId --assignee-principal-type ServicePrincipal `
        --scope "/subscriptions/$subscription/resourceGroups/$group" -o none
} else {
    Write-Host "Add read access to $group in the SRE Agent portal before investigating."
}
Write-Host "`nDeployment complete. Use these commands in PowerShell from the repository root:"
Write-Host "az account set --subscription $subscription"
if ($Lab -eq 'vm') {
    Write-Host "`$vmGroup = '$group'; `$vm = 'sre-orders-vm'"
    Write-Host 'Continue at Check the worker in lite/vm/README.md. Wait for cloud-init to finish.'
} else {
    Write-Host "`$rg = '$group'"
    Write-Host 'Continue at Check agent access in lite/README.md.'
}
