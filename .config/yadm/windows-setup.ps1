# Windows 11 WSL2 host setup (run from PowerShell, or from WSL2 via:
#   powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$(wslpath -w ~/.config/yadm/windows-setup.ps1)")
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Ensure-WingetPackage {
    param(
        [Parameter(Mandatory = $true)][string]$Id
    )
    $installed = winget list --id $Id --exact --accept-source-agreements 2>$null | Select-String -SimpleMatch $Id
    if ($installed) {
        Write-Host "[OK] $Id already installed" -ForegroundColor Green
        return
    }
    Write-Host "[..] Installing $Id via winget..." -ForegroundColor Cyan
    winget install --id $Id --exact --accept-package-agreements --accept-source-agreements
    if ($LASTEXITCODE -ne 0) {
        throw "winget install failed for $Id (exit code $LASTEXITCODE)."
    }
}


if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    throw "winget not found. Install 'App Installer' from the Microsoft Store first."
}

Ensure-WingetPackage -Id "DEVCOM.JetBrainsMonoNerdFont"

# Set JetBrainsMono Nerd Font in Windows Terminal (Stable & Preview if present)
$wtCandidates = @(
    "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json",
    "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminalPreview_8wekyb3d8bbwe\LocalState\settings.json"
)

foreach ($wtSettings in $wtCandidates) {
    if (-not (Test-Path $wtSettings)) { continue }

    $raw = Get-Content -Path $wtSettings -Raw -Encoding UTF8
    $json = $raw | ConvertFrom-Json

    if (-not $json.PSObject.Properties["profiles"]) {
        $json | Add-Member -NotePropertyName "profiles" -NotePropertyValue ([pscustomobject]@{})
    }
    if (-not $json.profiles.PSObject.Properties["defaults"]) {
        $json.profiles | Add-Member -NotePropertyName "defaults" -NotePropertyValue ([pscustomobject]@{})
    }
    if (-not $json.profiles.defaults.PSObject.Properties["font"]) {
        $json.profiles.defaults | Add-Member -NotePropertyName "font" -NotePropertyValue ([pscustomobject]@{})
    }

    $currentFace = $null
    if ($json.profiles.defaults.font.PSObject.Properties["face"]) {
        $currentFace = $json.profiles.defaults.font.face
    }

    if ($currentFace -eq "JetBrainsMono Nerd Font") {
        Write-Host "[OK] Windows Terminal font already set ($wtSettings)" -ForegroundColor Green
        continue
    }

    Copy-Item -Path $wtSettings -Destination "$wtSettings.$([guid]::NewGuid()).bak"
    if ($json.profiles.defaults.font.PSObject.Properties["face"]) {
        $json.profiles.defaults.font.face = "JetBrainsMono Nerd Font"
    } else {
        $json.profiles.defaults.font | Add-Member -NotePropertyName "face" -NotePropertyValue "JetBrainsMono Nerd Font"
    }

    $json | ConvertTo-Json -Depth 32 | Set-Content -Path $wtSettings -Encoding UTF8
    Write-Host "[OK] Updated Windows Terminal font -> JetBrainsMono Nerd Font ($wtSettings)" -ForegroundColor Green
}

# Configure WSL2 mirrored networking in %USERPROFILE%\.wslconfig
$wslConfigPath = Join-Path $env:USERPROFILE ".wslconfig"
$utf8NoBom = New-Object System.Text.UTF8Encoding $false

if (-not (Test-Path $wslConfigPath)) {
    [System.IO.File]::WriteAllText($wslConfigPath, "[wsl2]`r`nnetworkingMode=mirrored`r`n", $utf8NoBom)
    Write-Host "[OK] Created $wslConfigPath with networkingMode=mirrored (run 'wsl --shutdown' to apply)" -ForegroundColor Green
} else {
    $lines = [System.Collections.Generic.List[string]]::new()
    foreach ($line in @(Get-Content -Path $wslConfigPath -Encoding UTF8)) {
        if ($null -ne $line) { $lines.Add([string]$line) }
    }

    $inWsl2 = $false
    $wsl2HeaderIndex = -1
    $keyIndex = -1
    $alreadySet = $false

    for ($i = 0; $i -lt $lines.Count; $i++) {
        $trimmed = $lines[$i].Trim()
        if ($trimmed -match '^\[(.+)\]$') {
            $inWsl2 = ($Matches[1].Trim().ToLowerInvariant() -eq "wsl2")
            if ($inWsl2 -and $wsl2HeaderIndex -eq -1) {
                $wsl2HeaderIndex = $i
            }
            continue
        }
        if ($inWsl2 -and $trimmed -match '^(?i)networkingMode\s*=\s*(.*)$') {
            $keyIndex = $i
            if ($Matches[1].Trim().ToLowerInvariant() -eq "mirrored") {
                $alreadySet = $true
            }
            break
        }
    }

    if ($alreadySet) {
        Write-Host "[OK] WSL2 networkingMode=mirrored already set ($wslConfigPath)" -ForegroundColor Green
    } else {
        Copy-Item -Path $wslConfigPath -Destination "$wslConfigPath.$([guid]::NewGuid()).bak"
        if ($keyIndex -ge 0) {
            $lines[$keyIndex] = "networkingMode=mirrored"
        } elseif ($wsl2HeaderIndex -ge 0) {
            $lines.Insert($wsl2HeaderIndex + 1, "networkingMode=mirrored")
        } else {
            if ($lines.Count -gt 0 -and $lines[$lines.Count - 1].Trim() -ne "") {
                $lines.Add("")
            }
            $lines.Add("[wsl2]")
            $lines.Add("networkingMode=mirrored")
        }
        $updated = ($lines -join "`r`n") + "`r`n"
        [System.IO.File]::WriteAllText($wslConfigPath, $updated, $utf8NoBom)
        Write-Host "[OK] Updated $wslConfigPath -> networkingMode=mirrored (run 'wsl --shutdown' to apply)" -ForegroundColor Green
    }
}
