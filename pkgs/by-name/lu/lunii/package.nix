{
  lib,
  stdenv,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  makeWrapper,
  wrapGAppsHook3,
  udevCheckHook,
  alsa-lib,
  atk,
  cairo,
  fontconfig,
  freetype,
  ffmpeg_4,
  gdk-pixbuf,
  glib,
  gtk3,
  libGL,
  libx11,
  libxext,
  libxi,
  libxrender,
  libxtst,
  libxxf86vm,
  pango,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "lunii";
  version = "4.1.312";

  __structuredAttrs = true;
  strictDeps = true;

  # Upstream serves the installer from a versionless URL; the version above is
  # the one advertised in the bundled Lunii.cfg (and the .deb control file).
  src = fetchurl {
    name = "lunii-${finalAttrs.version}.deb";
    url = "https://downloads.lunii.com/v1/luniistore-installers/ln-ins-default-linux-64-deb";
    hash = "sha256-JWE76pfX4nF11DdXSNVMhTh22GvDFWsbPpjRustRsjg=";
  };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    makeWrapper
    wrapGAppsHook3
    udevCheckHook
  ];

  doInstallCheck = true;

  buildInputs = [
    (lib.getLib stdenv.cc.cc)
    alsa-lib
    atk
    cairo
    fontconfig
    freetype
    ffmpeg_4.lib
    gdk-pixbuf
    glib
    gtk3
    libGL
    libx11
    libxext
    libxi
    libxrender
    libxtst
    libxxf86vm
    pango
  ];

  # The bundled JavaFX media plugins link against distro FFmpeg sonames for
  # older majors (libavcodec/libavformat 54, 56 and 57) that are not available in
  # nixpkgs. The FFmpeg 4 plugin (sonames 58) is satisfied by ffmpeg_4 above.
  # libglassgtk2 is the legacy GTK 2 fallback (GTK 2 is broken and scheduled
  # for removal); modern systems use libglassgtk3.
  autoPatchelfIgnoreMissingDeps = [
    "libavcodec-ffmpeg.so.56"
    "libavcodec.so.54"
    "libavcodec.so.56"
    "libavcodec.so.57"
    "libavformat-ffmpeg.so.56"
    "libavformat.so.54"
    "libavformat.so.56"
    "libavformat.so.57"
    "libgdk-x11-2.0.so.0"
    "libgtk-x11-2.0.so.0"
  ];

  dontBuild = true;
  dontConfigure = true;
  dontWrapGApps = true;

  installPhase = ''
    runHook preInstall

    mkdir -p "$out/lib"
    cp -r opt/Lunii "$out/lib/lunii"
    chmod -R u+w "$out/lib/lunii"

    install -Dm644 opt/Lunii/Lunii.desktop "$out/share/applications/lunii.desktop"
    install -Dm644 opt/Lunii/Lunii.png "$out/share/icons/hicolor/128x128/apps/lunii.png"
    install -Dm644 ${./60-lunii.rules} "$out/lib/udev/rules.d/60-lunii.rules"

    substituteInPlace "$out/share/applications/lunii.desktop" \
      --replace-fail "Exec=/opt/Lunii/Lunii" "Exec=lunii" \
      --replace-fail "Icon=/opt/Lunii/Lunii.png" "Icon=lunii"

    runHook postInstall
  '';

  # The launcher locates libpackager.so and its bundled runtime relative to
  # /proc/self/exe, so run the real binary under $out/lib/lunii. It also
  # dlopen()s libgtk-3.so.0 to select the GTK backend, so LD_LIBRARY_PATH must
  # contain our GTK closure; JavaFX 8's X11 glass backend requires GTK's X11
  # backend even when the session is Wayland.
  preFixup = ''
    makeWrapper "$out/lib/lunii/Lunii" "$out/bin/lunii" \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath finalAttrs.buildInputs} \
      --set GDK_BACKEND x11 \
      "''${gappsWrapperArgs[@]}"
  '';

  meta = {
    description = "Manage audio books and transfer them to Lunii story boxes";
    homepage = "https://lunii.com/fr-fr/application-lunii";
    downloadPage = "https://lunii.com/fr-fr/application-lunii";
    license = lib.licenses.unfree;
    maintainers = [ ];
    sourceProvenance = with lib.sourceTypes; [
      binaryBytecode
      binaryNativeCode
    ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "lunii";
  };
})
