#requires -Version 7.0
$ErrorActionPreference = 'Stop'
function Build-Storefront {
    $lab = 'webapp'
    $folder = Join-Path $PSScriptRoot 'webapp'
    $template = Join-Path $folder "$lab.json"
    az bicep build --file (Join-Path $folder 'main.bicep') --outfile $template
    if ($LASTEXITCODE) { throw "Compilation failed: $lab" }
    $params = (Get-Content $template -Raw | ConvertFrom-Json -AsHashtable).parameters
    $newGroup = "equals(resourceGroup().mode, 'New')"
    $createAgent = "if($newGroup, basics('createAgent'), false)"
    $outputs = [ordered]@{
        location='[location()]'
        createAgent="[$createAgent]"
        connectAzureMonitor="[if($createAgent, basics('connectAzureMonitor'), false)]"
        enableFulfilment="[basics('enableFulfilment')]"
    }
    $fields = foreach ($entry in $params.GetEnumerator()) {
        $key = $entry.Key
        if ($key -in 'location','createAgent','connectAzureMonitor','enableFulfilment') { continue }
        $p = $entry.Value
        $label = $key -creplace '([A-Z])',' $1'
        $field = [ordered]@{
            name=$key; type='Microsoft.Common.TextBox'
            label=$label.Substring(0,1).ToUpper()+$label.Substring(1).ToLower()
            defaultValue=[string]$p.defaultValue
            constraints=[ordered]@{required=$true}
        }
        if ($key -eq 'agentPrefix') {
            $field.visible = "[$newGroup]"
            $field.constraints.regex = '^[a-z][a-z0-9]{2,11}$'
            $field.constraints.validationMessage = 'Use 3-12 lowercase letters or digits, starting with a letter.'
            $field.toolTip = 'A resource-group-specific suffix is added to avoid collisions.'
        } else {
            if ($key -eq 'appName') {
                $field.label = 'Web app name prefix'
                $field.toolTip = $p.metadata.description
            }
            $field.constraints.regex = "^[a-z0-9][a-z0-9-]{$($p.minLength-2),$($p.maxLength-2)}[a-z0-9]$"
            $field.constraints.validationMessage = "Use $($p.minLength)-$($p.maxLength) lowercase letters, digits or hyphens. Start and end with a letter or digit."
        }
        $outputs[$key] = if ($key -eq 'agentPrefix') {
            "[if($newGroup, steps('workload').agentPrefix, '$($p.defaultValue)')]"
        } else { "[steps('workload').$key]" }
        $field
    }
    $ui = [ordered]@{
        '$schema'='https://schema.management.azure.com/schemas/0.1.2-preview/CreateUIDefinition.MultiVm.json#'
        handler='Microsoft.Azure.CreateUIDef'; version='0.1.2-preview'
        parameters=[ordered]@{
            config=[ordered]@{basics=[ordered]@{
                description="Parcel & Pine. Use a fresh lab group or an unused storefront name in a dedicated group. Existing groups skip agent creation. New agents run in Sweden Central. Azure charges apply. For automatic investigation, connect Azure Monitor and configure Review response plans after deployment."
                resourceGroup=@{allowExisting=$true}
            }; isWizard=$true}
            basics=@([ordered]@{
                type='Microsoft.Common.CheckBox'; name='createAgent'
                label='Create a billable Azure SRE Agent in Review mode'
                visible="[$newGroup]"
                defaultValue=$true
                toolTip='Clear to deploy the workload only and configure an existing agent manually.'
            }, [ordered]@{
                type='Microsoft.Common.CheckBox'; name='connectAzureMonitor'
                label='Connect Azure Monitor and grant Monitoring Contributor on this subscription'
                visible="[$createAgent]"
                defaultValue=$false
                toolTip='Only for an approved lab subscription. Grants the system identity monitoring write access across the subscription. Requires subscription role assignment and deployment rights. Create the response plan in SRE Agent after deployment.'
            },[ordered]@{
                type='Microsoft.Common.CheckBox'; name='enableFulfilment'
                label='Add Parcel & Pine fulfilment (Storage, Logic App and workload data roles)'
                defaultValue=$false
                toolTip=$params.enableFulfilment.metadata.description
            })
            steps=@([ordered]@{name='workload'; label='Lab settings'; elements=@($fields)})
            outputs=$outputs
        }
    }
    $ui | ConvertTo-Json -Depth 20 | Set-Content (Join-Path $folder 'createUiDefinition.json') -Encoding utf8
}
Build-Storefront
