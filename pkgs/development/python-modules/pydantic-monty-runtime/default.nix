{
  lib,
  buildPythonPackage,
  aws-lc,
  zstd,
  pkg-config,
  rustPlatform,
  pydantic-monty-client,
}:

buildPythonPackage {
  pname = "pydantic-monty-runtime";
  inherit (pydantic-monty-client) version src cargoDeps;
  pyproject = true;

  nativeBuildInputs = [
    pkg-config
    rustPlatform.cargoSetupHook
    rustPlatform.maturinBuildHook
  ];

  buildInputs = [
    aws-lc
    zstd
  ];

  maturinBuildFlags = [
    "-m"
    "crates/monty-runtime/Cargo.toml"
  ];

  # Only ships the `monty` binary, no Python module
  doCheck = false;

  meta = {
    description = "The monty worker binary, spawned as subprocesses by pydantic-monty";
    homepage = "https://github.com/pydantic/monty";
    changelog = "https://github.com/pydantic/monty/releases/tag/${pydantic-monty-client.src.tag}";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ squat ];
    mainProgram = "monty";
  };
}
