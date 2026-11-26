rex.bind("ctrl+a>c", "client.tab.new")
rex.bind("ctrl+a>ctrl+c", "client.tab.new")
rex.bind("ctrl+a>z", "pane.zoom")
rex.bind("ctrl+a>t", "client.toolbar.reveal")

rex.bind("ctrl+a>h", "pane.focus.left")
rex.bind("ctrl+a>j", "pane.focus.down")
rex.bind("ctrl+a>k", "pane.focus.up")
rex.bind("ctrl+a>l", "pane.focus.right")

rex.bind("ctrl+a>v", "pane.split.right")
rex.bind("ctrl+a>s", "pane.split.down")

-- tmux: tmux.reset.conf and tmux.conf.
-- Preserve the current file's eight bindings by user decision.
-- Rex rejects the supplied ^a spelling; ctrl+a is the approved correction.
rex.bind("ctrl+a>shift+h", "client.tab.previous")
rex.bind("ctrl+a>r", "client.tab.rename")
rex.bind("ctrl+a>shift+\\", "pane.split", { direction = "down" })
rex.bind("ctrl+a>shift+'", "session.switch")
rex.mode("repeat", { exclusive = true })
rex.bind("ctrl+a>ctrl+r", "client.tab.rename")
rex.bind("repeat/enter", "client.mode.exit")
rex.bind("repeat/escape", "client.mode.exit")
rex.bind("ctrl+a>,", "pane.resize", { amount = 20, direction = "left" })
rex.bind("repeat/,", "pane.resize", { amount = 20, direction = "left" })
rex.bind("ctrl+a>.", "pane.resize", { amount = 20, direction = "right" })
rex.bind("repeat/.", "pane.resize", { amount = 20, direction = "right" })
rex.bind("ctrl+a>-", "pane.resize", { amount = 7, direction = "down" })
rex.bind("repeat/-", "pane.resize", { amount = 7, direction = "down" })
rex.bind("ctrl+a>=", "pane.resize", { amount = 7, direction = "up" })
rex.bind("repeat/=", "pane.resize", { amount = 7, direction = "up" })
rex.bind("ctrl+a>x", "pane.move", { direction = "down" })
rex.bind("ctrl+a>shift+s", "session.switch")
rex.bind("ctrl+a>shift+r", "client.config.reload")
-- Cycles tabs; with exactly two tabs this toggles between them, without tracking.
rex.bind("ctrl+a>ctrl+a", "client.tab.next")

-- Ctrl+A is the normal-mode prefix; keep the existing modal bindings below.
for index = 1, 9 do
  rex.bind("ctrl+a>" .. index, "client.tab.goto", { index = index })
end
rex.bind("ctrl+a>p", "pane.new_floating")

-- Floating minimize/restore popup logic stays here.
local function tmux_window(ctx)
  local view = assert(rex.session.view{ session_id = ctx.session_id })
  for _, window in ipairs(view.windows or {}) do
    if not ctx.block_id and window.window_id == view.active_window_id then return window end
    for _, layer in ipairs(window.layers or {}) do
      for _, block in ipairs(layer.blocks or {}) do
        if block.block_id == ctx.block_id then return window end
      end
    end
  end
  error("The source pane is no longer in a tab")
end

local function tmux_popup(ctx, window, label, command)
  return assert(rex.session.new_layer{
    session_id = ctx.session_id,
    window_id = window.window_id,
    bounds = { 0.1, 0.1, 0.8, 0.8 },
    focus = true,
    layout = rex.layout.block{
      flavor = "com.superlogical.terminal.shell",
      label = label,
      options = { command = command, exit = { on_completion = true } },
    },
  })
end

rex.bind("ctrl+a>[", "pane.copy_mode.enter")

rex.action{
  name = "tmux_restore_float",
  title = "Restore Floating Pane",
  args = { layer_id = "string" },
  run = function(ctx, args)
    return assert(rex.call("session.set_layer_state", {
      session_id = ctx.session_id, layer_id = args.layer_id, state = "normal", focus = true,
    }))
  end,
}

rex.action{
  name = "tmux_minimize_restore",
  title = "Minimize or Restore Floating Pane",
  run = function(ctx)
    local window = tmux_window(ctx)
    local focused = ctx.block_id or window.focused_block_id
    local hidden = {}
    for _, layer in ipairs(window.layers or {}) do
      if layer.kind == "floating" then
        if layer.state == "minimized" then
          hidden[#hidden + 1] = layer
        else
          for _, block in ipairs(layer.blocks or {}) do
            if block.block_id == focused then
              return assert(rex.call("session.set_layer_state", {
                session_id = ctx.session_id, layer_id = layer.layer_id, state = "minimized",
              }))
            end
          end
        end
      end
    end
    if #hidden == 0 then return end
    if #hidden == 1 then
      return assert(rex.invoke("tmux_restore_float", { layer_id = hidden[1].layer_id }))
    end
    local rows = {}
    for index, layer in ipairs(hidden) do
      local labels = {}
      for _, block in ipairs(layer.blocks or {}) do
        labels[#labels + 1] = (block.label or block.block_id):gsub("[%c]", " ")
      end
      rows[#rows + 1] = layer.layer_id .. "\t" .. index .. ": " .. table.concat(labels, " | ")
    end
    return tmux_popup(ctx, window, "Restore minimized pane", {
      "/bin/bash", "-c", [=[
set -e
# Ignore global fzf customizations so this picker stays self-contained.
if selected=$(printf '%s\n' "$2" | FZF_DEFAULT_OPTS= FZF_DEFAULT_OPTS_FILE=/dev/null \
  fzf --no-multi --delimiter=$'\t' --with-nth=2.. --layout=reverse \
    --prompt='Restore pane > ' --header='Enter: restore | Esc: cancel'); then
  rex do -s "$1" tmux_restore_float layer_id="${selected%%$'\t'*}"
else
  status=$?
  if [ "$status" -ne 1 ] && [ "$status" -ne 130 ]; then exit "$status"; fi
fi
]=], "rex-restore", ctx.session_id, table.concat(rows, "\n"),
    })
  end,
}
rex.bind("ctrl+a>m", "tmux_minimize_restore")

-- zellij: config.kdl; clear-defaults=true (only explicit source bindings).
-- Normal is global. Global ctrl+a stays a prefix by user decision.
-- Modes with persistent controls stay exclusive; then_normal handles action+Normal.
rex.action{
  name  = "then_normal",
  title = "Run an action and return to normal mode",
  args  = { action = "string", args = "object?" },
  run   = function(ctx, args)
    rex.client.queue(args.action, args.args or {})
    rex.client.queue("client.mode.exit_all")
  end,
}
local zellij_modes = {
  "", "locked", "resize", "pane", "tab", "scroll", "search",
  "entersearch", "renametab", "renamepane", "session", "tmux",
}
for _, name in ipairs(zellij_modes) do
  if name ~= "" then
    rex.mode(name, { exclusive = true })
  end
end

rex.bind("locked/ctrl+g", "client.mode.exit_all")
rex.bind("resize/ctrl+n", "client.mode.exit_all")
rex.bind("resize/h", "pane.resize", { direction = "left" })
rex.bind("resize/left", "pane.resize", { direction = "left" })
rex.bind("resize/j", "pane.resize", { direction = "down" })
rex.bind("resize/down", "pane.resize", { direction = "down" })
rex.bind("resize/k", "pane.resize", { direction = "up" })
rex.bind("resize/up", "pane.resize", { direction = "up" })
rex.bind("resize/l", "pane.resize", { direction = "right" })
rex.bind("resize/right", "pane.resize", { direction = "right" })

rex.bind("pane/h", "then_normal", { action = "pane.focus", args = { direction = "left" } })
rex.bind("pane/left", "then_normal", { action = "pane.focus", args = { direction = "left" } })
rex.bind("pane/l", "then_normal", { action = "pane.focus", args = { direction = "right" } })
rex.bind("pane/right", "then_normal", { action = "pane.focus", args = { direction = "right" } })
rex.bind("pane/j", "then_normal", { action = "pane.focus", args = { direction = "down" } })
rex.bind("pane/down", "then_normal", { action = "pane.focus", args = { direction = "down" } })
rex.bind("pane/k", "then_normal", { action = "pane.focus", args = { direction = "up" } })
rex.bind("pane/up", "then_normal", { action = "pane.focus", args = { direction = "up" } })
rex.bind("pane/n", "then_normal", { action = "pane.split", args = { direction = "auto" } })
rex.bind("pane/d", "then_normal", { action = "pane.split", args = { direction = "down" } })
rex.bind("pane/x", "then_normal", { action = "pane.close" })
rex.bind("pane/z", "then_normal", { action = "pane.zoom" })

rex.bind("tab/ctrl+t", "client.mode.exit_all")
rex.bind("tab/h", "then_normal", { action = "client.tab.previous" })
rex.bind("tab/left", "then_normal", { action = "client.tab.previous" })
rex.bind("tab/up", "then_normal", { action = "client.tab.previous" })
rex.bind("tab/k", "then_normal", { action = "client.tab.previous" })
rex.bind("tab/l", "then_normal", { action = "client.tab.next" })
rex.bind("tab/right", "then_normal", { action = "client.tab.next" })
rex.bind("tab/down", "then_normal", { action = "client.tab.next" })
rex.bind("tab/j", "then_normal", { action = "client.tab.next" })
rex.bind("tab/n", "then_normal", { action = "client.tab.new" })
rex.bind("tab/x", "then_normal", { action = "client.tab.close" })
rex.bind("tab/b", "then_normal", { action = "pane.move_to_new_tab" })
rex.bind("tab/1", "then_normal", { action = "client.tab.goto", args = { index = 1 } })
rex.bind("tab/2", "then_normal", { action = "client.tab.goto", args = { index = 2 } })
rex.bind("tab/3", "then_normal", { action = "client.tab.goto", args = { index = 3 } })
rex.bind("tab/4", "then_normal", { action = "client.tab.goto", args = { index = 4 } })
rex.bind("tab/5", "then_normal", { action = "client.tab.goto", args = { index = 5 } })
rex.bind("tab/6", "then_normal", { action = "client.tab.goto", args = { index = 6 } })
rex.bind("tab/7", "then_normal", { action = "client.tab.goto", args = { index = 7 } })
rex.bind("tab/8", "then_normal", { action = "client.tab.goto", args = { index = 8 } })
rex.bind("tab/9", "then_normal", { action = "client.tab.goto", args = { index = 9 } })

rex.bind("scroll/ctrl+s", "client.mode.exit_all")
-- Fullscreen apps such as Pi own their history; send their paging keys.
rex.bind("scroll/ctrl+j", "pane.send_key", { key = "pagedown" })
rex.bind("scroll/ctrl+k", "pane.send_key", { key = "pageup" })
rex.bind("search/ctrl+/", "client.mode.exit_all")
rex.bind("entersearch/ctrl+s", "client.mode.enter", { name = "scroll" })
rex.bind("entersearch/esc", "client.mode.enter", { name = "scroll" })
rex.bind("entersearch/enter", "client.mode.enter", { name = "search" })
rex.bind("renametab/ctrl+c", "client.mode.exit_all")
rex.bind("renamepane/ctrl+c", "client.mode.exit_all")
rex.bind("session/ctrl+x", "client.mode.enter", { name = "scroll" })

rex.bind("tmux/[", "client.mode.enter", { name = "scroll" })
rex.bind("tmux/ctrl+b", "then_normal", { action = "pane.send_key", args = { key = "ctrl+b" } })
rex.bind("tmux/shift+'", "then_normal", { action = "pane.split", args = { direction = "down" } })
rex.bind("tmux/shift+5", "then_normal", { action = "pane.split", args = { direction = "right" } })
rex.bind("tmux/z", "then_normal", { action = "pane.zoom" })
rex.bind("tmux/c", "then_normal", { action = "client.tab.new" })
rex.bind("tmux/,", "client.mode.enter", { name = "renametab" })
rex.bind("tmux/p", "then_normal", { action = "client.tab.previous" })
rex.bind("tmux/n", "then_normal", { action = "client.tab.next" })
rex.bind("tmux/left", "then_normal", { action = "pane.focus", args = { direction = "left" } })
rex.bind("tmux/right", "then_normal", { action = "pane.focus", args = { direction = "right" } })
rex.bind("tmux/down", "then_normal", { action = "pane.focus", args = { direction = "down" } })
rex.bind("tmux/up", "then_normal", { action = "pane.focus", args = { direction = "up" } })
rex.bind("tmux/h", "then_normal", { action = "pane.focus", args = { direction = "left" } })
rex.bind("tmux/l", "then_normal", { action = "pane.focus", args = { direction = "right" } })
rex.bind("tmux/j", "then_normal", { action = "pane.focus", args = { direction = "down" } })
rex.bind("tmux/k", "then_normal", { action = "pane.focus", args = { direction = "up" } })
rex.bind("tmux/o", "pane.focus_next")
rex.bind("tmux/x", "then_normal", { action = "pane.close" })

-- Expand shared blocks once per mode; explicit entries override shared entries,
-- even when unsupported, so they do not silently acquire a different action.
for _, name in ipairs(zellij_modes) do
  local prefix = name == "" and "" or name .. "/"
  if name ~= "locked" then
    rex.bind(prefix .. "ctrl+g", "client.mode.enter", { name = "locked" })
    rex.bind(prefix .. "alt+n", "pane.split", { direction = "auto" })
    rex.bind(prefix .. "alt+h", "pane.focus", { direction = "left" })
    rex.bind(prefix .. "alt+left", "pane.focus", { direction = "left" })
    rex.bind(prefix .. "alt+l", "pane.focus", { direction = "right" })
    rex.bind(prefix .. "alt+right", "pane.focus", { direction = "right" })
    rex.bind(prefix .. "alt+j", "pane.focus", { direction = "down" })
    rex.bind(prefix .. "alt+down", "pane.focus", { direction = "down" })
    rex.bind(prefix .. "alt+k", "pane.focus", { direction = "up" })
    rex.bind(prefix .. "alt+up", "pane.focus", { direction = "up" })
    if name ~= "" then
      if name ~= "entersearch" then
        rex.bind(prefix .. "enter", "client.mode.exit_all")
      end
      if name ~= "entersearch" and name ~= "renametab" and name ~= "renamepane" then
        rex.bind(prefix .. "esc", "client.mode.exit_all")
      end
    end
    if name ~= "" and name ~= "pane" then
      rex.bind(prefix .. "ctrl+a", "client.mode.enter", { name = "pane" })
    end
    if name ~= "resize" then
      rex.bind(prefix .. "ctrl+n", "client.mode.enter", { name = "resize" })
    end
    if name ~= "scroll" and name ~= "entersearch" then
      rex.bind(prefix .. "ctrl+s", "client.mode.enter", { name = "scroll" })
    end
    if name ~= "session" then
      rex.bind(prefix .. "ctrl+x", "client.mode.enter", { name = "session" })
    end
    if name ~= "tab" then
      rex.bind(prefix .. "ctrl+t", "client.mode.enter", { name = "tab" })
    end
    if name ~= "renametab" then
      rex.bind(prefix .. "alt+r", "client.mode.enter", { name = "renametab" })
    end
    if name ~= "tmux" and name ~= "scroll" and name ~= "search" then
      rex.bind(prefix .. "ctrl+b", "client.mode.enter", { name = "tmux" })
    end
  end
end

-- Herdr: config.toml. No supported bindings; prefix+alt+g remains unbound.

-- Ghostty: config. No key bindings to migrate.

-- WezTerm: wezterm.lua.
rex.bind("ctrl+q", "client.window.fullscreen.toggle")
rex.bind("ctrl+'", "com.superlogical.terminal.clear")

-- URLs from the focused pane’s scrollback, in a floating fuzzy picker.
require("plugins.rex-fzf-url").setup({ key = "ctrl+a>u" })

-- Rexessions: local sessions with fuzzy search and terminal previews.
dofile(os.getenv("HOME") .. "/projects/rexessions/init.lua").setup({
  key = "ctrl+a>o",
})
