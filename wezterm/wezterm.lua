-- Initialize Configuration
local wezterm = require("wezterm")
local config = wezterm.config_builder()
local opacity = 1
local transparent_bg = "rgba(22, 24, 26, " .. opacity .. ")"

--- Get the current operating system
--- @return "windows" | "linux" | "macos"
local function get_os()
    if wezterm.target_triple:find("windows") then
        return "windows"
    elseif wezterm.target_triple:find("linux") then
        return "linux"
    end
    return "macos"
end

local host_os = get_os()

-- Font Configuration
local emoji_font = host_os == "windows" and "Segoe UI Emoji" or "Noto Color Emoji"
config.font = wezterm.font_with_fallback({
    {
        family = "Cascadia Code",
        weight = "Regular",
    },
    "JetBrainsMono Nerd Font",
    "JetBrains Mono",
    "Consolas",
    emoji_font,
})
config.font_size = 10

-- Color Configuration
config.colors = require("cyberdream")
config.force_reverse_video_cursor = true

-- Window Configuration
config.initial_rows = 45
config.initial_cols = 180
config.window_decorations = "INTEGRATED_BUTTONS|RESIZE"
config.window_background_opacity = opacity
config.window_background_image = (os.getenv("WEZTERM_CONFIG_FILE") or ""):gsub("wezterm.lua", "bg-blurred.png")
config.window_close_confirmation = "NeverPrompt"
config.win32_system_backdrop = "Acrylic"

-- Performance Settings
config.max_fps = 144
config.animation_fps = 60
config.cursor_blink_rate = 250

-- Tab Bar Configuration
config.enable_tab_bar = false
config.hide_tab_bar_if_only_one_tab = false
config.show_tab_index_in_tab_bar = false
config.use_fancy_tab_bar = false
config.colors.tab_bar = {
    background = config.window_background_image and "rgba(0, 0, 0, 0)" or transparent_bg,
    new_tab = { fg_color = config.colors.background, bg_color = config.colors.brights[6] },
    new_tab_hover = { fg_color = config.colors.background, bg_color = config.colors.foreground },
}

-- Tab Formatting
wezterm.on("format-tab-title", function(tab, _, _, _, hover)
    local background = config.colors.brights[1]
    local foreground = config.colors.foreground

    if tab.is_active then
        background = config.colors.brights[7]
        foreground = config.colors.background
    elseif hover then
        background = config.colors.brights[8]
        foreground = config.colors.background
    end

    local title = tostring(tab.tab_index + 1)
    return {
        { Foreground = { Color = background } },
        { Text = "█" },
        { Background = { Color = background } },
        { Foreground = { Color = foreground } },
        { Text = title },
        { Foreground = { Color = background } },
        { Text = "█" },
    }
end)

-- Keybindings
local act = wezterm.action

-- Mouse bindings: Ctrl-click opens links; Right-click pastes from OS clipboard
config.mouse_bindings = config.mouse_bindings or {}
for _, reporting in ipairs({ false, true }) do
    table.insert(config.mouse_bindings, {
        event = { Down = { streak = 1, button = "Left" } },
        mods = "CTRL",
        mouse_reporting = reporting,
        action = act.Nop,
    })
    table.insert(config.mouse_bindings, {
        event = { Up = { streak = 1, button = "Left" } },
        mods = "CTRL",
        mouse_reporting = reporting,
        action = act.OpenLinkAtMouseCursor,
    })
end

-- Plain right-click pastes when terminal app does not capture mouse
table.insert(config.mouse_bindings, {
    event = { Down = { streak = 1, button = "Right" } },
    mods = "NONE",
    mouse_reporting = false,
    action = act.PasteFrom("Clipboard"),
})
-- Shift+Right-click forces paste even inside mouse-capturing apps like tmux
table.insert(config.mouse_bindings, {
    event = { Down = { streak = 1, button = "Right" } },
    mods = "SHIFT",
    mouse_reporting = true,
    action = act.PasteFrom("Clipboard"),
})
table.insert(config.mouse_bindings, {
    event = { Down = { streak = 1, button = "Right" } },
    mods = "SHIFT",
    mouse_reporting = false,
    action = act.PasteFrom("Clipboard"),
})

config.keys = {
    { key = "v", mods = "CTRL|SHIFT", action = act.PasteFrom("Clipboard") },
    { key = "Insert", mods = "SHIFT", action = act.PasteFrom("Clipboard") },
    { key = "t", mods = "CTRL|SHIFT", action = act.DisableDefaultAssignment },
    { key = "t", mods = "SUPER", action = act.DisableDefaultAssignment },
    { key = "t", mods = "SUPER|SHIFT", action = act.DisableDefaultAssignment },
    -- Shift+Enter: send CSI-u sequence (\x1b[13;2u) for newline in agy, TUIs, and shells
    { key = "Enter", mods = "SHIFT", action = act.SendString("\x1b[13;2u") },
    { key = "CapsLock", action = act.SendKey({ key = "Escape" }) },
    -- Agent TUIs enable modifyOtherKeys; send raw \x02 so tmux prefix always registers
    { key = "b", mods = "CTRL", action = act.SendString("\x02") },
    { key = "B", mods = "CTRL", action = act.SendString("\x02") },
}

for _, key in ipairs({ "UpArrow", "DownArrow", "LeftArrow", "RightArrow" }) do
    table.insert(config.keys, {
        key = key,
        mods = "ALT",
        action = wezterm.action_callback(function(window, pane)
            window:perform_action(act.SendKey({ key = key, mods = "ALT" }), pane)
            local id = tostring(window:window_id())
            local timer = {}
            local timers = wezterm.GLOBAL.bar_timers or {}
            timers[id] = tostring(timer)
            wezterm.GLOBAL.bar_timers = timers
            local overrides = window:get_config_overrides() or {}
            overrides.enable_tab_bar = true
            window:set_config_overrides(overrides)
            wezterm.time.call_after(3, function()
                local timers = wezterm.GLOBAL.bar_timers or {}
                if timers[id] ~= tostring(timer) then
                    return
                end
                timers[id] = nil
                wezterm.GLOBAL.bar_timers = timers
                local current = window:get_config_overrides() or {}
                current.enable_tab_bar = nil
                window:set_config_overrides(current)
            end)
        end),
    })
end

-- Pass Alt+x / Alt+0-9 through so tmux root binds can run in agent panes without prefix
for _, key in ipairs({ "x", "0", "1", "2", "3", "4", "5", "6", "7", "8", "9" }) do
    table.insert(config.keys, {
        key = key,
        mods = "ALT",
        action = act.SendKey({ key = key, mods = "ALT" }),
    })
end

-- macOS keeps default Cmd+C/Cmd+V; on Windows/Linux map Ctrl+C (smart copy/SIGINT) and Ctrl+V (paste)
wezterm.on("copy-or-interrupt", function(window, pane)
    local sel = window:get_selection_text_for_pane(pane)
    if sel and sel ~= "" then
        window:perform_action(act.CopyTo("ClipboardAndPrimarySelection"), pane)
        window:perform_action(act.ClearSelection, pane)
    else
        window:perform_action(act.SendKey({ key = "c", mods = "CTRL" }), pane)
    end
end)
-- Ctrl+C copies a WezTerm selection (Shift+drag); otherwise SIGINT / tmux yank.
if host_os ~= "macos" then
    table.insert(config.keys, {
        key = "c",
        mods = "CTRL",
        action = wezterm.action.EmitEvent("copy-or-interrupt"),
    })
end

-- Default Shell / Domain Configuration
if host_os == "windows" then
    config.wsl_domains = {
        {
            name = "WSL:Ubuntu",
            distribution = "Ubuntu",
            default_cwd = "~",
            default_prog = { "zsh" },
        },
    }
    config.default_domain = "WSL:Ubuntu"
elseif host_os == "linux" then
    config.default_prog = { "zsh" }
    config.front_end = "WebGpu"
    config.window_background_image = os.getenv("HOME") .. "/.config/wezterm/bg-blurred.png"
    config.window_decorations = nil -- use system decorations
else
    config.default_prog = { "zsh" }
end

-- Quick Select Patterns
config.quick_select_patterns = {
    -- UUIDs
    "[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}",
    -- Alphanumeric tokens / hashes / container IDs (min 8 chars)
    "[a-zA-Z0-9_-]{8,}",
    -- IP with optional port
    "\\b\\d{1,3}\\.\\d{1,3}\\.\\d{1,3}\\.\\d{1,3}(?::\\d+)?\\b",
    -- Hex colors
    "#[0-9a-fA-F]{6}\\b",
    -- Env vars
    "\\$[A-Z_][A-Z0-9_]*",
    -- Quoted strings
    '"[^"]+"',
    "'[^']+'",
}

-- Plugins (leader required by replay + cmdpicker)
config.leader = { key = "F12", mods = "NONE", timeout_milliseconds = 1000 }

local resurrect = wezterm.plugin.require("https://github.com/StephenGemin/resurrect.wezterm")
resurrect.setup(config, { status_bar = false })
-- Drop resurrect's Alt+d (fuzzy delete) so tmux M-d last-window receives it.
for i = #config.keys, 1, -1 do
    if config.keys[i].key == "d" and config.keys[i].mods == "ALT" then
        table.remove(config.keys, i)
    end
end

local modal = wezterm.plugin.require("https://github.com/MLFlexer/modal.wezterm")
modal.apply_to_config(config)
modal.set_default_keys(config)
wezterm.on("modal.enter", function(name, window, pane)
    modal.set_right_status(window, name)
    modal.set_window_title(pane, name)
end)
wezterm.on("modal.exit", function(_, window, pane)
    window:set_right_status("")
    modal.reset_window_title(pane)
end)

local wezterm_replay = wezterm.plugin.require("https://github.com/btrachey/wezterm-replay")
wezterm_replay.apply_to_config(config)

local cmdpicker = wezterm.plugin.require("https://github.com/abidibo/wezterm-cmdpicker")
cmdpicker.apply_to_config(config, { title = "Command Palette" })

-- Disable enhanced keyboard protocols so WezTerm sends standard ASCII control codes (preserves Ctrl+B prefix).
config.allow_win32_input_mode = false
config.enable_csi_u_key_encoding = false
config.enable_kitty_keyboard = false

-- After plugins: default CTRL+V is PasteFrom. Bare WezTerm needs that.
-- Inside tmux, send raw C-v so clip.sh paste-tmux runs (same idea as Ctrl+B).
wezterm.on("paste-or-send", function(window, pane)
    local name = pane:get_foreground_process_name() or ""
    local title = pane:get_title() or ""
    local vars = pane:get_user_vars()
    local is_tmux = name:find("tmux")
        or (vars and vars.WEZTERM_IN_TMUX == "1")
        or title:find("❐")
        or title:find("●")
        or title:find("tmux")
    if is_tmux then
        window:perform_action(act.SendString("\x16"), pane)
    else
        window:perform_action(act.PasteFrom("Clipboard"), pane)
    end
end)
if host_os ~= "macos" then
    table.insert(config.keys, {
        key = "v",
        mods = "CTRL",
        action = wezterm.action.EmitEvent("paste-or-send"),
    })
    table.insert(config.keys, {
        key = "V",
        mods = "CTRL",
        action = wezterm.action.EmitEvent("paste-or-send"),
    })
end

return config
