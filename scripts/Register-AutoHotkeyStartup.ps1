<#
.SYNOPSIS
    Registers or unregisters the AutoHotkey Window Management script in Windows Startup.

.DESCRIPTION
    Creates a shortcut (.lnk) in the user's Windows Startup folder pointing to AutoHotkey
    and the window-management.ahk script so it launches automatically on system boot.

.PARAMETER Remove
    Removes the startup shortcut if present.

.EXAMPLE
    .\Register-AutoHotkeyStartup.ps1
    Installs the startup shortcut.

.EXAMPLE
    .\Register-AutoHotkeyStartup.ps1 -Remove
    Removes the startup shortcut.
#>

[CmdletBinding()]
param(
    [switch]$Remove
)

$ErrorActionPreference = 'Stop'

$startupDir = [System.Environment]::GetFolderPath('Startup')
$shortcutPath = Join-Path $startupDir 'AutoHotkey.lnk'

if ($Remove) {
    if (Test-Path -LiteralPath $shortcutPath) {
        Remove-Item -LiteralPath $shortcutPath -Force
        Write-Host "Removed startup shortcut: $shortcutPath" -ForegroundColor Yellow
    } else {
        Write-Host "Startup shortcut does not exist. Nothing to remove." -ForegroundColor Gray
    }
    return
}

# Locate AutoHotkey executable (prefer direct v2 64-bit interpreter over UX launcher shim)
$ahkExe = $null
$scoopV2 = "$env:USERPROFILE\scoop\apps\autohotkey\current\v2\AutoHotkey64.exe"
if (Test-Path $scoopV2) {
    $ahkExe = $scoopV2
} elseif (Get-Command autohotkey.exe -ErrorAction SilentlyContinue) {
    $ahkExe = (Get-Command autohotkey.exe).Source
} elseif (Test-Path "$env:USERPROFILE\scoop\shims\autohotkey.exe") {
    $ahkExe = "$env:USERPROFILE\scoop\shims\autohotkey.exe"
}

if (-not $ahkExe) {
    Write-Error "AutoHotkey executable not found. Please install it (e.g. via scoop: 'scoop install autohotkey')."
    return
}

# Locate target script (prefer Documents/AutoHotkey symlink, fallback to repo script)
$targetScript = Join-Path ([System.Environment]::GetFolderPath('MyDocuments')) 'AutoHotkey\AutoHotkey.ahk'
if (-not (Test-Path -LiteralPath $targetScript)) {
    $repoScript = Join-Path (Split-Path $PSScriptRoot -Parent) 'ahk\window-management.ahk'
    if (Test-Path -LiteralPath $repoScript) {
        $targetScript = (Resolve-Path -LiteralPath $repoScript).Path
    } else {
        Write-Error "Could not find window-management.ahk script at '$targetScript' or in repository."
        return
    }
}

$workDir = Split-Path -Parent $targetScript

# Create startup shortcut via WScript.Shell
$wsh = New-Object -ComObject WScript.Shell
$shortcut = $wsh.CreateShortcut($shortcutPath)
$shortcut.TargetPath = $ahkExe
$shortcut.Arguments = "`"$targetScript`""
$shortcut.WorkingDirectory = $workDir
$shortcut.Description = "AutoHotkey Window Management & Hotkeys"
$shortcut.Save()

Write-Host "Successfully registered AutoHotkey window management in Windows Startup!" -ForegroundColor Green
Write-Host "  Shortcut: $shortcutPath"
Write-Host "  Target  : $ahkExe `"$targetScript`""
