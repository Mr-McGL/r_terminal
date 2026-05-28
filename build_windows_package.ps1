$ErrorActionPreference = "Stop"

$envName = "r-terminal-app"
$packEnvName = "pack-tools"

$projectDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$distDir = Join-Path $projectDir "dist"
$packageDir = Join-Path $distDir "r-terminal-app"
$envDir = Join-Path $packageDir "env"
$envZip = Join-Path $distDir "env.zip"
$packageZip = Join-Path $distDir "r-terminal-app.zip"
$envPath = Join-Path $env:USERPROFILE "micromamba\envs\$envName"

Write-Host "Project directory: $projectDir"
Write-Host "Environment path: $envPath"

if (-not (Test-Path $envPath)) {
    throw "Environment not found: $envPath"
}

$windowsDir = if ($env:SystemRoot) { $env:SystemRoot } else { "C:\Windows" }

$env:PATH = @(
    "$windowsDir\System32",
    $windowsDir,
    "$windowsDir\System32\Wbem",
    "$windowsDir\System32\WindowsPowerShell\v1.0",
    $env:PATH
) -join ";"

if (-not (Get-Command chcp.com -ErrorAction SilentlyContinue)) {
    throw "chcp.com was not found. PATH is missing C:\Windows\System32."
}

Remove-Item -Recurse -Force $distDir -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force $packageDir | Out-Null

Write-Host ""
Write-Host "Packing environment..."

micromamba run -n $packEnvName conda-pack -p $envPath -o $envZip

Write-Host ""
Write-Host "Extracting environment..."

Expand-Archive -Force $envZip $envDir

Write-Host ""
Write-Host "Copying launcher..."

Copy-Item `
    (Join-Path $projectDir "run_r_console.bat_") `
    (Join-Path $packageDir "run_r_console.bat") `
    -Force

Write-Host ""
Write-Host "Creating final ZIP..."

Compress-Archive `
    -Force `
    -Path (Join-Path $packageDir "*") `
    -DestinationPath $packageZip

Write-Host ""
Write-Host "Package created:"
Write-Host $packageZip