param([string]$OutputDirectory)
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
if (-not $OutputDirectory) { $OutputDirectory = Join-Path $projectRoot 'build/guest' }
$null = New-Item -ItemType Directory -Path $OutputDirectory -Force
$guestOutput = (Resolve-Path -LiteralPath $OutputDirectory).Path
if (Get-ChildItem -LiteralPath $guestOutput -Force | Select-Object -First 1) { throw 'Choose an empty output folder; existing guest data will not be overwritten.' }
function Invoke-DockerChecked([string[]]$Arguments) {
    & docker @Arguments
    if ($LASTEXITCODE -ne 0) { throw "Docker command failed: $($Arguments[0])" }
}
Invoke-DockerChecked -Arguments @('build','--platform','linux/amd64','--tag','orbit-guest:local',(Join-Path $projectRoot 'Guest'))
$guestContainer = & docker create orbit-guest:local
if ($LASTEXITCODE -ne 0) { throw 'Could not create guest export container.' }
try {
    Invoke-DockerChecked -Arguments @('export','--output',(Join-Path $guestOutput 'rootfs.tar'),$guestContainer)
    Invoke-DockerChecked -Arguments @('run','--rm','--mount',"type=bind,source=$guestOutput,target=/output",'--mount',"type=bind,source=$projectRoot,target=/source,readonly",'--entrypoint','/bin/sh','orbit-guest:local','/source/Guest/pack-rootfs.sh')
    & docker image inspect orbit-guest:local --format '{{.Id}}' | Set-Content -LiteralPath (Join-Path $guestOutput 'container-image-id.txt')
    if ($LASTEXITCODE -ne 0) { throw 'Could not record guest image ID.' }
} finally {
    & docker rm $guestContainer | Out-Null
}
Write-Output "Guest data saved in $guestOutput. Native phone boot is not yet verified."
