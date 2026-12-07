{
  lib,
  stdenvNoCC,
  fetchurl,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "libtokenizers";
  version = "1.27.0";

  # Hugging Face tokenizers as a C ABI static library, as consumed by
  # github.com/daulet/tokenizers (used by guard-spec's ONNX detectors).
  # Upstream does not attach the library to the Rust crate's release, only
  # these per-architecture tarballs, so it is repackaged as-is.
  src = fetchurl {
    url = "https://github.com/daulet/tokenizers/releases/download/v${finalAttrs.version}/libtokenizers.linux-${
      if stdenvNoCC.hostPlatform.isAarch64 then "arm64" else "amd64"
    }.tar.gz";
    hash =
      if stdenvNoCC.hostPlatform.isAarch64 then
        "sha256-6WVFrQWTDCb1H2PZMu5tO70yu+0UnhAsUpDVh6IpMGc="
      else
        "sha256-clVs3KeY3U6nzaujCOXw1oqMuTtnyW7fSFt6Dt17B/Q=";
  };

  dontBuild = true;
  dontConfigure = true;
  # The tarball holds a single file at its root, so the generic unpacker bails
  # out with "unpacker appears to have produced no directories".
  dontUnpack = true;

  installPhase = ''
    runHook preInstall
    tar -xzf ${finalAttrs.src} -C .
    install -Dm644 libtokenizers.a $out/lib/libtokenizers.a
    runHook postInstall
  '';

  meta = {
    description = "Hugging Face tokenizers as a C ABI static library";
    homepage = "https://github.com/daulet/tokenizers";
    license = lib.licenses.asl20;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    maintainers = [ lib.maintainers.gaelj ];
    platforms = lib.platforms.linux;
  };
})
