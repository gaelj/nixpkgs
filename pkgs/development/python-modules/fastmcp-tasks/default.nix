{
  lib,
  buildPythonPackage,
  pythonAtLeast,
  fastmcp,

  # build-system
  hatchling,
  uv-dynamic-versioning,

  # dependencies
  cryptography,
  fastmcp-slim,
  pydocket,
  redis,
}:

buildPythonPackage (finalAttrs: {
  pname = "fastmcp-tasks";
  inherit (fastmcp) version src;
  sourceRoot = "${finalAttrs.src.name}/fastmcp_tasks";
  pyproject = true;

  build-system = [
    hatchling
    uv-dynamic-versioning
  ];

  dependencies = [
    cryptography
  ]
  ++ fastmcp-slim.optional-dependencies.server
  ++ [
    fastmcp-slim
    pydocket
    redis
  ];

  pythonImportsCheck = [ "fastmcp_tasks" ];

  # Upstream excludes redis 8.1.0 (a connection-reuse bug affects long-running
  # workers only); nixpkgs packages 8.1.0 and redis is optional at runtime for
  # the pydocket worker, so relax the pin instead of downgrading/upgrading.
  pythonRelaxDeps = [ "redis" ];

  # upstream tests are done in the fastmcp package
  doCheck = pythonAtLeast "3.14";

  meta = {
    description = "Background task execution for FastMCP servers";
    homepage = "https://github.com/PrefectHQ/fastmcp/tree/main/fastmcp_tasks";
    changelog = "https://github.com/PrefectHQ/fastmcp/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.asl20;
    maintainers = [ lib.maintainers.gaelj ];
  };
})
