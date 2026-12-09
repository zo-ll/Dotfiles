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

-- ── Remote mode (F12, until F12) ────────────────────────────────────────────
-- For a tmux or trex inside this one, such as `ssh work` or `ssh work-trex`.
-- All keys go to the pane. This loop must come after all other bindings.
rex.action{
  name = "pass_key",
  title = "Pass Key to the Pane",
  args = { key = "string" },
  repeats = true,
  run = function(ctx, args)
    local mods, name = {}, args.key:match("[^+]+$")
    for _, m in ipairs({ "shift", "ctrl", "alt", "super" }) do
      if ("+" .. args.key):find("+" .. m .. "+", 1, true) then mods[#mods + 1] = m end
    end
    local char = #name == 1
    local arrow = ({ left = true, right = true, up = true, down = true })[name]
    rex.call("block.event", {
      session_id = ctx.session_id,
      block_id = ctx.block_id,
      event = { type = "key", payload = {
        key = char and "key_" .. name or arrow and "arrow_" .. name or name,
        mods = table.concat(mods, "+"),
        consumed_mods = "",
        text = "",
        unshifted_codepoint = char and name:byte() or 0,
        composing = false,
        action = "press",
      } },
    })
  end,
}
rex.bind("f12", "client.mode.enter", { name = "remote" })
rex.bind("remote/f12", "client.mode.exit")
local passed = { f12 = true }
local function pass(key)
  if not passed[key] then
    passed[key] = true
    rex.bind("remote/" .. key, "pass_key", { key = key })
  end
end
pass("escape") -- without this, Escape leaves the mode
for _, b in ipairs(rex.bindings()) do
  if not b.mode then pass(b.key:match("^[^>]+")) end
end

-- trex from v0.2.8 passes every key itself, and hides its status line, so only
-- the inner one shows. Rex checks this newer binding of F12 first. An older trex
-- does not know client.pass_keys and uses the remote mode above. Remove that mode
-- when every trex is v0.2.8 or newer.
rex.bind("f12", "client.pass_keys")
