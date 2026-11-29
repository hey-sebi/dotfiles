# mute beep
Set-PSReadLineOption -BellStyle None
# bash like powershell completion
Set-PSReadlineKeyHandler -Key Tab -Function Complete
# Starship prompt
if (-not (Get-Command starship -ErrorAction SilentlyContinue)) {
  $wingetPath = "$env:LOCALAPPDATA\Microsoft\WinGet\Links"
  if (Test-Path $wingetPath) { $env:PATH = "$wingetPath;$env:PATH" }
}
if (Get-Command starship -ErrorAction SilentlyContinue) {
  Invoke-Expression (&starship init powershell)
}

# File styling: bold foreground blue for directories (remove default blue background block)
if ($PSStyle) {
  $PSStyle.FileInfo.Directory = "`e[34;1m"
}

function UnmountMlrNetworkDirs { net use * /delete }
Set-Alias -Name unmountall -Value UnmountMlrNetworkDirs

Set-Alias -Name lg -Value lazygit

# Ensure modern posh-git on pwsh even if choco installed an old one
# TODO: this should be removed once there is a proper choco package
if ($PSVersionTable.PSEdition -eq 'Core') {
  $needModern = -not (Get-Module -ListAvailable posh-git | Where-Object { $_.Version -ge [version]'1.0.0' })
  if ($needModern) {
    try {
      PowerShellGet\Install-Module posh-git -Scope CurrentUser -Force -ErrorAction Stop
    } catch {
      Write-Warning "Could not install modern posh-git: $_"
    }
  }
}
Import-Module posh-git

# zoxide setup
Invoke-Expression (& { (zoxide init powershell | Out-String) })

# Fast Node Manager (fnm) cd hook:
fnm env --use-on-cd | Out-String | Invoke-Expression

# Activate MSVC Developer Shell (x64 / x86) on demand
function vsdev {
    [CmdletBinding()]
    param (
        [Parameter(Position = 0)]
        [ValidateSet("64", "32", "x64", "x86", "amd64", "-64", "-32", "-x64", "-x86")]
        [string]$Arch,

        [switch]$x86,
        [switch]$x64
    )

    if ($x86) { $Arch = "32" }
    elseif ($x64) { $Arch = "64" }

    if ($Arch) {
        $Arch = $Arch.TrimStart("-")
    }

    if (-not $Arch) {
        Write-Host "Select MSVC Target Architecture:" -ForegroundColor Cyan
        Write-Host "  [1] 64-bit (x64) [default]"
        Write-Host "  [2] 32-bit (x86)"
        $choice = Read-Host "Choice [1/2]"
        if ($choice -eq "2" -or $choice -eq "32" -or $choice -eq "x86") {
            $Arch = "32"
        } else {
            $Arch = "64"
        }
    }

    $targetArch = if ($Arch -eq "32" -or $Arch -eq "x86") { "x86" } else { "x64" }

    $vsPath = & vswhere -products * -latest -property installationPath
    if (-not $vsPath) {
        Write-Error "Visual Studio / BuildTools installation not found via vswhere."
        return
    }

    $dllPath = "$vsPath\Common7\Tools\Microsoft.VisualStudio.DevShell.dll"
    if (Test-Path $dllPath) {
        Import-Module $dllPath -ErrorAction Stop
        Write-Host "Activating MSVC ($targetArch) environment..." -ForegroundColor Green
        Enter-VsDevShell -VsInstallPath $vsPath -DevCmdArguments "-arch=$targetArch -host_arch=x64" -SkipAutomaticLocation
    } else {
        Write-Error "Could not find Microsoft.VisualStudio.DevShell.dll at $dllPath"
    }
}

# Show git status summary of all repositories in ~/dev/work
function ws {
    Get-ChildItem -Directory "$HOME\dev\work" |
        Where-Object { Test-Path (Join-Path $_.FullName ".git") } |
        ForEach-Object -Parallel {
            $p = $_.FullName
            $branch = git -C $p branch --show-current 2>$null
            if (-not $branch) { $branch = "(detached: $(git -C $p rev-parse --short HEAD 2>$null))" }
            $dirty  = (git -C $p status --porcelain -uno --ignore-submodules=dirty 2>$null | Measure-Object).Count
            $ab     = git -C $p rev-list --left-right --count "@{u}...HEAD" 2>$null
            $sync   = if ($ab) { $x = $ab -split '\s+'; "↓$($x[0]) ↑$($x[1])" } else { "no-upstream" }
            [PSCustomObject]@{
                Folder  = $_.Name
                Branch  = $branch
                Dirty   = $dirty
                Sync    = $sync
                Updated = $_.LastWriteTime.ToString("yyyy-MM-dd")
            }
        } -ThrottleLimit 8 |
        Sort-Object Folder |
        Format-Table -AutoSize
}

# Clone a new ticket workspace in ~/dev/work using a reference repo in ~/dev/work/_refs
function new-ticket {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory, Position = 0)]
        [ArgumentCompleter({
            param($cmd, $param, $wordToComplete)
            $refsDir = "$HOME\dev\work\_refs"
            if (Test-Path $refsDir) {
                Get-ChildItem -Directory $refsDir |
                    Where-Object { $_.Name -like "$wordToComplete*" } |
                    ForEach-Object { $_.Name }
            }
        })]
        [string]$Repo,

        [Parameter(Mandatory, Position = 1)]
        [string]$Ticket,

        [Parameter(Position = 2)]
        [string]$BaseBranch,

        [string]$Name
    )

    $refPath = Join-Path "$HOME\dev\work\_refs" $Repo
    if (-not (Test-Path (Join-Path $refPath ".git"))) {
        Write-Error "Reference repo not found at '$refPath'. Available in '$HOME\dev\_refs':"
        if (Test-Path "$HOME\dev\work\_refs") {
            Get-ChildItem -Directory "$HOME\dev\work\_refs" | ForEach-Object { Write-Host "  - $($_.Name)" }
        }
        return
    }

    $folderName = if ($Name) { $Name } else { "${Repo}_${Ticket}" }
    $targetPath = Join-Path "$HOME\dev\work" $folderName
    if (Test-Path $targetPath) {
        Write-Error "Target directory already exists: '$targetPath'"
        return
    }

    $remoteUrl = git -C $refPath remote get-url origin 2>$null
    if (-not $remoteUrl) {
        Write-Error "Could not determine 'origin' remote URL from '$refPath'."
        return
    }

    $cloneArgs = @("clone", "--recurse-submodules", "--reference-if-able", $refPath)
    if ($BaseBranch) {
        $cloneArgs += @("-b", $BaseBranch)
    }
    $cloneArgs += @($remoteUrl, $targetPath)

    Write-Host "Cloning '$Repo' -> '$targetPath' (using reference '$refPath')..." -ForegroundColor Cyan
    & git @cloneArgs
    if ($LASTEXITCODE -ne 0) {
        Write-Error "git clone failed with exit code $LASTEXITCODE."
        return
    }

    Set-Location $targetPath
    Write-Host "Ready in $targetPath" -ForegroundColor Green
}

