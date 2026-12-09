{
  lib,
  callPackage,
  buildGoModule,
  fetchFromGitHub,
  nixosTests,
  openssl,
  age,
  versionCheckHook,
}:

buildGoModule (finalAttrs: {
  pname = "age-plugin-tpm";
  version = "1.0.2-unstable-2026-12-05";

  src = fetchFromGitHub {
    owner = "leoncamel"; # "Foxboron";
    repo = "age-plugin-tpm";
    # tag = "v${finalAttrs.version}";
    rev = "feat/tagv2-mlkem768-pq";
    hash = "sha256-shkmRwrUp3qOn8y3utFg+plPzbaSePp5WLBH3WwDT04=";
  };

  proxyVendor = true;

  vendorHash = "sha256-3mowMNt8brgxyxagoDRZpO2CFlyG2FbyPhTXnWBbWmU=";

  nativeCheckInputs = [
    age
  ];
  nativeInstallCheckInputs = [ versionCheckHook ];
  doInstallCheck = true;

  buildInputs = [
    openssl
  ];

  ldflags = [
    "-s"
    "-w"
    "-X main.version=${finalAttrs.version}"
  ];

  passthru.tests = {
    encrypt = callPackage ./tests/encrypt.nix { };
    decrypt = nixosTests.age-plugin-tpm-decrypt;
  };

  meta = {
    description = "TPM 2.0 plugin for age (This software is experimental, use it at your own risk)";
    mainProgram = "age-plugin-tpm";
    homepage = "https://github.com/Foxboron/age-plugin-tpm";
    changelog = "https://github.com/Foxboron/age-plugin-tpm/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    platforms = lib.platforms.all;
    maintainers = with lib.maintainers; [
      sgo
    ];
  };
})
