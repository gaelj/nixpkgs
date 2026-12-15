{
  stdenv,
  fetchzip,
  lib,
}:
let
  /*
    see:
    https://github.com/mixooo/Soranix/blob/main/package.json
    for the expected version (devDependencies.electron)
  */
  version = "45.2.1+wvcus";

  sources = {
    x86_64-linux = fetchzip {
      url = "https://github.com/castlabs/electron-releases/releases/download/v${version}/electron-v${version}-linux-x64.zip";
      hash = "sha256-aExF9klOGaIXzKZXVLWdpaIkd2Gcrv5twor+cEK6fQ4=";
      stripRoot = false;
    };
    aarch64-linux = fetchzip {
      url = "https://github.com/castlabs/electron-releases/releases/download/v${version}/electron-v${version}-linux-arm64.zip";
      hash = "sha256-I8nTmAWxqOcIXsMr9qA2Rq3/Ap1A+YnArUCnLCjV9/o=";
      stripRoot = false;
    };
  };

  src =
    sources.${stdenv.hostPlatform.system}
      or (throw "Unsupported system: ${stdenv.hostPlatform.system}");
in
src.overrideAttrs (
  final: _: {
    name = "castlabs-electron-${version}";
    inherit version;
    pname = "castlabs-electron";
    passthru = {
      inherit sources;
      dist = final.finalPackage.outPath;
      src = final.finalPackage;
    };

    meta = {
      license = lib.licenses.unfreeRedistributable;
      platforms = builtins.attrNames sources;
      sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    };
  }
)
