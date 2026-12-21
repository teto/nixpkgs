{
  lib,
  stdenv,
  buildPythonPackage,
  buildNpmPackage,
  fetchFromGitHub,
  fetchNpmDeps,
  installShellFiles,
  nodejs,
  npmHooks,

  # build-system
  setuptools,

  # dependencies
  docling-core,
  docling-jobkit,
  docling-mcp,
  docling-slim,
  fastapi,
  httpx,
  opentelemetry-api,
  opentelemetry-exporter-otlp,
  opentelemetry-exporter-prometheus,
  opentelemetry-instrumentation-fastapi,
  opentelemetry-sdk,
  prometheus-client,
  pydantic,
  pydantic-settings,
  python-multipart,
  scalar-fastapi,
  typer,
  uvicorn,
  websockets,

  # optional-dependencies
  # tesserocr:
  tesserocr,
  # easyocr:
  easyocr,
  # rapidocr:
  rapidocr,
  onnxruntime,
  # flash-attn:
  flash-attn,

  # tests
  versionCheckHook,

  withUI ? false,
  withTesserocr ? false,
  withRapidocr ? false,
}:

let
  version = "1.43.0";

  src = fetchFromGitHub {
    owner = "docling-project";
    repo = "docling-serve";
    tag = "v${version}";
    hash = "sha256-7cRYXGMiH3vGzhU4YH0L+RSL+rsao+IgRUQ1kMhQbwA=";
  };

  npmDeps = fetchNpmDeps {
    name = "docling-serve-ui-${version}-npm-deps";
    src = "${src}/ui";
    hash = "sha256-NFkoQ1JfI7HOSLCPmtHoFcAxn9A4IujBN80lMeungpc=";
  };

  ui = buildNpmPackage {
    pname = "docling-serve-ui";
    inherit version src npmDeps;

    npmRoot = "ui";

    dontNpmBuild = true;
    buildPhase = ''
      runHook preBuild
      mkdir -p docling_serve/ui_static
      npm --prefix ui run build
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      mkdir -p $out/share/docling-serve-ui
      cp -r docling_serve/ui_static/. $out/share/docling-serve-ui/
      runHook postInstall
    '';

    meta = {
      description = "Web UI for Docling Serve";
      homepage = "https://github.com/docling-project/docling-serve";
      license = lib.licenses.mit;
      maintainers = [ ];
      platforms = lib.platforms.all;
    };
  };
in
buildPythonPackage (finalAttrs: {
  pname = "docling-serve";
  inherit version;
  pyproject = true;

  inherit src;

  passthru.ui = ui;

  build-system = [
    setuptools
  ];

  dependencies = [
    docling-core
    docling-jobkit
    docling-mcp
    docling-slim
    fastapi
    httpx
    opentelemetry-api
    opentelemetry-exporter-otlp
    opentelemetry-exporter-prometheus
    opentelemetry-instrumentation-fastapi
    opentelemetry-sdk
    prometheus-client
    pydantic
    pydantic-settings
    python-multipart
    scalar-fastapi
    typer
    uvicorn
    websockets
  ]
  ++ docling-slim.optional-dependencies.standard
  ++ docling-slim.optional-dependencies.service-client
  ++ docling-slim.optional-dependencies.models-remote
  ++ docling-slim.optional-dependencies.format-opendocument
  ++ docling-jobkit.optional-dependencies.rq
  ++ docling-jobkit.optional-dependencies.ray
  ++ docling-jobkit.optional-dependencies.vlm
  ++ docling-jobkit.optional-dependencies.azure
  ++ docling-jobkit.optional-dependencies.gcloudstorage
  ++ docling-jobkit.optional-dependencies.gdrive
  ++ fastapi.optional-dependencies.standard
  ++ uvicorn.optional-dependencies.standard
  ++ lib.optionals withTesserocr finalAttrs.passthru.optional-dependencies.tesserocr
  ++ lib.optionals withRapidocr finalAttrs.passthru.optional-dependencies.rapidocr;

  optional-dependencies = {
    tesserocr = [
      tesserocr
    ];
    easyocr = [
      easyocr
    ];
    rapidocr = [
      rapidocr
      onnxruntime
    ];
    flash-attn = [
      flash-attn
    ];
  };

  # Web UI bundle, served when DOCLING_SERVE_ENABLE_UI is set
  nativeBuildInputs = [
    installShellFiles
  ]
  ++ lib.optionals withUI [
    nodejs
    npmHooks.npmConfigHook
  ];
  npmRoot = "ui";
  npmDeps = if withUI then npmDeps else null;
  preBuild = lib.optionalString withUI ''
    npm --prefix ui run build
  '';

  postInstall = lib.optionalString (stdenv.buildPlatform.canExecute stdenv.hostPlatform) ''
    # typer otherwise tries to detect the shell from the process tree
    export _TYPER_COMPLETE_TEST_DISABLE_SHELL_DETECTION=1
    installShellCompletion --cmd docling-serve \
      --bash <($out/bin/docling-serve --show-completion bash) \
      --fish <($out/bin/docling-serve --show-completion fish) \
      --zsh <($out/bin/docling-serve --show-completion zsh)
  '';

  pythonImportsCheck = [
    "docling_serve"
  ];

  # Python tests require network
  nativeCheckInputs = [
    versionCheckHook
  ];

  meta = {
    description = "Running Docling as an API service";
    homepage = "https://github.com/docling-project/docling-serve";
    changelog = "https://github.com/docling-project/docling-serve/blob/${finalAttrs.src.tag}/CHANGELOG.md";
    license = lib.licenses.mit;
    mainProgram = "docling-serve";
    maintainers = [ ];
  };
})
