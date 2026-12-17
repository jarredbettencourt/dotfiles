# Windows 11 WSL2 host setup (run from PowerShell, or from WSL2 via:
#   powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$(wslpath -w ~/.config/yadm/windows-setup.ps1)")
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Ensure-WingetPackage {
    param(
        [Parameter(Mandatory = $true)][string]$Id
    )
    $installed = winget list --id $Id --exact --accept-source-agreements 2>$null | Select-String -SimpleMatch $Id
    if ($LASTEXITCODE -ne 0) {
        throw "winget list failed for $Id (exit code $LASTEXITCODE)."
    }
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

Ensure-WingetPackage -Id "AgileBits.1Password"
Ensure-WingetPackage -Id "albertony.npiperelay"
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

    Copy-Item -Path $wtSettings -Destination "$wtSettings.bak" -Force
    if ($json.profiles.defaults.font.PSObject.Properties["face"]) {
        $json.profiles.defaults.font.face = "JetBrainsMono Nerd Font"
    } else {
        $json.profiles.defaults.font | Add-Member -NotePropertyName "face" -NotePropertyValue "JetBrainsMono Nerd Font"
    }

    $json | ConvertTo-Json -Depth 32 | Set-Content -Path $wtSettings -Encoding UTF8
    Write-Host "[OK] Updated Windows Terminal font -> JetBrainsMono Nerd Font ($wtSettings)" -ForegroundColor Green
}

Write-Host "`nDone! Make sure 1Password -> Settings -> Developer -> 'Use the SSH agent' is enabled." -ForegroundColor Yellow
