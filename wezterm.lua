-- Pull in the wezterm API
local wezterm = require 'wezterm'

-- This will hold the configuration.
local config = wezterm.config_builder()

-- Format tab title: index: CWD - custom_title
wezterm.on('format-tab-title', function(tab, tabs, panes, config, hover, max_width)
  -- Wrap in pcall to catch errors
  local success, result = pcall(function()
    local title = tostring(tab.tab_index + 1)

    -- Add activity indicator for inactive tabs with unseen output
    if not tab.is_active and tab.active_pane and tab.active_pane.has_unseen_output then
      title = title .. '●'
    end

    title = title .. ': '

  -- Add CWD with ~ replacement and path compression
  if tab.active_pane and tab.active_pane.current_working_dir then
    local cwd = tab.active_pane.current_working_dir.file_path or tab.active_pane.current_working_dir
    local home = os.getenv('HOME')

    -- Replace HOME with ~
    if home and cwd:sub(1, #home) == home then
      cwd = '~' .. cwd:sub(#home + 1)
    end

    -- If path has intermediate dirs, show as ~/.../basename
    local parts = {}
    for part in cwd:gmatch('[^/]+') do
      table.insert(parts, part)
    end

    if #parts > 2 and parts[1] == '~' then
      -- Show as ~/…/basename
      title = title .. '~/…/' .. parts[#parts]
    elseif #parts > 1 then
      -- Show last component or full compressed path
      title = title .. cwd
    else
      title = title .. (cwd ~= '' and cwd or '/')
    end
  end

  -- Add custom tab title if set
  if tab.tab_title and #tab.tab_title > 0 then
    title = title .. ' - ' .. tab.tab_title
  end

    -- Return formatted title structure
    return {
      { Text = tostring(title) },
    }
  end)

  if success then
    return result
  else
    -- On error, log and return a simple title
    wezterm.log_error('format-tab-title error: ' .. tostring(result))
    return tostring(tab.tab_index + 1) .. ': ERROR'
  end
end)

-- This is where you actually apply your config choices.

-- For example, changing the initial geometry for new windows:
config.initial_cols = 120
config.initial_rows = 28

-- or, changing the font size and color scheme.
config.font = wezterm.font('JetBrainsMono Nerd Font')
config.font_size = 10
config.color_scheme = 'AdventureTime'

-- Let Option key work normally (for typing special characters on macOS)
config.send_composed_key_when_left_alt_is_pressed = true
config.send_composed_key_when_right_alt_is_pressed = true

-- Prevent applications from overriding tab titles
config.enable_title_reporting = false

-- Disable default keybindings, pass through to terminal
config.keys = {
  {
    key = 'Enter',
    mods = 'OPT',
    action = wezterm.action.DisableDefaultAssignment,
  },
  {
    key = 'Enter',
    mods = 'SHIFT',
    action = wezterm.action.SendString '\n',
  },
  {
    key = 'k',
    mods = 'CMD',
    action = wezterm.action.ClearScrollback 'ScrollbackAndViewport',
  },
  {
    key = 't',
    mods = 'CMD|SHIFT',
    action = wezterm.action.PromptInputLine {
      description = 'Enter new tab title:',
      action = wezterm.action_callback(function(window, pane, line)
        if line then
          window:active_tab():set_title(line)
        end
      end),
    },
  },
}

-- Finally, return the configuration to wezterm:
return config