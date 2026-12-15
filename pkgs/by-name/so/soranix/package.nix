{
  lib,
  stdenv,
  fetchFromGitHub,
  callPackage,
  makeShellWrapper,
  copyDesktopItems,
  makeDesktopItem,
  wrapGAppsHook3,
  glib,
  gtk3,
  gtk4,
  at-spi2-atk,
  libdrm,
  libgbm,
  libxkbcommon,
  libxshmfence,
  libGL,
  vulkan-loader,
  alsa-lib,
  cairo,
  cups,
  dbus,
  expat,
  gdk-pixbuf,
  nss,
  nspr,
  libx11,
  libxcb,
  libxcomposite,
  libxdamage,
  libxext,
  libxfixes,
  libxrandr,
  libxkbfile,
  pango,
  systemdLibs,
  pciutils,
  libnotify,
  pipewire,
  libsecret,
  libpulseaudio,
  speechd-minimal,
  pulseaudio,
  xdg-utils,
  nix-update-script,

  castlabs-electron ? callPackage ./electron.nix { },
}:

let
  electronLibPath = lib.makeLibraryPath [
    alsa-lib
    at-spi2-atk
    cairo
    cups
    dbus
    expat
    gdk-pixbuf
    glib
    gtk3
    gtk4
    nss
    nspr
    libx11
    libxcb
    libxcomposite
    libxdamage
    libxext
    libxfixes
    libxrandr
    libxkbfile
    pango
    pciutils
    stdenv.cc.cc
    systemdLibs
    libnotify
    pipewire
    libsecret
    libpulseaudio
    speechd-minimal
    libdrm
    libgbm
    libxkbcommon
    libxshmfence
    libGL
    vulkan-loader
  ];
in
stdenv.mkDerivation (finalAttrs: {
  pname = "soranix";
  version = "1.0.348";

  src = fetchFromGitHub {
    owner = "mixooo";
    repo = "Soranix";
    tag = "v${finalAttrs.version}";
    hash = "sha256-NYg6IBlnk4UoA8zF5ca/c3lbuLu6a83LqEcuc7W6TxE=";
  };

  nativeBuildInputs = [
    makeShellWrapper
    wrapGAppsHook3
    copyDesktopItems
  ];

  desktopItems = [
    (makeDesktopItem {
      name = finalAttrs.pname;
      desktopName = "Soranix";
      genericName = "Music Player";
      comment = finalAttrs.meta.description;
      icon = finalAttrs.pname;
      exec = "${finalAttrs.meta.mainProgram} %U";
      terminal = false;
      mimeTypes = [ "x-scheme-handler/spotify" ];
      categories = [
        "Audio"
        "Music"
        "Player"
        "Network"
        "AudioVideo"
      ];
      startupNotify = true;
      startupWMClass = "soranix";
      actions = {
        PlayPause = {
          name = "Play / Pause";
          exec = "${finalAttrs.meta.mainProgram} --cmd=toggle";
        };
        Next = {
          name = "Next";
          exec = "${finalAttrs.meta.mainProgram} --cmd=next";
        };
        Previous = {
          name = "Previous";
          exec = "${finalAttrs.meta.mainProgram} --cmd=prev";
        };
      };
    })
  ];

  dontWrapGApps = true;

  installPhase = ''
    runHook preInstall

    mkdir -p "$out/share/soranix"
    cp -r "${castlabs-electron.dist}/." "$out/share/soranix/"
    chmod -R u+w "$out/share/soranix"
    rm -f "$out/share/soranix/resources/default_app.asar"
    mv "$out/share/soranix/electron" "$out/share/soranix/soranix"

    appDir="$out/share/soranix/resources/app"
    mkdir -p "$appDir/icons"
    for f in *.js; do
      [ "$f" = build.js ] && continue
      install -Dm644 "$f" "$appDir/$f"
    done
    install -Dm644 index.html style.css manifest.json package.json "$appDir/"
    cp -r locales vendor skins "$appDir/"
    for f in icons/*.png; do
      install -Dm644 "$f" "$appDir/$f"
    done

    for size in 32 64 192 512; do
      install -Dm644 "icons/icon-$size.png" "$out/share/icons/hicolor/''${size}x''${size}/apps/soranix.png"
    done

    runHook postInstall
  '';

  # see: pkgs/development/tools/electron/binary/generic.nix
  postFixup = ''
    patchelf \
      --set-interpreter "$(cat $NIX_CC/nix-support/dynamic-linker)" \
      --set-rpath "${electronLibPath}:$out/share/soranix" \
      $out/share/soranix/soranix \
      $out/share/soranix/chrome_crashpad_handler

    # patch libANGLE, if present (arm64 doesn't have it)
    for lib in "$out"/share/soranix/lib*GL*; do
      [ -e "$lib" ] || continue
      patchelf \
        --set-rpath "${
          lib.makeLibraryPath [
            libGL
            pciutils
            vulkan-loader
          ]
        }" \
        "$lib"
    done

    # replace bundled vulkan-loader
    ln -sf -t "$out/share/soranix" "${lib.getLib vulkan-loader}/lib/libvulkan.so.1"

    makeShellWrapper "$out/share/soranix/soranix" "$out/bin/soranix" \
      --add-flags "--ozone-platform=x11" \
      --prefix PATH : "${
        lib.makeBinPath [
          pulseaudio
          xdg-utils
        ]
      }" \
      "''${gappsWrapperArgs[@]}"
  '';

  passthru = {
    inherit castlabs-electron;
    updateScript = nix-update-script { };
  };

  meta = {
    changelog = "https://github.com/mixooo/Soranix/releases/tag/v${finalAttrs.version}";
    description = "Classic-style desktop player for your Spotify account";
    homepage = "https://github.com/mixooo/Soranix";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ gaelj ];
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
    mainProgram = "soranix";
  };
})
