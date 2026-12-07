{
  lib,
  buildGoModule,
  buildNpmPackage,
  fetchFromGitHub,
  fetchNpmDeps,
  fetchurl,
  libtokenizers,
  nix-update-script,
  nodejs,
  patchelf,
  stdenv,
  stdenvNoCC,
  unzip,
  # The released binaries are L1-only (no cgo). `onnx` builds the L2/L3
  # detector support instead, which is what `detectorLayers = "l1,l2,l3"`
  # needs at runtime.
  # Named withOnnx because `onnx` is already a package in the set, and
  # callPackage would auto-fill a formal of that name with it.
  withOnnx ? false,
}:

buildGoModule (finalAttrs: {
  pname = "guard-spec";
  version = "0.11.0";

  # ONNX Runtime is not linked: the gateway dlopen()s it from ONNXRUNTIME_LIB
  # (internal/onnx), and only the tokenizers C ABI is linked through cgo. See
  # passthru.onnxRuntimeLib.
  onnxRuntime = import ./onnxruntime-bin.nix {
    inherit
      lib
      stdenv
      stdenvNoCC
      fetchurl
      patchelf
      unzip
      ;
  };

  src = fetchFromGitHub {
    owner = "guard-spec";
    repo = "guard-spec";
    tag = "v${finalAttrs.version}";
    hash = "sha256-cS0S/DcTcgZ73K4EsiSbcpY81BEL67oD5lY0TPB8ZGM=";
  };

  # Kept at the top level because nix-update only refreshes `pkg.npmDeps`; it
  # never looks at hashes nested inside sub-derivations such as `ui`.
  npmDeps = fetchNpmDeps {
    name = "guard-spec-${finalAttrs.version}-npm-deps";
    inherit (finalAttrs) src;
    sourceRoot = "${finalAttrs.src.name}/web";
    hash = "sha256-KPOqNVT4bOFr81ozZqpuCF5cz9LVEpt2f75JHFUqulk=";
  };

  # The admin UI embedded by control-plane via go:embed (web/embed.go). The
  # repository ships only a placeholder web/dist, so build the real SPA first.
  ui = buildNpmPackage {
    pname = "guard-spec-ui";
    inherit (finalAttrs)
      version
      src
      npmDeps
      ;
    inherit nodejs;
    sourceRoot = "${finalAttrs.src.name}/web";

    # Default buildPhase runs `npm run build` (npmBuildHook), which runs the
    # vite build; only the install of the produced dist/ needs describing.
    installPhase = ''
      runHook preInstall
      cp -r dist $out
      runHook postInstall
    '';
  };

  vendorHash = "sha256-YEHoUjYMkWbQ1vJcV7w8mZ8Ltn0Fkk1AjXR5rQJ42E8=";

  subPackages = [
    "cmd/control-plane"
    "cmd/doctor"
    "cmd/gateway"
    "cmd/models"
  ];

  ldflags = [
    "-s"
    "-w"
    "-X"
    "github.com/guard-spec/guard-spec/internal/version.Version=${finalAttrs.version}"
  ];

  tags = lib.optionals withOnnx [ "onnx" ];

  # cgo must be on for the tag; buildGoModule reads it from `env` (passing it as
  # a derivation argument as well is rejected as an overlap).
  env = lib.optionalAttrs withOnnx {
    CGO_ENABLED = "1";
  };

  buildInputs = lib.optionals withOnnx [
    # Static library providing the Hugging Face tokenizers C ABI
    # (-ltokenizers); ONNX Runtime itself is loaded at runtime.
    libtokenizers
    stdenv.cc.cc.lib
  ];

  preBuild = ''
    rm -rf web/dist
    cp -r ${finalAttrs.ui} web/dist
  '';

  postInstall = ''
    share=$out/share/guard-spec
    mkdir -p $share
    # doctor and control-plane take -migrations <dir>; the official images ship
    # the same files at /app/migrations.
    cp -r migrations $share/migrations
    # models pull verifies against this manifest.
    install -Dm644 models/manifest.yaml $share/models/manifest.yaml
  '';

  passthru = {
    updateScript = nix-update-script { };
  }
  // lib.optionalAttrs withOnnx {
    # The gateway dlopen()s this path from ONNXRUNTIME_LIB; the NixOS module
    # feeds it off `config.package.passthru`.
    onnxRuntimeLib = "${finalAttrs.onnxRuntime}/lib/libonnxruntime.so";
  };

  meta = {
    description = "Self-hosted AI-gateway guardrails: prompt sanitizer, output guard and CEL policy engine";
    homepage = "https://github.com/guard-spec/guard-spec";
    changelog = "https://github.com/guard-spec/guard-spec/blob/v${finalAttrs.version}/CHANGELOG.md";
    license = lib.licenses.asl20;
    maintainers = with lib.maintainers; [ gaelj ];
    mainProgram = "gateway";
    # The web UI and the go:embed step assume a POSIX shell; the Go code itself
    # is portable.
    platforms = lib.platforms.linux;
  };
})
