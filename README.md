# Dotfiles setup

Run one command after the Linux installer has set up the disk and boot.
The target is a minimal, bootable **x86_64** system with **systemd**, working
internet access, and a normal user who can run `sudo`. Keep this checkout in
your home directory: the installed configs are links to its files.

## Install

From the checkout, as the user who will log in to the desktop:

```sh
./setup --plan
./setup
```

`--plan` does not install packages, write files, or change services.
`--with-dev` adds Neovim, tmux, ripgrep, fd, and fzf.
`--no-login` leaves the greeter and default boot target alone.
Use `./setup --config-only` to link missing desktop configs after a repo update.
It does not install packages, use `sudo`, or restart the session.

| Base install | Repositories | Differences |
| --- | --- | --- |
| Fedora 44 | Fedora and updates | Uses TuneD for power profiles and nnn for files. |
| Arch Linux | core and extra | Includes a full system upgrade in the package transaction. Uses Yazi for files. |
| Debian 13 (trixie) | main | Uses nnn and a basic labwc right-click menu. The stock Waybar does not show the workspace buttons; the workspace keys still work. |

Other distros, derivatives, and versions need their own package and service
checks. The script stops before installation if it does not recognize the
base system. It does not infer support from `ID_LIKE`.

## What it changes

- Installs Mesa graphics, Xwayland, PipeWire/WirePlumber audio, Bluetooth,
  polkit and desktop portals, labwc, Waybar, Foot, a file browser, and Firefox.
- Enables audio for the next user session and Bluetooth for the next boot.
  It does not replace the networking from your installer.
- Links your desktop configs. It keeps existing files and initializes only
  missing theme links. The shared labwc config uses the Italian keyboard layout.
- If there is no existing greeter, configures `greetd` with `tuigreet` and
  sets the default boot target to `graphical.target`. It backs up the stock
  greetd config to `/etc/greetd/config.toml.before-dotfiles`.
- Installs JetBrainsMono Nerd Font from the distro on Arch, or from a pinned,
  checksum-verified upstream release on Fedora and Debian.

The kernel, bootloader, firmware, network configuration, and disk layout stay
under the base installer. This setup does not add NVIDIA proprietary drivers,
set the ASUS MUX, install Steam, Docker, or VPN clients, add third-party package
repositories, or disable any existing system services. On the hybrid GPU laptop,
test the AMD desktop path before setting up NVIDIA offload.

## Where scripts live

| Path | Purpose |
| --- | --- |
| `setup` and `scripts/setup/` | Desktop installer and distro package lists. |
| `labwc/.config/labwc/` | Session startup, idle timers, key bindings, and their helper scripts. |
| `waybar/.config/waybar/` | Panel config and themes. No separate installer. |
| `tmux/.config/tmux/` | tmux config and its helper scripts. |
| `rex/.config/rex/` | Rex config: the tmux keys translated to Lua for the trex client. Link with `bash scripts/dotlink rex`, then run `rex config reload`. |
| `vscodium/.config/VSCodium/User/` | Optional VSCodium user settings. |
| `vim/.vimrc` | Vim settings: mouse support and fzf.vim keys. Plugins stay in `~/.vim/pack`. |
| `bash/.bashrc.d/` | Bash snippets that `~/.bashrc` sources. `zz-auto-trex.sh` starts trex, except inside tmux, inside a Rex pane, on a terminal with no size (the hidden WSL login shell), or with `DOTFILES_NO_AUTO_TREX=1`. Link with `bash scripts/dotlink bash`. |
| `scripts/` | Shared commands such as `theme`, `svc`, and `dotlink`. `bootstrap` is separate and sets up SSH and tmux on Debian or Ubuntu. |

Edit the files in the repo. The corresponding files in `~/.config` are links,
not separate copies. New files need links before the desktop can use them.

`system/etc/` and `system/repos/` contain optional system configs.
`./setup` does not install these files.

## Vim settings

Run `bash scripts/dotlink vim` to link `~/.vimrc`. The file is in your home
folder, not in `~/.config/vim`, because Vim loads `~/.vim/pack` only with a
home-folder vimrc. The command keeps an existing `~/.vimrc`. Move that file
away first if you want the link.

## VSCodium settings

Run `bash scripts/dotlink --config-only vscodium` to link the settings.
The command keeps any existing `~/.config/VSCodium/User/settings.json`.
The integrated terminal sets `DOTFILES_NO_AUTO_TREX=1`, so
`bash/.bashrc.d/zz-auto-trex.sh` does not start trex there.
These settings disable Workspace Trust. Enable it if you open unfamiliar workspaces.

## Check the result

1. Reboot. Log in through greetd, or select `labwc` in your existing greeter.
   If you used `--no-login`, you can run `labwc` from a local TTY.
2. Confirm Waybar starts. Press Super+Enter to open Foot.
3. Confirm the network still works. Run `wpctl status` and play audio.
4. Run `./setup` again. Confirm it keeps your config and does not replace the
   greeter.

If the new greeter fails, switch to another TTY with Ctrl+Alt+F2. To restore
text-only boot, run `sudo systemctl disable greetd.service` and
`sudo systemctl set-default multi-user.target`, then reboot.

Run `bash tests/setup.sh` to check the plans and repeatable config linking
without installing anything. The full boot, graphics, and audio checks require
a VM or the target hardware.
