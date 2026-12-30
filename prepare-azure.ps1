# Fetch only. Does not sign in to Azure, assign roles or start a deployment.
#requires -Version 7.0
$ErrorActionPreference = 'Stop'
$revision = 'a8c2d9d5e7f087a971dc400bdbd5eca17ff949f7'
$folder = Join-Path $PSScriptRoot 'azure-monitor-lab'
if (Test-Path -LiteralPath $folder) {
    throw "Not overwriting $folder. Use a fresh copy of this workshop or verify the existing checkout."
}
git clone --quiet --no-checkout https://github.com/HendrikTilleman/azure-monitor-lab.git $folder
if ($LASTEXITCODE -ne 0) { throw 'Could not clone the public lab.' }
git -C $folder checkout --quiet --detach $revision
if ($LASTEXITCODE -ne 0) { throw "Could not check out $revision." }
foreach ($item in 'scripts\deploy.ps1','scripts\setup-sre-agent.ps1','scripts\teardown.ps1','lab.config.json.example') {
    if (-not (Test-Path -LiteralPath (Join-Path $folder $item) -PathType Leaf)) {
        throw "Missing required lab file: $item"
    }
}
Copy-Item -LiteralPath (Join-Path $folder 'lab.config.json.example') -Destination (Join-Path $folder 'lab.config.json')
Write-Host "Prepared $revision. No Azure changes. Follow AZURE.md before proceeding."
