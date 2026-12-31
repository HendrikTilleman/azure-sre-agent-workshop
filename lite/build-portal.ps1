#requires -Version 7.0
$ErrorActionPreference = 'Stop'
foreach ($lab in 'orders','webapp') {
    $folder = if ($lab -eq 'webapp') { Join-Path $PSScriptRoot 'webapp' } else { $PSScriptRoot }
    $template = Join-Path $folder "$lab.json"
    az bicep build --file (Join-Path $folder 'main.bicep') --outfile $template
    if ($LASTEXITCODE) { throw "Compilation failed: $lab" }
    $params = (Get-Content $template -Raw | ConvertFrom-Json -AsHashtable).parameters
    $newGroup = "equals(resourceGroup().mode, 'New')"
    $outputs = [ordered]@{location='[location()]'; createAgent="[if($newGroup, basics('createAgent'), false)]"}
    $fields = foreach ($entry in $params.GetEnumerator()) {
        $key = $entry.Key
        if ($key -in 'location','createAgent') { continue }
        $p = $entry.Value
        $label = $key -creplace '([A-Z])',' $1'
        $field = [ordered]@{
            name=$key; type='Microsoft.Common.TextBox'
            label=$label.Substring(0,1).ToUpper()+$label.Substring(1).ToLower()
            defaultValue=[string]$p.defaultValue
            constraints=@{required=$true}
        }
        if ($key -eq 'agentPrefix') {
            $field.visible = "[$newGroup]"
            $field.constraints.regex = '^[a-z][a-z0-9]{2,11}$'
            $field.constraints.validationMessage = 'Use 3-12 lowercase letters or digits, starting with a letter.'
            $field.toolTip = 'A resource-group-specific suffix is added to avoid collisions.'
        } elseif ($lab -eq 'webapp') {
            if ($key -eq 'appName') {
                $field.label = 'Web app name prefix'
                $field.toolTip = $p.metadata.description
            }
            $field.constraints.regex = "^[a-z0-9][a-z0-9-]{$($p.minLength-2),$($p.maxLength-2)}[a-z0-9]$"
            $field.constraints.validationMessage = "Use $($p.minLength)-$($p.maxLength) lowercase letters, digits or hyphens. Start and end with a letter or digit."
        } elseif ($p.maxLength) {
            $field.constraints.regex = "^[A-Za-z0-9][A-Za-z0-9-]{$($p.minLength-1),$($p.maxLength-1)}$"
            $field.constraints.validationMessage = "Use $($p.minLength)-$($p.maxLength) letters, digits or hyphens, starting with a letter or digit."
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
            config=@{isWizard=$true; basics=@{
                description="SRE Agent Lite: $lab. Select your existing Lite lab group to add only this workload, or create a new group. Check for name conflicts. New agents run in Sweden Central and require role assignment permissions. Azure charges apply."
                resourceGroup=@{allowExisting=$true}
            }}
            basics=@(@{
                name='createAgent'; type='Microsoft.Common.CheckBox'
                label='Create a billable Azure SRE Agent in Review mode'
                visible="[$newGroup]"
                defaultValue=$true
                toolTip='Clear to deploy the workload only and configure an existing agent manually.'
            })
            steps=@(@{name='workload'; label='Lab settings'; elements=@($fields)})
            outputs=$outputs
        }
    }
    $ui | ConvertTo-Json -Depth 20 | Set-Content (Join-Path $folder 'createUiDefinition.json') -Encoding utf8
}
