{
  lib,
  stdenvNoCC,
  fetchurl,
}:
# The detector models guard-spec's `models init` would otherwise pull at boot.
# Pre-fetching them keeps the gateway offline-friendly and the versions pinned:
# the layout below is exactly what `models pull` produces under MODEL_DIR
# (`cache/<name>/<version>/`), so pointing MODEL_DIR at $out is all it takes.
let
  classifierBase = "https://github.com/guard-spec/guard-spec/releases/download/model-guardspec-classifier-v8g";
  e5Revision = "614241f622f53c4eeff9890bdc4f31cfecc418b3";
  e5Base = "https://huggingface.co/intfloat/multilingual-e5-small/resolve/${e5Revision}/onnx";

  classifier = {
    "model_int8.onnx" = fetchurl {
      url = "${classifierBase}/model_int8.onnx";
      hash = "sha256-toz76ODIj5xIRmtapX93mGeJKodlGwyeZrcF04LJFTg=";
    };
    "tokenizer.json" = fetchurl {
      url = "${classifierBase}/tokenizer.json";
      hash = "sha256-aHnTZI0DKciUscuwyJCWQw4k08fPXTWdTMyHzlhcSuQ=";
    };
    "config.json" = fetchurl {
      url = "${classifierBase}/config.json";
      hash = "sha256-p0kD49Xw8heZIo1SCwsIqioqycd5uv14wtgA+eiinXo=";
    };
    "thresholds.json" = fetchurl {
      url = "${classifierBase}/thresholds.json";
      hash = "sha256-p7kMy+wfl3k8aRXpq5Vzh9Dy7HoA217zcRfx54w5cyU=";
    };
    "calibration.json" = fetchurl {
      url = "${classifierBase}/calibration.json";
      hash = "sha256-OuHFX6y6Fcl4vYUrDj6lhsmTHTxT58WWEXGq1MxKlwo=";
    };
  };

  e5 = {
    # The quantised ONNX export is published alongside the model files; the
    # manifest stores it as `model.onnx`.
    "model.onnx" = fetchurl {
      url = "${e5Base}/model_qint8_avx512_vnni.onnx";
      hash = "sha256-3Udt0MJRTpub6DrrOFP6wHY+C99KcWRUB1h9d8SKLYg=";
    };
    "tokenizer.json" = fetchurl {
      url = "${e5Base}/tokenizer.json";
      hash = "sha256-C0Sp17UcPGJiZkDNoOLC9w/azcJbu9aAODadFOvfTDk=";
    };
    "config.json" = fetchurl {
      url = "${e5Base}/config.json";
      hash = "sha256-u7fBMz/Es+J/vJzV0gcKq8wdTfuZkXw2M+dy+XVFprY=";
    };
  };
in
stdenvNoCC.mkDerivation {
  pname = "guard-spec-models";
  version = "v8g";

  dontUnpack = true;
  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/cache/guardspec-classifier/v8g $out/cache/multilingual-e5-small/614241f
    cp ${classifier."model_int8.onnx"} $out/cache/guardspec-classifier/v8g/model_int8.onnx
    cp ${classifier."tokenizer.json"} $out/cache/guardspec-classifier/v8g/tokenizer.json
    cp ${classifier."config.json"} $out/cache/guardspec-classifier/v8g/config.json
    cp ${classifier."thresholds.json"} $out/cache/guardspec-classifier/v8g/thresholds.json
    cp ${classifier."calibration.json"} $out/cache/guardspec-classifier/v8g/calibration.json
    cp ${e5."model.onnx"} $out/cache/multilingual-e5-small/614241f/model.onnx
    cp ${e5."tokenizer.json"} $out/cache/multilingual-e5-small/614241f/tokenizer.json
    cp ${e5."config.json"} $out/cache/multilingual-e5-small/614241f/config.json
    runHook postInstall
  '';

  meta = {
    description = "Detector models (L2 classifier + L3 embeddings) for guard-spec";
    homepage = "https://github.com/guard-spec/guard-spec";
    license = lib.licenses.asl20;
    sourceProvenance = [ lib.sourceTypes.binaryBytecode ];
    maintainers = [ lib.maintainers.gaelj ];
    platforms = lib.platforms.linux;
  };
}
