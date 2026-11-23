{
  asciidoc,
  fetchFromGitHub,
  gitUpdater,
  jansson,
  jose,
  lib,
  llhttp,
  makeWrapper,
  meson,
  ninja,
  nixosTests,
  pkg-config,
  stdenv,
  systemdLibs,
  tang,
  testers,
  versionCheckHook,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "tang";
  version = "17";

  src = fetchFromGitHub {
    owner = "latchset";
    repo = "tang";
    tag = "v${finalAttrs.version}";
    hash = "sha256-vOJHylxTvl+qAsyQn2x3ZuNBZCg6/t+qC755JxAnPhM=";
  };

  patches = [ ./meson-no-dirs-on-native.patch ];

  # tang 17's `pqc` option defaults to `auto`, and nixpkgs forces
  # `auto_features=enabled`; nixpkgs' jose 14 lacks the ML-KEM API that tang
  # probes for, so opt out explicitly instead of failing configure.
  mesonFlags = [
    "-Dpqc=disabled"
    # tang 17's test-keys triggers a GCC 16 -Wformat-truncation warning
    "-Dwerror=false"
  ];

  nativeBuildInputs = [
    asciidoc
    makeWrapper
    meson
    ninja
    pkg-config
  ];

  buildInputs = [
    jansson
    jose
    llhttp
    systemdLibs
  ];

  outputs = [
    "out"
    "man"
  ];

  postFixup = ''
    wrapProgram $out/bin/tang-show-keys --prefix PATH ":" ${lib.makeBinPath [ jose ]}
    wrapProgram $out/libexec/tangd-keygen --prefix PATH ":" ${lib.makeBinPath [ jose ]}
    wrapProgram $out/libexec/tangd-rotate-keys --prefix PATH ":" ${lib.makeBinPath [ jose ]}
  '';

  versionCheckProgram = "${placeholder "out"}/libexec/tangd";
  nativeInstallCheckInputs = [ versionCheckHook ];
  doInstallCheck = true;

  passthru = {
    tests = {
      inherit (nixosTests) tang;
      version = testers.testVersion {
        package = tang;
        command = "${tang}/libexec/tangd --version";
        version = "tangd ${finalAttrs.version}";
      };
    };
    updateScript = gitUpdater { rev-prefix = "v"; };
  };

  meta = {
    description = "Server for binding data to network presence";
    homepage = "https://github.com/latchset/tang";
    changelog = "https://github.com/latchset/tang/releases/tag/${finalAttrs.src.tag}";
    maintainers = with lib.maintainers; [ fpletz ];
    license = lib.licenses.gpl3Plus;
    mainProgram = "tangd";
    platforms = lib.platforms.linux;
  };
})
