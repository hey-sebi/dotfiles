local wezterm = require("wezterm")
local config = wezterm.config_builder()

-- autoreload upon saving this file
config.automatically_reload_config = true

-- Explicitly enable clipboard access from remote sessions via OSC 52
config.term = "xterm-256color"

-- looks
config.color_scheme = "catppuccin-mocha"
config.font = wezterm.font_with_fallback({
	{ family = "JetBrainsMono Nerd Font" },
	{ family = "Nerd Font Symbols" },
	{ family = "Segoe UI Emoji" },
})
config.font_size = 11.0

config.font_rules = {
	{
		intensity = "Bold",
		font = wezterm.font_with_fallback({
			{ family = "JetBrainsMono Nerd Font", weight = "Bold" },
			{ family = "Nerd Font Symbols" },
			{ family = "Segoe UI Emoji" },
		}),
	},
	{
		italic = true,
		font = wezterm.font_with_fallback({
			{ family = "JetBrainsMono Nerd Font", style = "Italic" },
			{ family = "Nerd Font Symbols" },
			{ family = "Segoe UI Emoji" },
		}),
	},
}

-- disable ligatures
config.harfbuzz_features = { "calt=0", "clig=0", "liga=0" }

-- bells
config.visual_bell = {}
config.audible_bell = "Disabled"

-- tabs / window decorations / scrolling
config.scrollback_lines = 10000
config.window_decorations = "RESIZE"
config.window_close_confirmation = "AlwaysPrompt"
config.enable_tab_bar = true

-- Customizing colors and tab bar appearance
local active_tab_bg_color = "#c6a0f6"
config.colors = {
	-- background = "#11111b", -- Uncomment to override with Mocha Crust (pitch charcoal)
	tab_bar = {
		background = "#1e2030", -- Overall background of the tab bar

		-- Active tab (the one you're viewing)
		active_tab = {
			bg_color = "#c6a0f6", -- Background color of the active tab
			fg_color = "#1e2030", -- Text color of the active tab
		},

		-- Inactive tabs (the ones not currently selected)
		inactive_tab = {
			bg_color = "#333333", -- Background color of inactive tabs
			fg_color = "#808080", -- Text color of inactive tabs
		},

		-- Hovered tab (when the mouse is over a tab)
		inactive_tab_hover = {
			bg_color = "#444444", -- Background color when hovering over inactive tabs
			fg_color = "#c6a0f6", -- Text color when hovering over inactive tabs
		},

		-- New tab button (the '+' button)
		new_tab = {
			bg_color = "#444444", -- Background of the new tab button
			fg_color = "#c6a0f6", -- Text color of the new tab button
		},

		-- Hovered new tab button
		new_tab_hover = {
			bg_color = "#555555", -- Background when hovering over the new tab button
			fg_color = "#c6a0f6", -- Text color when hovering over the new tab button
		},
	},
}

-- Customize the window frame
config.window_frame = {
	font = wezterm.font({ family = "Roboto", weight = "Bold" }),
	active_titlebar_bg = "#1e2030", -- Match title bar color with the terminal background
	inactive_titlebar_bg = "#333333",
}

-- Tabs at the bottom and other tab options
config.tab_bar_at_bottom = true
config.use_fancy_tab_bar = false
config.tab_and_split_indices_are_zero_based = false

-- Default shell
if wezterm.target_triple == "x86_64-pc-windows-msvc" then
	config.default_prog = { "pwsh" }
	config.set_environment_variables = {
		POWERSHELL_UPDATECHECK = "Off",
	}
else
	config.default_prog = { "zsh" }
end

-- TMUX-like tab/status bar
wezterm.on("update-status", function(window, _)
	local elements = {}
	local workspace = window:active_workspace()
	local has_workspace = workspace ~= nil and workspace ~= "" and workspace ~= "default"

	if has_workspace then
		table.insert(elements, { Background = { Color = "#89b4fa" } })
		table.insert(elements, { Foreground = { Color = "#1e2030" } })
		table.insert(elements, { Attribute = { Intensity = "Bold" } })
		table.insert(elements, { Text = " " .. workspace .. " " })
		table.insert(elements, "ResetAttributes")

		if not window:leader_is_active() then
			table.insert(elements, { Background = { Color = "#1e2030" } })
			table.insert(elements, { Foreground = { Color = "#89b4fa" } })
			table.insert(elements, { Text = utf8.char(0xe0b0) .. " " })
		end
	end

	if window:leader_is_active() then
		local arrow_fg = "#c6a0f6"
		if window:active_tab():tab_id() ~= 1 then
			arrow_fg = active_tab_bg_color
		end

		table.insert(elements, { Background = { Color = "#b7bdf8" } })
		table.insert(elements, { Foreground = { Color = "#1e2030" } })
		table.insert(elements, { Text = " " .. utf8.char(0x1f913) })
		table.insert(elements, { Foreground = { Color = arrow_fg } })
		table.insert(elements, { Text = utf8.char(0xe0b2) })
	end

	window:set_left_status(wezterm.format(elements))
end)

-- TMUX-like key bindings
config.leader = {
	key = " ",
	mods = "CTRL",
	timeout_milliseconds = 2000,
}
config.keys = {
	-- Send CSI-u sequence for Shift+Enter so TUI apps (like Neovim) can distinguish it
	-- without enabling enable_kitty_keyboard (which breaks Shift+letter on Windows)
	{
		mods = "SHIFT",
		key = "Enter",
		action = wezterm.action.SendString("\x1b[13;2u"),
	},
	{
		mods = "LEADER",
		key = "c",
		action = wezterm.action.SpawnTab("CurrentPaneDomain"),
	},
	{
		mods = "LEADER",
		key = "d",
		action = wezterm.action.CloseCurrentPane({ confirm = true }),
	},
	{
		mods = "LEADER",
		key = "p",
		action = wezterm.action.ActivateTabRelative(-1),
	},
	{
		mods = "LEADER",
		key = "n",
		action = wezterm.action.ActivateTabRelative(1),
	},
	{
		mods = "LEADER|SHIFT",
		key = "%",
		action = wezterm.action.SplitHorizontal({ domain = "CurrentPaneDomain" }),
	},
	{
		mods = "LEADER|SHIFT",
		key = '"',
		action = wezterm.action.SplitVertical({ domain = "CurrentPaneDomain" }),
	},
	{
		mods = "LEADER",
		key = "h",
		action = wezterm.action.ActivatePaneDirection("Left"),
	},
	{
		mods = "LEADER",
		key = "j",
		action = wezterm.action.ActivatePaneDirection("Down"),
	},
	{
		mods = "LEADER",
		key = "k",
		action = wezterm.action.ActivatePaneDirection("Up"),
	},
	{
		mods = "LEADER",
		key = "l",
		action = wezterm.action.ActivatePaneDirection("Right"),
	},
	{
		mods = "LEADER",
		key = "LeftArrow",
		action = wezterm.action.AdjustPaneSize({ "Left", 5 }),
	},
	{
		mods = "LEADER",
		key = "RightArrow",
		action = wezterm.action.AdjustPaneSize({ "Right", 5 }),
	},
	{
		mods = "LEADER",
		key = "DownArrow",
		action = wezterm.action.AdjustPaneSize({ "Down", 5 }),
	},
	{
		mods = "LEADER",
		key = "UpArrow",
		action = wezterm.action.AdjustPaneSize({ "Up", 5 }),
	},
	{
		-- Set tab title
		mods = "LEADER",
		key = "r",
		action = wezterm.action.PromptInputLine({
			description = "Enter new name for tab",
			action = wezterm.action_callback(function(window, _, line)
				if line then
					window:active_tab():set_title(line)
				end
			end),
		}),
	},
}

for i = 1, 9 do
	-- leader + number to activate that tab
	table.insert(config.keys, {
		key = tostring(i),
		mods = "LEADER",
		action = wezterm.action.ActivateTab(i - 1),
	})
end

-- Launch menu options
config.launch_menu = {}

if wezterm.target_triple == "x86_64-pc-windows-msvc" then
	table.insert(config.launch_menu, {
		label = "PowerShell Core",
		args = { "pwsh", "-NoLogo" },
	})
	table.insert(config.launch_menu, {
		label = "PowerShell Core (Admin)",
		-- Uses gsudo to elevate the shell right inside the same WezTerm tab
		args = { "gsudo", "pwsh", "-NoLogo" },
	})
	table.insert(config.launch_menu, {
		label = "Git Bash",
		args = { "C:\\Program Files\\Git\\bin\\bash.exe", "-l" },
	})
	table.insert(config.launch_menu, {
		label = "WSL (Default Distro)",
		args = { "wsl" },
	})
else
	-- Fallbacks/Options for Linux/macOS
	table.insert(config.launch_menu, {
		label = "Zsh",
		args = { "zsh", "-l" },
	})
	table.insert(config.launch_menu, {
		label = "Bash",
		args = { "bash", "-l" },
	})
end

table.insert(config.keys, {
	mods = "LEADER",
	key = "o",
	action = wezterm.action.ShowLauncherArgs({ flags = "FUZZY|LAUNCH_MENU_ITEMS" }),
})

-- Integrate workspaces config (MUST be called after config.keys is defined)
local workspaces = require("workspaces")
workspaces.apply_to_config(config)

return config
