# dotfiles
Contains configuration and setup files for my personal use. Use what you want, but use it at your personal risk.

## Setup

### Windows (PowerShell)
Run the PowerShell linking script from the root of the repository:
```pwsh
.\Link-Dotfiles.ps1
```
Options:
- `-DryRun`: Preview what links will be created without making changes.
- `-Verbose`: Print detailed path info.

This creates symlinks / directory junctions for Wezterm (`~/.config/wezterm`), PowerShell profile, Starship config, Git bash config, shell aliases, and AutoHotkey (`~/Documents/AutoHotkey/AutoHotkey.ahk`).

### Linux / macOS (GNU Stow)
To symlink dotfiles using GNU Stow, run from the root of the repository:
```bash
./stow.sh
```
To remove the symlinks:
```bash
./unstow.sh
```

## Contents

### Tmux configuration

For information about Tmux see https://github.com/tmux/tmux/wiki

*Needs the [Tmux plugin manager](https://github.com/tmux-plugins/tpm) to be installed.*

This config is inspired by https://www.youtube.com/watch?v=DzNmUNvnB04 which is also a great tutorial on how to set things up.

### Shell aliases

Contains bash/zsh aliases (should work in both shells). It should be integrated in a .bashrc or .zshrc like so:
```
  . ~/.shell-aliases.sh
```

### AutoHotkey (Windows)

Located in `ahk/window-management.ahk` (symlinked to `Documents\AutoHotkey\AutoHotkey.ahk`).

- **Window Navigation / Snap (`Win + Ctrl + HJKL`):** Vim-style directional snapping (`h` = Left, `j` = Down, `k` = Up, `l` = Right). Integrates directly with PowerToys FancyZones (moving windows across zones) and native Windows Snap.
- **Window Swapping (`Win + Ctrl + Shift + HJKL` or `Win + Shift + HJKL`):** Directionally swaps the position and dimensions of the active window with the nearest adjacent window in that direction.
- **Lock Workstation (`Win + L`):** Native Windows lock workstation shortcut is completely preserved and untouched.
- **Toggle Maximize / Restore (`Win + F`):** Toggles between maximized and restored size for the active window.
- **Launcher (`Win + Space`):** Remapped to trigger `Alt + Space` (PowerToys Run or PowerToys Command Palette), blocking the default Windows keyboard language switcher.
- **Terminal (`Win + Enter`):** Focuses/summons WezTerm (minimizes if already active); `Win + Shift + Enter` launches a new WezTerm window.
- **Default Browser (`Win + B`):** Dynamically detects the system's default browser (via Windows `AssocQueryString` API) and focuses/summons or cycles open windows; `Win + Shift + B` launches a new browser window.
- **Standalone Win key:** Native behavior is preserved (opens the Windows Start Menu normally).

#### Windows Autostart Setup:
Run the helper script in `scripts/` to register AutoHotkey in your Windows Startup folder:
```pwsh
.\scripts\Register-AutoHotkeyStartup.ps1          # Install startup shortcut
.\scripts\Register-AutoHotkeyStartup.ps1 -Remove  # Uninstall startup shortcut
```
*(The `scripts/` directory is ignored by both GNU Stow and the dotfiles symlinking mechanism).*
