$ErrorActionPreference = "Stop"

$envName = if ($env:ENV_NAME) { $env:ENV_NAME } else { "r-terminal-app" }
$packEnvName = if ($env:PACK_ENV_NAME) { $env:PACK_ENV_NAME } else { "pack-tools" }

$projectDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$envSpecFile = Join-Path $projectDir "resources/conda_env/r-terminal-app-minimal.yml"
$packEnvSpecFile = Join-Path $projectDir "resources/conda_env/pack-tools.yml"
$distDir = Join-Path $projectDir "dist"
$packageDir = Join-Path $distDir "r-terminal-app"
$envDir = Join-Path $packageDir "env"
$envZip = Join-Path $distDir "env.zip"
$packageZip = Join-Path $distDir "r-terminal-app-win.zip"
$envPath = if ($env:ENV_PATH) {
    $env:ENV_PATH
} else {
    Join-Path $env:USERPROFILE "micromamba\envs\$envName"
}

$temporaryAppEnvCreated = $false
$temporaryPackEnvCreated = $false
$removeAppByPrefix = $false

function Test-MicromambaEnvByName {
    param([Parameter(Mandatory=$true)][string]$Name)

    $escaped = [Regex]::Escape($Name)
    $envList = micromamba env list
    return [bool]($envList | Select-String -Pattern "^\s*$escaped\s")
}

Write-Host "Project directory: $projectDir"
Write-Host "Environment path: $envPath"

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

try {
    if (-not (Test-Path $envPath)) {
        if (-not (Test-Path $envSpecFile)) {
            throw "Environment file not found: $envSpecFile"
        }

        Write-Host "Environment '$envName' not found. Creating it from $envSpecFile..."

        if ($env:ENV_PATH) {
            micromamba env create -y -p $envPath -f $envSpecFile
            $removeAppByPrefix = $true
        } else {
            micromamba env create -y -n $envName -f $envSpecFile
        }

        if (-not (Test-Path $envPath)) {
            throw "Could not resolve created environment path: $envPath"
        }

        $temporaryAppEnvCreated = $true
    }

    if (-not (Test-MicromambaEnvByName -Name $packEnvName)) {
        if (-not (Test-Path $packEnvSpecFile)) {
            throw "Environment file not found: $packEnvSpecFile"
        }

        Write-Host "Environment '$packEnvName' not found. Creating it from $packEnvSpecFile..."
        micromamba env create -y -n $packEnvName -f $packEnvSpecFile
        $temporaryPackEnvCreated = $true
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
        -Path (Join-Path $projectDir "resources/scripts/run_r_console.bat_") `
        -Destination (Join-Path $packageDir "run_r_console.bat") `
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
}
finally {
    if ($temporaryAppEnvCreated) {
        Write-Host ""
        Write-Host "Removing temporary environment '$envName'..."
        try {
            if ($removeAppByPrefix) {
                micromamba env remove -y -p $envPath | Out-Null
            } else {
                micromamba env remove -y -n $envName | Out-Null
            }
        } catch {
            Write-Warning "Could not remove temporary environment '$envName': $($_.Exception.Message)"
        }
    }

    if ($temporaryPackEnvCreated) {
        Write-Host ""
        Write-Host "Removing temporary environment '$packEnvName'..."
        try {
            micromamba env remove -y -n $packEnvName | Out-Null
        } catch {
            Write-Warning "Could not remove temporary environment '$packEnvName': $($_.Exception.Message)"
        }
    }

    if ($temporaryAppEnvCreated -or $temporaryPackEnvCreated) {
        Write-Host ""
        Write-Host "Cleaning micromamba cache..."
        try {
            micromamba clean --index-cache --tarballs --locks --yes | Out-Null
        } catch {
            Write-Warning "Could not clean micromamba cache: $($_.Exception.Message)"
        }
    }
}