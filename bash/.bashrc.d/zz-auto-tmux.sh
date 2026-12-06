# Sourced by ~/.bashrc through its ~/.bashrc.d loop. The zz prefix makes it
# run after the other snippets there.
#
# Attach to the Rex session "default" with trex in a new interactive
# terminal, except where the terminal already multiplexes or opts out:
# - inside tmux (TMUX is set)
# - inside a Rex pane (Rex sets REX_BLOCK in every terminal it runs)
# - when DOTFILES_NO_AUTO_TMUX=1, as the VSCodium terminal and trex set it
# rex server start does nothing when the server already runs.
case $- in *i*) ;; *) return ;; esac
if [ "${DOTFILES_NO_AUTO_TMUX:-}" != 1 ] && [ -z "${TMUX:-}" ] && [ -z "${REX_BLOCK:-}" ] &&
    command -v trex >/dev/null && command -v rex >/dev/null; then
    rex server start >/dev/null && trex default
fi

# tmux, before trex:
# if [ "${DOTFILES_NO_AUTO_TMUX:-}" != 1 ] && [ -z "${TMUX:-}" ] && [ -z "${REX_BLOCK:-}" ] &&
#     command -v tmux >/dev/null; then
#     tmux attach-session -t default 2>/dev/null || tmux new-session -s default
# fi
