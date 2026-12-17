#!/usr/bin/env bash

# When a package is already at its newest version but still has uncommitted
# changes (e.g. left over from an interrupted run), nix-update commits with
# `git commit --template`, which opens $EDITOR. Keep the script non-interactive
# so a rerun can finish committing those updates instead of hanging/failing.
export GIT_EDITOR=true

# Tiny data, fonts, themes, completions, and pure-Python packages (fastest)
#nix-update --build --commit -u adw-gtk3
#nix-update --build --commit -u atool
#nix-update --build --commit -u bat-extras.core
#nix-update --build --commit -u cbonsai
#nix-update --build --commit -u diff-so-fancy
#nix-update --build --commit -u grc
#nix-update --build --commit -u --version-regex 'debian/(.*)' hostname-debian
#nix-update --build --commit -u hr
#nix-update --build --commit -u jetbrains-mono
#nix-update --build --commit -u lesspipe
#nix-update --build --commit -u lolcat
#nix-update --build --commit -u mkcert
#nix-update --build --commit -u ninvaders
#nix-update --build --commit -u nix-bash-completions
#nix-update --build --commit -u nix-zsh-completions
#nix-update --build --commit -u nixos-generators
#nix-update --build --commit -u noto-fonts-color-emoji
#nix-update --build --commit -u nsnake
#nix-update --build --commit -u octofetch
#nix-update --build --commit -u odt2txt
nix-update --build --commit -u oh-my-zsh
nix-update --build --commit -u oikb
nix-update --build --commit -u open-terminal
#nix-update --build --commit -u pokeget-rs
#nix-update --build --commit -u psmisc
#nix-update --build --commit -u pwgen
#nix-update --build --commit -u pwgen-secure
#nix-update --build --commit -u pydf
nix-update --build --commit -u python3Packages.fastmcp-tasks
nix-update --build --commit -u python3Packages.prefab-ui
nix-update --build --commit -u python3Packages.sqlacodegen
nix-update --build --commit -u python3Packages.textual-image
nix-update --build --commit -u python3Packages.textualeffects
nix-update --build --commit -u python3Packages.timestral
#nix-update --build --commit -u python3Packages.yq
#nix-update --build --commit -u ramfetch
#nix-update --build --commit -u semver-tool
#nix-update --build --commit -u snitch
nix-update --build --commit -u sqlit-tui
nix-update --build --commit -u treemd
# stdenv bootstrap dependency; bumping it causes a full host mass rebuild
# nix-update --build --commit -u which
nix-update --build --commit -u windows10-icons
#nix-update --build --commit -u xdg-terminal-exec
#nix-update --build --commit -u xdg-utils
#nix-update --build --commit -u zfxtop
nix-update --build --commit -u zsh-completions
nix-update --build --commit -u zsh-fzf-tab
nix-update --build --commit -u zsh-history-substring-search
nix-update --build --commit -u zsh-nix-shell

# Small CLI utilities
#nix-update --build --commit -u age
#nix-update --build --commit -u brightnessctl
#nix-update --build --commit -u cage
#nix-update --build --commit -u cfspeedtest
#nix-update --build --commit -u chafa
#nix-update --build --commit -u chroma
#nix-update --build --commit -u cliphist
#nix-update --build --commit -u cloudflare-cli
#nix-update --build --commit -u cpufetch
#nix-update --build --commit -u delta
#nix-update --build --commit -u direnv
#nix-update --build --commit -u dosfstools
#nix-update --build --commit -u dragon-drop
#nix-update --build --commit -u duperemove
#nix-update --build --commit -u ethtool
#nix-update --build --commit -u eza
#nix-update --build --commit -u fail2ban
#nix-update --build --commit -u fatrace
#nix-update --build --commit -u fbset
#nix-update --build --commit -u fd
#nix-update --build --commit -u fdupes
#nix-update --build --commit -u fzf
#nix-update --build --commit -u git-interactive-rebase-tool
#nix-update --build --commit -u glab-tui
#nix-update --build --commit -u glow
#nix-update --build --commit -u gotify-cli
#nix-update --build --commit -u gping
#nix-update --build --commit -u gpu-viewer
#nix-update --build --commit -u grim
#nix-update --build --commit -u gum
#nix-update --build --commit -u home-assistant-cli
#nix-update --build --commit -u htop
#nix-update --build --commit -u hwinfo
#nix-update --build --commit -u iproute2
#nix-update --build --commit -u iputils
nix-update --build --commit -u isponsorblocktv
#nix-update --build --commit -u jq
#nix-update --build --commit -u kexec-tools
#nix-update --build --commit -u khal
#nix-update --build --commit -u kmon
#nix-update --build --commit -u lazygit
#nix-update --build --commit -u lazyjournal
#nix-update --build --commit -u --version-regex 'libpwquality-(.*)' libpwquality
#nix-update --build --commit -u lsd
#nix-update --build --commit -u --version-regex 'B\.(.*)' lshw
#nix-update --build --commit -u lsof
#nix-update --build --commit -u mkpasswd
#nix-update --build --commit -u mtools
#nix-update --build --commit -u mtr
#nix-update --build --commit -u nano
#nix-update --build --commit -u ncdu
#nix-update --build --commit -u nftables
#nix-update --build --commit -u nix-doc
#nix-update --build --commit -u nix-update
#nix-update --build --commit -u nixpkgs-review
#nix-update --build --commit -u nvd
#nix-update --build --commit -u nvme-cli
#nix-update --build --commit -u onefetch
#nix-update --build --commit -u passt
#nix-update --build --commit -u pciutils
#nix-update --build --commit -u playerctl
#nix-update --build --commit -u podman-compose
#nix-update --build --commit -u radeontop
#nix-update --build --commit -u rainfrog
#nix-update --build --commit -u ripgrep
#nix-update --build --commit -u rtkit
#nix-update --build --commit -u scooter
#nix-update --build --commit -u slurp
#nix-update --build --commit -u smartmontools
#nix-update --build --commit -u --version-regex 'sshfs-(.*)' sshfs
#nix-update --build --commit -u strace
#nix-update --build --commit -u sudo
#nix-update --build --commit -u sysstat
#nix-update --build --commit -u systemctl-tui
#nix-update --build --commit -u tealdeer
#nix-update --build --commit -u --version-regex 'tig-(.*)' tig
#nix-update --build --commit -u tmux
#nix-update --build --commit -u trezord
#nix-update --build --commit -u w3m
#nix-update --build --commit -u wayland-utils
#nix-update --build --commit -u whois
#nix-update --build --commit -u wl-clipboard
#nix-update --build --commit -u wsdd
#nix-update --build --commit -u zoxide

# Medium CLI tools and utility packages
#nix-update --build --commit -u alacritty
nix-update --build --commit -u --version-regex '^v?([0-9]+\.[0-9]+\.[0-9]+)$' audio-cpp
#nix-update --build --commit -u avahi
#nix-update --build --commit -u bandwhich
#nix-update --build --commit -u bastet
#nix-update --build --commit -u bat
#nix-update --build --commit -u bind
#nix-update --build --commit -u bottom
#nix-update --build --commit -u btop
#nix-update --build --commit -u btrfs-progs
#nix-update --build --commit -u cava
#nix-update --build --commit -u certbot
#nix-update --build --commit -u clevis
#nix-update --build --commit -u dconf
#nix-update --build --commit -u dive
#nix-update --build --commit -u dtui
nix-update --build --commit -u ffmpegthumbnailer
#nix-update --build --commit -u fwupd
#nix-update --build --commit -u gh
#nix-update --build --commit -u git-lfs
#nix-update --build --commit -u glab
#nix-update --build --commit -u gnome-keyring
#nix-update --build --commit -u go-containerregistry
#nix-update --build --commit -u gotify-server
#nix-update --build --commit -u gvfs
#nix-update --build --commit -u immich-go
#nix-update --build --commit -u --version-regex '^v?([0-9]+\.[0-9]+\.[0-9]+)$' imv
#nix-update --build --commit -u jose
#nix-update --build --commit -u kbd
#nix-update --build --commit -u kitty
#nix-update --build --commit -u kmod
#nix-update --build --commit -u kmscon
#nix-update --build --commit -u lnav
#nix-update --build --commit -u man
#nix-update --build --commit -u matugen
#nix-update --build --commit -u meld
#nix-update --build --commit -u multios-usb
#nix-update --build --commit -u nginxModules.develkit
#nix-update --build --commit -u nginxModules.set-misc
#nix-update --build --commit -u nh
#nix-update --build --commit -u nil
#nix-update --build --commit -u nix-eval-jobs
#nix-update --build --commit -u nix-output-monitor
#nix-update --build --commit -u nixfmt
#nix-update --build --commit -u nogon
#nix-update --build --commit -u oh-my-posh
#nix-update --build --commit -u openconnect
nix-update --build --commit -u openrb-338
nix-update --build --commit -u oterm
#nix-update --build --commit -u pavucontrol
#nix-update --build --commit -u podman-tui
#nix-update --build --commit -u power-profiles-daemon
#nix-update --build --commit -u presenterm
#nix-update --build --commit -u rahasher
#nix-update --build --commit -u rea
nix-update --build --commit -u red-table
#nix-update --build --commit -u remmina
#nix-update --build --commit -u rmpc
#nix-update --build --commit -u speechd
#nix-update --build --commit -u sqlcmd
#nix-update --build --commit -u superfile
#nix-update --build --commit -u swagger-codegen3
#nix-update --build --commit -u syncthing
nix-update --build --commit -u tang
#nix-update --build --commit -u television
#nix-update --build --commit -u thunar-unwrapped
#nix-update --build --commit -u tumbler
#nix-update --build --commit -u unixodbc
#nix-update --build --commit -u whosthere
#nix-update --build --commit -u wireplumber
#nix-update --build --commit -u xfconf
#nix-update --build --commit -u xwayland-satellite

# Desktop applications, services, and larger toolchains
#nix-update --build --commit -u OVMF
nix-update --build --commit -u airsonic-refix
#nix-update --build --commit -u bitwarden-cli
#nix-update --build --commit -u coolreader
nix-update --build --commit -u crowdsec
#nix-update --build --commit -u dotnet-outdated
#nix-update --build --commit -u fontforge
#nix-update --build --commit -u freerdp
#nix-update --build --commit -u gitlab-runner
#nix-update --build --commit -u imagemagick
#nix-update --build --commit -u kdePackages.qt6ct
#nix-update --build --commit -u kdePackages.qtstyleplugin-kvantum
#nix-update --build --commit -u libsForQt5.qtstyleplugin-kvantum
#nix-update --build --commit -u libvirt
nix-update --build --commit -u llama-swap
#nix-update --build --commit -u loupe
#nix-update --build --commit -u --version-regex '^([0-9]+\.[0-9]+\.[0-9]+)$' modemmanager
#nix-update --build --commit -u networkmanager
#nix-update --build --commit -u niri
#nix-update --build --commit -u --version-regex 'upstream/(.*)\.bin' nuget
nix-update --build --commit -u ovumcy
#nix-update --build --commit -u pipewire
#nix-update --build --commit -u podman
#nix-update --build --commit -u searxng
#nix-update --build --commit -u tesseract
nix-update --build --commit -u twofauth
#nix-update --build --commit -u vault-bin
#nix-update --build --commit -u virt-manager
#nix-update --build --commit -u xdg-desktop-portal
#nix-update --build --commit -u xdg-desktop-portal-gnome
#nix-update --build --commit -u xdg-desktop-portal-gtk

# Slowest: browsers, Electron apps, office suites, emulators, ML, and databases
nix-update --build --commit -u brave
#nix-update --build --commit -u code
#nix-update --build --commit -u dbeaver-bin
#nix-update --build --commit -u devenv
#nix-update --build --commit -u google-chrome
#nix-update --build --commit -u grafana
#nix-update --build --commit -u grafana-loki
#nix-update --build --commit -u mixxx
#nix-update --build --commit -u nixd
#nix-update --build --commit -u ollama
#nix-update --build --commit -u playwright
#nix-update --build --commit -u powershell
#nix-update --build --commit -u protonmail-bridge
#nix-update --build --commit -u qemu
#nix-update --build --commit -u soranix
#nix-update --build --commit -u trezor-suite
#nix-update --build --commit -u trivy
#nix-update --build --commit -u vlc

# Not reliably updateable by nix-update (unsupported version source, no src URL, or misparsed tags)
# nix-update --build --commit -u age-plugin-tpm
# nix-update --build --commit -u base16-schemes
# nix-update --build --commit -u bc
# nix-update --build --commit -u bcache-tools
# nix-update --build --commit -u cifs-utils
# nix-update --build --commit -u cpio
# nix-update --build --commit -u cryptsetup
# nix-update --build --commit -u dejavu_fonts
# nix-update --build --commit -u dirdiff
# nix-update --build --commit -u dnstop
# nix-update --build --commit -u elasticsearch
# nix-update --build --commit -u fastfetch
# nix-update --build --commit -u figlet
# nix-update --build --commit -u firefox
# nix-update --build --commit -u gnomeExtensions.user-themes
# nix-update --build --commit -u gnupg
# nix-update --build --commit -u help2man
# nix-update --build --commit -u iftop
# nix-update --build --commit -u iperf
# nix-update --build --commit -u ipfetch
# nix-update --build --commit -u kdePackages.qtwebsockets
# nix-update --build --commit -u less
# nix-update --build --commit -u libgtkflow3
# nix-update --build --commit -u libosinfo
# nix-update --build --commit -u libreoffice
# nix-update --build --commit -u libsForQt5.qt5ct
# nix-update --build --commit -u lm_sensors
# nix-update --build --commit -u mediainfo
# nix-update --build --commit -u mesa-demos
# nix-update --build --commit -u moc
# nix-update --build --commit -u moon-buggy
# nix-update --build --commit -u neovim
# nix-update --build --commit -u net-tools
# nix-update --build --commit -u nginx
# nix-update --build --commit -u nix-diff
# nix-update --build --commit -u nix-prefetch-git
# nix-update --build --commit -u nix-script
# nix-update --build --commit -u nixos-icons
# nix-update --build --commit -u openssh
# nix-update --build --commit -u osinfo-db
# nix-update --build --commit -u osinfo-db-tools
# nix-update --build --commit -u pandoc
# nix-update --build --commit -u parted
# nix-update --build --commit -u pass
# nix-update --build --commit -u poppler-utils
# nix-update --build --commit -u pv
# nix-update --build --commit -u python3Packages.timestral-mcp
# nix-update --build --commit -u qmmp
# nix-update --build --commit -u rofi
# nix-update --build --commit -u rsync
# nix-update --build --commit -u samba
# nix-update --build --commit -u sound-theme-freedesktop
# nix-update --build --commit -u sshpass
# nix-update --build --commit -u time
# nix-update --build --commit -u unimatrix
# nix-update --build --commit -u usbutils
# nix-update --build --commit -u vanilla-dmz
# nix-update --build --commit -u wget
# nix-update --build --commit -u wirelesstools
# nix-update --build --commit -u wpa_supplicant
# nix-update --build --commit -u xdg-user-dirs
# nix-update --build --commit -u yazi
# nix-update --build --commit -u zathura
# nix-update --build --commit -u zellij
# nix-update --build --commit -u zsh

# Intentionally skipped / disabled packages
# nix-update --build --commit -u llama-cpp
# nix-update --build --commit -u whisper-cpp
# nix-update --build --commit -u opencode
# nix-update --build --commit -u ski
# nix-update --build --commit -u python3Packages.pydantic-ai-harness
# nix-update --build --commit -u libunibreak
