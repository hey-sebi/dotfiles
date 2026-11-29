#Requires AutoHotkey v2.0
#SingleInstance Force
#UseHook true
InstallKeybdHook()
Persistent true
A_MenuMaskKey := "vkE8"

; ---------------------------------------------------------------------------
; AutoHotkey v2 - Window Management & System Hotkeys
; - Move / Snap Window (FancyZones & Windows Snap): Win + Ctrl + hjkl
; - Swap Window Positions: Win + Ctrl + Shift + hjkl (or Win + Shift + hjkl)
; - Toggle Maximize / Restore: Win + F
; - Launcher (PowerToys Run / Command Palette): Win + Space
; - Terminal (WezTerm): Win + Enter (summon/minimize), Win + Shift + Enter (new)
; - Default Browser: Win + B (summon/cycle), Win + Shift + B (new)
; - Diagnostic test: Ctrl + Alt + H
; ---------------------------------------------------------------------------

; Window Groups
GroupAdd "WezTermGroup", "ahk_exe wezterm-gui.exe"
GroupAdd "WezTermGroup", "ahk_exe wezterm.exe"

; Customize System Tray Icon and Menu
A_IconTip := "Window Management & Win Hotkeys"

; Show a brief notification when loaded
TrayTip("Window Management Ready", "Hotkeys: Win+Ctrl+HJKL, Win+B, Win+Enter, Win+F", "Iconi")

; ---------------------------------------------------------------------------
; Hotkeys: Win + Ctrl + HJKL (Directional Window Snapping & PowerToys FancyZones)
; Moves/snaps active window left, down, up, right. Compatible with PowerToys
; FancyZones (overrideSnapHotkeys) and native Windows Snap.
; ---------------------------------------------------------------------------
#^h::SendInput("#{Left}")
#^j::SendInput("#{Down}")
#^k::SendInput("#{Up}")
#^l::SendInput("#{Right}")
#^sc027::SendInput("#{Right}")

; ---------------------------------------------------------------------------
; Hotkeys: Win + Ctrl + Shift + HJKL / Win + Shift + HJKL
; (Swap Active Window with Adjacent Window)
; Swaps positions and dimensions with the nearest window in that direction.
; ---------------------------------------------------------------------------
#^+h::SwapActiveWindowWithAdjacent("left")
#^+j::SwapActiveWindowWithAdjacent("down")
#^+k::SwapActiveWindowWithAdjacent("up")
#^+l::SwapActiveWindowWithAdjacent("right")
#^+sc027::SwapActiveWindowWithAdjacent("right")

+#h::SwapActiveWindowWithAdjacent("left")
+#j::SwapActiveWindowWithAdjacent("down")
+#k::SwapActiveWindowWithAdjacent("up")
+#l::SwapActiveWindowWithAdjacent("right")
+#sc027::SwapActiveWindowWithAdjacent("right")

; ---------------------------------------------------------------------------
; Hotkey: Win + Space (Launcher: PowerToys Run / Command Palette)
; Triggers Alt + Space, launching PowerToys Run or Command Palette cleanly.
; ---------------------------------------------------------------------------
#Space::
{
    SendInput("{LWin up}{RWin up}!{Space}")
}

; ---------------------------------------------------------------------------
; Hotkey: Win + F (Toggle Maximize / Restore Active Window)
; ---------------------------------------------------------------------------
#f::
{
    hwnd := WinExist("A")
    if !hwnd
        return
    minMax := WinGetMinMax(hwnd)
    if (minMax == 1)
        WinRestore(hwnd)
    else
        WinMaximize(hwnd)
}

; ---------------------------------------------------------------------------
; Hotkeys: Win + Enter (Terminal: WezTerm)
; - If not running: launches WezTerm
; - If running but inactive: focuses and brings WezTerm to front
; - If already active: minimizes it (summon / scratchpad toggle)
; - Win + Shift + Enter: launches a new WezTerm window
; ---------------------------------------------------------------------------
#Enter::
{
    weztermExe := "C:\Program Files\WezTerm\wezterm-gui.exe"
    if WinActive("ahk_group WezTermGroup") {
        WinMinimize("A")
    } else if WinExist("ahk_group WezTermGroup") {
        WinRestore("ahk_group WezTermGroup")
        WinActivate("ahk_group WezTermGroup")
    } else {
        if FileExist(weztermExe)
            Run('"' . weztermExe . '"')
        else
            Run("wezterm")
    }
}

+#Enter::
{
    weztermExe := "C:\Program Files\WezTerm\wezterm-gui.exe"
    if FileExist(weztermExe)
        Run('"' . weztermExe . '"')
    else
        Run("wezterm")
}

; ---------------------------------------------------------------------------
; Hotkeys: Win + B (Default Browser Summon & Cycle)
; Dynamically retrieves the system's default browser (Brave, Chrome, Firefox, etc.)
; - If not running: launches default browser
; - If running but inactive: focuses and brings it to front
; - If already active and multiple windows exist: cycles between them
; - Win + Shift + B: launches a new browser window
; ---------------------------------------------------------------------------
#b::
{
    browserPath := GetDefaultBrowser()
    if !browserPath
        browserPath := "brave.exe"

    SplitPath(browserPath, &browserExe)
    winCriteria := "ahk_exe " . browserExe

    if WinActive(winCriteria) {
        browserWindows := WinGetList(winCriteria)
        if (browserWindows.Length > 1) {
            WinActivateBottom(winCriteria)
        }
    } else if WinExist(winCriteria) {
        WinRestore(winCriteria)
        WinActivate(winCriteria)
    } else {
        Run('"' . browserPath . '"')
    }
}

+#b::
{
    browserPath := GetDefaultBrowser()
    if !browserPath
        browserPath := "brave.exe"
    Run('"' . browserPath . '"')
}

; ---------------------------------------------------------------------------
; Diagnostic Hotkey: Ctrl + Alt + H (Check AHK Status)
; ---------------------------------------------------------------------------
^!h::
{
    MsgBox("AutoHotkey Window Management is ACTIVE and listening!`n`nHotkeys:`n- Win+Ctrl+HJKL: Snap window`n- Win+Ctrl+Shift+HJKL: Swap window`n- Win+B: Browser summon`n- Win+Enter: WezTerm summon`n- Win+F: Maximize toggle`n- Win+Space: Launcher", "AHK Status", "Iconi")
}

; ---------------------------------------------------------------------------
; Helper: Swap Active Window With Nearest Window in Direction
; ---------------------------------------------------------------------------
SwapActiveWindowWithAdjacent(dir) {
    hwndA := WinExist("A")
    if !hwndA
        return

    ; Exclude shell windows
    activeClass := WinGetClass(hwndA)
    if (activeClass ~= "^(Progman|WorkerW|Shell_TrayWnd|Shell_SecondaryTrayWnd)$")
        return

    try {
        WinGetPos(&ax, &ay, &aw, &ah, hwndA)
    } catch {
        return
    }

    acx := ax + aw / 2.0
    acy := ay + ah / 2.0

    bestHwnd := 0
    bestDist := 1.0e12

    for hwndB in WinGetList() {
        if (hwndB == hwndA)
            continue

        if !DllCall("IsWindowVisible", "Ptr", hwndB)
            continue

        try {
            if (WinGetMinMax(hwndB) == -1) ; Skip minimized windows
                continue
        } catch {
            continue
        }

        winClass := WinGetClass(hwndB)
        if (winClass ~= "^(Progman|WorkerW|Shell_TrayWnd|Shell_SecondaryTrayWnd|Windows\.UI\.Core\.CoreWindow)$")
            continue

        ; Exclude cloaked windows (other virtual desktops or suspended UWP)
        cloaked := 0
        DllCall("dwmapi\DwmGetWindowAttribute", "Ptr", hwndB, "UInt", 14, "UInt*", &cloaked, "UInt", 4)
        if cloaked
            continue

        ; Exclude tool windows
        exStyle := WinGetExStyle(hwndB)
        if ((exStyle & 0x80) && !(exStyle & 0x40000))
            continue

        try {
            WinGetPos(&bx, &by, &bw, &bh, hwndB)
        } catch {
            continue
        }

        ; Exclude zero/negligible size windows
        if (bw <= 100 || bh <= 100)
            continue

        bcx := bx + bw / 2.0
        bcy := by + bh / 2.0

        isCandidate := false
        dist := 0.0

        switch dir {
            case "left":
                if (bcx < acx) {
                    isCandidate := true
                    dist := (acx - bcx) + 2.0 * Abs(acy - bcy)
                }
            case "right":
                if (bcx > acx) {
                    isCandidate := true
                    dist := (bcx - acx) + 2.0 * Abs(acy - bcy)
                }
            case "up":
                if (bcy < acy) {
                    isCandidate := true
                    dist := (acy - bcy) + 2.0 * Abs(acx - bcx)
                }
            case "down":
                if (bcy > acy) {
                    isCandidate := true
                    dist := (bcy - acy) + 2.0 * Abs(acx - bcx)
                }
        }

        if (isCandidate && dist < bestDist) {
            bestDist := dist
            bestHwnd := hwndB
        }
    }

    if bestHwnd {
        try {
            WinGetPos(&bx, &by, &bw, &bh, bestHwnd)
            if (WinGetMinMax(hwndA) == 1)
                WinRestore(hwndA)
            if (WinGetMinMax(bestHwnd) == 1)
                WinRestore(bestHwnd)

            WinMove(bx, by, bw, bh, hwndA)
            WinMove(ax, ay, aw, ah, bestHwnd)
            WinActivate(hwndA)
        }
    }
}

; ---------------------------------------------------------------------------
; Helper: Query Windows Default Browser Executable
; ---------------------------------------------------------------------------
GetDefaultBrowser() {
    len := 0
    ; ASSOCSTR_EXECUTABLE = 2
    DllCall("shlwapi\AssocQueryStringW", "UInt", 0, "UInt", 2, "WStr", "http", "WStr", "open", "Ptr", 0, "UInt*", &len)
    if (len == 0)
        return ""
    buf := Buffer(len * 2)
    if (DllCall("shlwapi\AssocQueryStringW", "UInt", 0, "UInt", 2, "WStr", "http", "WStr", "open", "Ptr", buf, "UInt*", &len) == 0)
        return StrGet(buf)
    return ""
}
