{
  lib,
  buildPythonPackage,
  fetchFromGitHub,
  uv-build,

  # dependencies
  fastmcp,
  holidays,
  matplotlib,
  numpy,
  openpyxl,
  pandas,
  timestral,
}:

buildPythonPackage (finalAttrs: {
  pname = "timestral-mcp";
  version = "0.1.0";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "CalettiGabriele";
    repo = "Timestral-MCP";
    rev = "123a969a4f16c83651590f6959a0e3634c0bbab0";
    hash = "sha256-DgR+ViXbaa/4+QhHhjPwTwBdfoHoXum2o9rM+8iSfL4=";
  };

  build-system = [ uv-build ];

  # upstream pins uv_build<0.11, nixpkgs ships a newer one
  postPatch = ''
    substituteInPlace pyproject.toml \
      --replace-fail '"uv_build>=0.10.11,<0.11.0"' '"uv_build>=0.10.11"'

    # pandas 3.0.4 predates the future.infer_freq_returns_offset option that
    # upstream relies on (needed only from pandas >= 3.1), so every
    # load_dataset fails with "No such keys(s)" from pd.option_context.
    # Fall back to the plain call when the option is unknown; infer_frequency
    # already copes with both str and BaseOffset results.
    python - <<'PY'
    import pathlib

    path = pathlib.Path("src/timestral_mcp/data/frequency.py")
    text = path.read_text()
    old = (
        '    with pd.option_context("future.infer_freq_returns_offset", True):\n'
        '        inferred = pd.infer_freq(idx)\n'
    )
    new = (
        '    try:\n'
        '        with pd.option_context("future.infer_freq_returns_offset", True):\n'
        '            inferred = pd.infer_freq(idx)\n'
        '    except pd.errors.OptionError:\n'
        '        inferred = pd.infer_freq(idx)\n'
    )
    assert old in text, "frequency.py: pandas option_context patch site not found"
    path.write_text(text.replace(old, new, 1))
    PY
  '';

  dependencies = [
    fastmcp
  ]
  ++ fastmcp.optional-dependencies.apps
  ++ fastmcp.optional-dependencies.tasks
  ++ [
    holidays
    matplotlib
    numpy
    openpyxl
    pandas
    timestral
  ];

  # nixpkgs ships pandas 3.0.4; upstream asks for >=3.1.0
  pythonRelaxDeps = [ "pandas" ];

  # Skill definitions shipped with the server, consumable through
  # TIMESTRAL_SKILLS_DIR (agent clients load them from that directory).
  postInstall = ''
    mkdir -p $out/share/timestral-mcp
    cp -r skills $out/share/timestral-mcp/skills
  '';

  passthru.skills = "${finalAttrs.finalPackage}/share/timestral-mcp/skills";

  # upstream tests require a downloaded model and network access
  doCheck = false;

  pythonImportsCheck = [ "timestral_mcp" ];

  meta = {
    description = "MCP server exposing Mistral's Timestral models for probabilistic time series forecasting";
    homepage = "https://github.com/CalettiGabriele/Timestral-MCP";
    # The upstream repository publishes no license, so all rights are reserved.
    license = lib.licenses.unfree;
    maintainers = [ lib.maintainers.gaelj ];
    mainProgram = "timestral-mcp";
  };
})
