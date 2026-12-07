{
  lib,
  stdenvNoCC,
  fetchurl,
  patchelf,
  stdenv,
  unzip,
}:
# ONNX Runtime as a prebuilt CPU library.
#
# guard-spec's Go binding (github.com/yalue/onnxruntime_go v1.38.0) compiles in
# ONNX Runtime's C API version 31, and OrtApiBase::GetApi() returns NULL when it
# asks for a newer API than the loaded library provides (nixpkgs' source build
# is 1.27.1, i.e. API 27). Upstream ships exactly this wheel in
# build/onnx-deps.sh, so pin the same file instead of bumping the source build.
# Revisit once pkgs.onnxruntime >= 1.31.1 and the API versions line up.
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "onnxruntime-cpu-bin";
  version = "1.31.1";

  src = fetchurl {
    url = "https://files.pythonhosted.org/packages/eb/27/c6a823bac55b2977bea2027c3ec9393a2c1002cb9a09eb40354563e02730/onnxruntime-${finalAttrs.version}-cp312-cp312-manylinux_2_28_x86_64.whl";
    hash = "sha256-Hz3qR/Lw5RF8JATOp9If0lOueDajvxZ6UBzfuyYA1TY=";
  };

  nativeBuildInputs = [
    unzip
    patchelf
  ];

  dontConfigure = true;
  dontBuild = true;
  # A .whl is a zip, but stdenv's generic unpacker does not know the suffix.
  dontUnpack = true;

  installPhase = ''
    runHook preInstall
    unzip -q ${finalAttrs.src} 'onnxruntime/capi/libonnxruntime.so*' -d .
    mkdir -p $out/lib
    cp onnxruntime/capi/libonnxruntime.so.${finalAttrs.version} $out/lib/
    ln -s libonnxruntime.so.${finalAttrs.version} $out/lib/libonnxruntime.so
    patchelf --set-rpath ${lib.makeLibraryPath [ stdenv.cc.cc.lib ]} \
      $out/lib/libonnxruntime.so.${finalAttrs.version}
    runHook postInstall
  '';

  meta = {
    description = "ONNX Runtime CPU inference library (prebuilt wheel payload)";
    homepage = "https://onnxruntime.ai/";
    license = lib.licenses.mit;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    maintainers = [ lib.maintainers.gaelj ];
    platforms = [ "x86_64-linux" ];
  };
})
