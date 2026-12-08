{
  lib,
  buildPythonPackage,
  fetchFromGitHub,
  aws-lc,
  zstd,
  pkg-config,
  pytestCheckHook,
  rustPlatform,

  typing-extensions,

  # optional-dependencies
  opentelemetry-api,

  pydantic-monty-runtime,

  # tests
  anyio,
  dirty-equals,
  grpcio,
  inline-snapshot,
  opentelemetry-sdk,
  pytest-examples,
  pytest-pretty,
}:

buildPythonPackage (finalAttrs: {
  pname = "pydantic-monty-client";
  version = "1.6.0";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "pydantic";
    repo = "monty";
    tag = "v${finalAttrs.version}";
    hash = "sha256-p6yuPTvcyFLiFZbjrr3vRqt5CBDJvVc9jajo+Y0QTps=";
  };

  cargoDeps = rustPlatform.fetchCargoVendor {
    inherit (finalAttrs) src version;
    pname = "pydantic-monty";
    hash = "sha256-0BoDAnhzHUMrk0RS1yMsKCYLPBX8PAKjuLnGsGHOKNA=";
  };

  nativeBuildInputs = [
    pkg-config
    rustPlatform.cargoSetupHook
    rustPlatform.maturinBuildHook
  ];

  buildInputs = [
    aws-lc
    zstd
  ];

  # The worker binary lives in pydantic-monty-runtime's store path, which is not
  # the scripts directory of the Python environment the client is imported from.
  # MONTY_BIN still takes precedence.
  postPatch = ''
    substituteInPlace crates/monty-python/python/pydantic_monty/_binary.py \
      --replace-fail "shutil.which('monty')" "'${lib.getExe pydantic-monty-runtime}'"
  '';

  maturinBuildFlags = [
    "-m"
    "crates/monty-python/Cargo.toml"
  ];

  dependencies = [ typing-extensions ];

  optional-dependencies = {
    opentelemetry = [ opentelemetry-api ];
  };

  nativeCheckInputs = [
    anyio
    dirty-equals
    grpcio
    inline-snapshot
    opentelemetry-sdk
    pytest-examples
    pytest-pretty
    pytestCheckHook
  ]
  ++ finalAttrs.passthru.optional-dependencies.opentelemetry;

  pytestFlags = [
    "--config-file"
    "crates/monty-python/pyproject.toml"
    "-Wignore::pytest.PytestRemovedIn10Warning"
  ];

  enabledTestPaths = [ "crates/monty-python/tests" ];

  disabledTests = [
    # These tests fails because they expect to have multiple cores
    # to produce a predicted speedup measurement, which we cannot
    # achieve in the sandbox.
    "test_parallel_exec"
    # Lints README snippets with ruff; fails on style rules depending on the ruff version
    "test_readme_examples"
  ];

  pythonImportsCheck = [ "pydantic_monty" ];

  meta = {
    description = "Python client for the Monty sandbox, a minimal and secure Python interpreter written in Rust";
    homepage = "https://github.com/pydantic/monty";
    changelog = "https://github.com/pydantic/monty/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ squat ];
  };
})
