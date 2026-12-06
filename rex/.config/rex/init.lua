-- Rex key bindings, translated from tmux/.config/tmux/tmux.conf.
-- trex (the terminal client) performs these actions. The prefix is Alt+q:
-- "alt+q>p>3" is Alt+q, then p, then 3.

-- ── Pane navigation (global, no prefix) ─────────────────────────────────────
rex.bind("alt+h", "pane.focus", { direction = "left" })
rex.bind("alt+j", "pane.focus", { direction = "down" })
rex.bind("alt+k", "pane.focus", { direction = "up" })
rex.bind("alt+l", "pane.focus", { direction = "right" })
rex.bind("alt+left", "pane.focus", { direction = "left" })
rex.bind("alt+down", "pane.focus", { direction = "down" })
rex.bind("alt+up", "pane.focus", { direction = "up" })
rex.bind("alt+right", "pane.focus", { direction = "right" })

-- ── Window navigation (global, no prefix) ───────────────────────────────────
rex.bind("alt+shift+h", "client.tab.previous")
rex.bind("alt+shift+l", "client.tab.next")
rex.bind("alt+shift+left", "client.tab.previous")
rex.bind("alt+shift+right", "client.tab.next")

-- ── Window by number (prefix 1-9, as on the status line) ────────────────────
for n = 1, 9 do
  rex.bind("alt+q>" .. n, "window.focus", { number = n })
end

-- ── Quick detach (prefix d d) ───────────────────────────────────────────────
rex.bind("alt+q>d>d", "client.detach")

-- ── Copy mode (prefix [) ────────────────────────────────────────────────────
rex.bind("alt+q>[", "copy.enter")

-- ── Window table (Alt+q w) ──────────────────────────────────────────────────
rex.bind("alt+q>w>k", "window.close")
rex.bind("alt+q>w>q", "window.close")
rex.bind("alt+q>w>n", "window.new")
rex.bind("alt+q>w>r", "window.rename")

-- ── Session table (Alt+q s) ─────────────────────────────────────────────────
rex.bind("alt+q>s>k", "session.destroy")
rex.bind("alt+q>s>q", "session.destroy")
rex.bind("alt+q>s>n", "session.new")
rex.bind("alt+q>s>r", "session.rename")
rex.bind("alt+q>s>l", "session.pick")

-- ── Pane table (Alt+q p) ────────────────────────────────────────────────────
rex.bind("alt+q>p>k", "pane.close")
rex.bind("alt+q>p>q", "pane.close")
rex.bind("alt+q>p>n", "pane.split", { direction = "down" })
rex.bind("alt+q>p>3", "pane.split", { direction = "right", size = 30 })
rex.bind("alt+q>p>5", "pane.split", { direction = "right", size = 50 })
rex.bind("alt+q>p>7", "pane.split", { direction = "right", size = 70 })
rex.bind("alt+q>p>z", "pane.zoom")
