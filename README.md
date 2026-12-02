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

The old Fedora installer is still available as `./setup-fedora-legacy`.
It can stop Docker, NordVPN, ABRT, and rsyslog. Do not run it on a server that
needs those services.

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
