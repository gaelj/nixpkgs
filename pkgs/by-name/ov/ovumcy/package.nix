{
  lib,
  buildGoModule,
  buildNpmPackage,
  fetchFromGitHub,
  fetchNpmDeps,
  nodejs,
}:

buildGoModule (finalAttrs: {
  pname = "ovumcy";
  version = "3.0.0";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "ovumcy";
    repo = "ovumcy-web";
    tag = "v${finalAttrs.version}";
    hash = "sha256-pTy+vdsFjh//z2lMwav6skyBV4iiaQK51o6zfpZ43kw=";
  };

  # Kept at the top level because nix-update only refreshes `pkg.npmDeps`; it
  # never looks at hashes nested inside sub-derivations such as `frontend`.
  npmDeps = fetchNpmDeps {
    name = "ovumcy-frontend-${finalAttrs.version}-npm-deps";
    inherit (finalAttrs) src;
    hash = "sha256-m1Calbb5NIioiEvt85UojmRlL0oR1WLd2l65q8fF1Oo=";
  };

  frontend = buildNpmPackage {
    pname = "ovumcy-frontend";
    inherit (finalAttrs) version src npmDeps;
    inherit nodejs;

    installPhase = ''
      runHook preInstall
      cp -r web/static $out
      runHook postInstall
    '';
  };

  # go.mod requires go 1.27.5, but nixpkgs only has go 1.27.4. The patch release
  # adds no language or standard library features, so trim it.
  postPatch = ''
    substituteInPlace go.mod --replace-fail 'go 1.27.5' 'go 1.27.4'
  '';

  vendorHash = "sha256-8ze+wrthSgn9SsdTXxeriq7s4PqxyRLsk4kdOM1UFUs=";

  subPackages = [ "cmd/ovumcy" ];

  preBuild = ''
    cp -r ${finalAttrs.frontend}/. web/static/
  '';

  postInstall = ''
    share=$out/share/ovumcy

    # Locale JSON files
    mkdir -p $share/internal/i18n
    cp -r internal/i18n/locales $share/internal/i18n/locales

    # HTML templates
    mkdir -p $share/internal/templates
    cp -r internal/templates/. $share/internal/templates/

    # Compiled static assets (css / js output from npm build)
    mkdir -p $share/web
    cp -r web/static $share/web/static
  '';

  meta = with lib; {
    description = "Privacy-first, self-hosted menstrual cycle tracker";
    homepage = "https://github.com/ovumcy/ovumcy-web";
    license = licenses.agpl3Only;
    maintainers = with lib.maintainers; [ gaelj ];
    mainProgram = "ovumcy";
    platforms = platforms.linux ++ platforms.darwin;
  };
})
