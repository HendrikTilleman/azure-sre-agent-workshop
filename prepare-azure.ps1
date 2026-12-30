# Prepare local files only. Does not sign in to Azure or start a deployment.
#requires -Version 7.0
$ErrorActionPreference = 'Stop'
$revision = '6be48cb3f7e4a49aee65cb08318b02abdc83a7a6'
$folder = Join-Path $PSScriptRoot 'azure-monitor-lab'
if (Test-Path -LiteralPath $folder) {
    throw "Not overwriting $folder. Preserve your config and use a fresh workshop folder. See AZURE.md."
}
git clone --quiet --no-checkout https://github.com/Azure-Samples/azure-monitor-lab.git $folder
if ($LASTEXITCODE -ne 0) { throw 'Could not clone the public lab.' }
git -C $folder checkout --quiet --detach $revision
if ($LASTEXITCODE -ne 0) { throw "Could not check out $revision." }
foreach ($item in 'scripts\deploy.ps1','scripts\setup-sre-agent.ps1','scripts\teardown.ps1','lab.config.json.example') {
    if (-not (Test-Path -LiteralPath (Join-Path $folder $item) -PathType Leaf)) {
        throw "Missing required lab file: $item"
    }
}
$config = Get-Content -LiteralPath (Join-Path $folder 'lab.config.json.example') -Raw | ConvertFrom-Json
$config.advancedConfiguration.stageToggles.enableStageSreAgent = $true
$config | ConvertTo-Json -Depth 100 | Set-Content -LiteralPath (Join-Path $folder 'lab.config.json') -Encoding utf8
Write-Host "Prepared Azure-Samples/azure-monitor-lab at $revision with the SRE Agent stage enabled."
Write-Host "Nothing deployed. Edit $folder\lab.config.json and follow the instructor preflight in AZURE.md."
