-- Rex key bindings, translated from tmux/.config/tmux/tmux.conf.
-- trex (the terminal client) performs these actions. The prefix is Alt+q:
-- "alt+q>p>n" is Alt+q, then p, then n.

-- ── Pane navigation (global, no prefix) ─────────────────────────────────────
rex.bind("alt+h", "pane.focus", { direction = "left" })
rex.bind("alt+j", "pane.focus", { direction = "down" })
rex.bind("alt+k", "pane.focus", { direction = "up" })
rex.bind("alt+l", "pane.focus", { direction = "right" })
rex.bind("alt+left", "pane.focus", { direction = "left" })
rex.bind("alt+down", "pane.focus", { direction = "down" })
rex.bind("alt+up", "pane.focus", { direction = "up" })
rex.bind("alt+right", "pane.focus", { direction = "right" })

-- ── Floating terminal (global, no prefix) ───────────────────────────────────
rex.bind("alt+f", "pane.toggle_floating")

-- ── Window by number (prefix 1-9, as on the status line) ────────────────────
for n = 1, 9 do
  rex.bind("alt+q>" .. n, "window.focus", { number = n })
end

-- ── Quick detach (prefix d d) ───────────────────────────────────────────────
rex.bind("alt+q>d>d", "client.detach")

-- ── Copy mode (prefix [) ────────────────────────────────────────────────────
rex.bind("alt+q>[", "copy.enter")

-- ── Undo the last close of a pane, window or session (prefix u) ─────────────
rex.bind("alt+q>u", "session.undo_close")

-- ── List of the keys (prefix h) ─────────────────────────────────────────────
rex.bind("alt+q>h", "client.keys")

-- ── Command palette (prefix c l) ────────────────────────────────────────────
rex.bind("alt+q>c>l", "client.palette")

-- ── Window table (Alt+q w) ──────────────────────────────────────────────────
rex.bind("alt+q>w>k", "window.close")
rex.bind("alt+q>w>q", "window.close")
rex.bind("alt+q>w>n", "window.new")
rex.bind("alt+q>w>r", "window.rename")
rex.bind("alt+q>w>s", "window.send")

-- ── Window mode (Alt+q w m, until Enter or Escape) ──────────────────────────
rex.mode("window", { exclusive = true })
rex.bind("alt+q>w>m", "client.mode.enter", { name = "window" })
for _, key in ipairs({ "h", "left" }) do rex.bind("window/" .. key, "client.tab.previous") end
for _, key in ipairs({ "l", "right" }) do rex.bind("window/" .. key, "client.tab.next") end
rex.bind("window/enter", "client.mode.exit")

-- ── Session table (Alt+q s) ─────────────────────────────────────────────────
rex.bind("alt+q>s>k", "session.destroy")
rex.bind("alt+q>s>q", "session.destroy")
rex.bind("alt+q>s>n", "session.new")
rex.bind("alt+q>s>r", "session.rename")
rex.bind("alt+q>s>l", "session.pick")
rex.bind("alt+q>s>s", "session.save")
rex.bind("alt+q>s>p", "session.restore")
rex.bind("alt+q>s>d", "session.delete_saved")

-- ── Pane table (Alt+q p) ────────────────────────────────────────────────────
rex.bind("alt+q>p>k", "pane.close")
rex.bind("alt+q>p>q", "pane.close")
rex.bind("alt+q>p>n", "pane.split") -- layout: master-stack, horizontal or vertical
rex.bind("alt+q>p>z", "pane.zoom")

-- ── Resize mode (Alt+q p r, until Enter or Escape) ──────────────────────────
rex.mode("resize", { exclusive = true })
rex.bind("alt+q>p>r", "client.mode.enter", { name = "resize" })
for dir, keys in pairs({ left = { "h", "left" }, down = { "j", "down" }, up = { "k", "up" }, right = { "l", "right" } }) do
  for _, key in ipairs(keys) do
    rex.bind("resize/" .. key, "pane.resize", { direction = dir })
  end
end
rex.bind("resize/enter", "client.mode.exit")

-- ── Move mode (Alt+q p m, until Enter or Escape) ────────────────────────────
rex.mode("move", { exclusive = true })
rex.bind("alt+q>p>m", "client.mode.enter", { name = "move" })
for dir, keys in pairs({ left = { "h", "left" }, down = { "j", "down" }, up = { "k", "up" }, right = { "l", "right" } }) do
  for _, key in ipairs(keys) do
    rex.bind("move/" .. key, "pane.move", { direction = dir })
  end
end
rex.bind("move/enter", "client.mode.exit")

-- ── Nav mode, for a phone (Shift+Tab m, Alt+m or Alt+q m, until Escape, Enter or q)
-- One plain key for each action, because a phone keyboard has no Alt.
-- Only letters, digits, Tab and arrows: mobile terminals send them reliably.
-- Shift+Tab is a prefix, so Shift+Tab Shift+Tab types a real Shift+Tab
-- (ESC [ Z) into the pane, as for Claude Code.
rex.mode("nav", { exclusive = true })
rex.bind("shift+tab>m", "client.mode.enter", { name = "nav" })
rex.bind("shift+tab>shift+tab", "com.superlogical.terminal.write", { data = "\27[Z" })
rex.bind("alt+m", "client.mode.enter", { name = "nav" })
rex.bind("alt+q>m", "client.mode.enter", { name = "nav" })
for dir, keys in pairs({ left = { "h", "left" }, down = { "j", "down" }, up = { "k", "up" }, right = { "l", "right" } }) do
  for _, key in ipairs(keys) do
    rex.bind("nav/" .. key, "pane.focus", { direction = dir })
  end
end
for n = 1, 9 do
  rex.bind("nav/" .. n, "window.focus", { number = n })
end
for _, key in ipairs({ "n", "tab" }) do rex.bind("nav/" .. key, "client.tab.next") end
rex.bind("nav/p", "client.tab.previous")
rex.bind("nav/z", "pane.zoom")
rex.bind("nav/f", "pane.toggle_floating")
rex.bind("nav/s", "session.pick")
rex.bind("nav/c", "client.palette")
rex.bind("nav/y", "copy.enter")
rex.bind("nav/u", "session.undo_close")
rex.bind("nav/x", "client.keys")
for _, key in ipairs({ "q", "enter" }) do rex.bind("nav/" .. key, "client.mode.exit") end

-- ── Pass keys (F12, until F12) ─────────────────────────────────────────────
-- For a tmux or trex inside this one, such as `ssh work` or `ssh work-trex`.
-- trex sends every key to the pane, and hides its status line, so only the inner
-- one shows.
rex.bind("f12", "client.pass_keys")
