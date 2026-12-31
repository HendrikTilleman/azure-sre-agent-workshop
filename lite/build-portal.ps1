#requires -Version 7.0
$ErrorActionPreference = 'Stop'
foreach ($lab in 'orders','worker') {
    $vm = $lab -eq 'worker'
    $folder = if ($vm) { Join-Path $PSScriptRoot 'vm' } else { $PSScriptRoot }
    $template = Join-Path $folder "$lab.json"
    az bicep build --file (Join-Path $folder 'main.bicep') --outfile $template
    if ($LASTEXITCODE) { throw "Compilation failed: $lab" }
    $params = (Get-Content $template -Raw | ConvertFrom-Json -AsHashtable).parameters
    $outputs = [ordered]@{location='[location()]'; createAgent="[basics('createAgent')]"}
    $fields = foreach ($entry in $params.GetEnumerator()) {
        $key = $entry.Key
        if ($key -in 'location','createAgent') { continue }
        $p = $entry.Value
        if ($key -eq 'sshPublicKey') {
            $outputs[$key] = "[steps('workload').vmCredentials.sshPublicKey]"
            [ordered]@{
                name='vmCredentials'
                type='Microsoft.Compute.CredentialsCombo'
                osPlatform='Linux'
                label=[ordered]@{
                    authenticationType='Authentication type'
                    sshPublicKey='SSH public key'
                }
                defaultValue=[ordered]@{
                    authenticationType='sshPublicKey'
                    generateNewSshKey=$true
                    sshKeyName='sre-orders-vm-key'
                }
                constraints=@{required=$true}
                options=@{hidePassword=$true}
            }
            continue
        }
        $label = $key -creplace '([A-Z])',' $1'
        $field = [ordered]@{
            name=$key; type='Microsoft.Common.TextBox'
            label=$label.Substring(0,1).ToUpper()+$label.Substring(1).ToLower()
            defaultValue=[string]$p.defaultValue
            constraints=@{required=$true}
        }
        if ($key -eq 'agentPrefix') {
            $field.constraints.regex = '^[a-z][a-z0-9]{2,11}$'
            $field.constraints.validationMessage = 'Use 3-12 lowercase letters or digits, starting with a letter.'
            $field.toolTip = 'A resource-group-specific suffix is added to avoid collisions.'
        } elseif ($p.maxLength) {
            $field.constraints.regex = "^[A-Za-z0-9][A-Za-z0-9-]{$($p.minLength-1),$($p.maxLength-1)}$"
            $field.constraints.validationMessage = "Use $($p.minLength)-$($p.maxLength) letters, digits or hyphens, starting with a letter or digit."
        }
        $outputs[$key] = "[steps('workload').$key]"
        $field
    }
    $ui = [ordered]@{
        '$schema'='https://schema.management.azure.com/schemas/0.1.2-preview/CreateUIDefinition.MultiVm.json#'
        handler='Microsoft.Azure.CreateUIDef'; version='0.1.2-preview'
        parameters=[ordered]@{
            config=@{isWizard=$true; basics=@{
                description="SRE Agent Lite: $lab. Use a new disposable resource group. Azure charges apply. New agents and monitoring resources run in Sweden Central and require role assignment permissions."
                resourceGroup=@{allowExisting=$false}
            }}
            basics=@(@{
                name='createAgent'; type='Microsoft.Common.CheckBox'
                label='Create a billable Azure SRE Agent in Review mode'
                defaultValue=$true
                toolTip='Clear to deploy the workload only and configure an existing agent manually.'
            })
            steps=@(@{name='workload'; label='Lab settings'; elements=@($fields)})
            outputs=$outputs
        }
    }
    $ui | ConvertTo-Json -Depth 20 | Set-Content (Join-Path $folder 'createUiDefinition.json') -Encoding utf8
}
