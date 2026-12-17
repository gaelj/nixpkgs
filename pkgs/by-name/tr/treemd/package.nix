{
  lib,
  rustPlatform,
  fetchFromGitHub,
  pkg-config,
  aws-lc,
  oniguruma,
  stdenv,
  versionCheckHook,
  nix-update-script,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "treemd";
  version = "0.13.0";

  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "Epistates";
    repo = "treemd";
    tag = "v${finalAttrs.version}";
    hash = "sha256-Bc2iVy961/2J0mQAwAeknDmTsgYR5S96P0a+bESi0OE=";
  };

  cargoHash = "sha256-39tIVhbQXciZPMpJ9R5HQwAiAU7tjDc7Wrddm+5QlYs=";

  nativeBuildInputs = [ pkg-config ];

  buildInputs = [
    aws-lc
    oniguruma
  ];

  checkFlags = lib.optionals stdenv.hostPlatform.isDarwin [
    # FSEvents cannot start a stream inside the Darwin build sandbox
    "--skip=tui::watcher::tests::only_events_for_the_watched_file_count"
  ];

  doInstallCheck = true;
  nativeInstallCheckInputs = [ versionCheckHook ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "TUI/CLI markdown navigator with tree-based structural navigation";
    homepage = "https://github.com/Epistates/treemd";
    changelog = "https://github.com/Epistates/treemd/blob/${finalAttrs.src.tag}/CHANGELOG.md";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ yiyu ];
    mainProgram = "treemd";
  };
})
