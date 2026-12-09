{
  lib,
  buildPythonPackage,
  fetchPypi,

  # build-system
  hatchling,
  uv-dynamic-versioning,

  # dependencies
  cyclopts,
  pydantic,
  rich,
}:

buildPythonPackage (finalAttrs: {
  pname = "prefab-ui";
  version = "0.21.1";
  pyproject = true;

  src = fetchPypi {
    pname = "prefab_ui";
    inherit (finalAttrs) version;
    hash = "sha256-JuhOC6GVhF7dHzb/iKLvPXbp15BEUY+mY2pYYuChusU=";
  };

  build-system = [
    hatchling
    uv-dynamic-versioning
  ];

  dependencies = [
    cyclopts
    pydantic
    rich
  ];

  pythonImportsCheck = [ "prefab_ui" ];

  # The test suite needs the dev-only dependency set (fastapi, uvicorn,
  # jsonschema, pandas, polars, ...).
  doCheck = false;

  meta = {
    description = "Generative UI framework for building agent-driven interfaces";
    homepage = "https://github.com/PrefectHQ/prefab";
    changelog = "https://github.com/PrefectHQ/prefab/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.asl20;
    maintainers = [ lib.maintainers.gaelj ];
  };
})
