#!/usr/bin/env bash

# When a package is already at its newest version but still has uncommitted
# changes (e.g. left over from an interrupted run), nix-update commits with
# `git commit --template`, which opens $EDITOR. Keep the script non-interactive
# so a rerun can finish committing those updates instead of hanging/failing.
export GIT_EDITOR=true

nix-update --build --commit -u red-table
nix-update --build --commit -u open-terminal
nix-update --build --commit -u brave
nix-update --build --commit -u multios-usb
nix-update --build --commit -u llama-swap
# nix-update --build --commit -u llama-cpp
# nix-update --build --commit -u whisper-cpp
#nix-update --build --commit -u opencode
nix-update --build --commit -u audio-cpp
nix-update --build --commit -u oikb
nix-update --build --commit -u ffmpegthumbnailer
#nix-update --build --commit -u ski
nix-update --build --commit -u tang
nix-update --build --commit -u clevis
nix-update --build --commit -u python3Packages.sqlacodegen
nix-update --build --commit -u ovumcy
nix-update --build --commit -u crowdsec
nix-update --build --commit -u presenterm
nix-update --build --commit -u twofauth
nix-update --build --commit -u airsonic-refix
nix-update --build --commit -u coolreader
nix-update --build --commit -u dtui
nix-update --build --commit -u openrb-338
nix-update --build --commit -u rahasher
nix-update --build --commit -u sqlit-tui
nix-update --build --commit -u python3Packages.textualeffects
nix-update --build --commit -u python3Packages.textual-image
# nix-update --build --commit -u python3Packages.pydantic-ai-harness
nix-update --build --commit -u oterm
# nix-update --build --commit -u libunibreak

nix-update --build --commit -u python3Packages.timestral
nix-update --build --commit -u python3Packages.timestral-mcp
nix-update --build --commit -u python3Packages.fastmcp-tasks
nix-update --build --commit -u python3Packages.prefab-ui
