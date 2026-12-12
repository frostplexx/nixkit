{
  lib,
  stdenv,
  fetchFromGitHub,
  nodejs,
  pnpm,
  pnpmConfigHook,
  fetchPnpmDeps,
  makeWrapper,
  nix-update-script,
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "mcp-remote";
  version = "0.18.3";

  src = fetchFromGitHub {
    owner = "geelen";
    repo = "mcp-remote";
    rev = "v${finalAttrs.version}";
    hash = "sha256-pSz3jXMpZ6IvS/O53MqM1ktJ6QK9/Nm58p9+0C4fGOU=";
  };

  pnpmDeps = fetchPnpmDeps {
    inherit (finalAttrs) pname version src;
    fetcherVersion = 4;
    # pnpm 11 leaves an empty v11/links dir in the store on darwin but not on
    # linux, so the hash would differ per platform. Drop it before packing.
    preFixup = ''
      rm -rf $storePath/v11/links
    '';
    hash = "sha256-OJXBNP0ms9E+V8o3xFqruPYUf7I4belz4faYSliBvHE=";
  };

  nativeBuildInputs = [
    nodejs
    pnpm
    pnpmConfigHook
    makeWrapper
  ];

  buildPhase = ''
    runHook preBuild
    pnpm build
    runHook postBuild
  '';

  # tsup externalises everything in dependencies, so dist alone does not run:
  # express, open, undici and strict-url-sanitise have to ship alongside it.
  installPhase = ''
    runHook preInstall

    # pnpm 12's prune verifies the lockfile against the registry, which the
    # sandbox can't reach; an offline --prod reinstall gets the same result.
    rm -rf node_modules
    pnpm install --offline --prod --ignore-scripts --frozen-lockfile

    mkdir -p $out/lib/mcp-remote
    cp -r dist node_modules package.json $out/lib/mcp-remote/

    makeWrapper ${lib.getExe nodejs} $out/bin/mcp-remote \
      --add-flags $out/lib/mcp-remote/dist/proxy.js
    makeWrapper ${lib.getExe nodejs} $out/bin/mcp-remote-client \
      --add-flags $out/lib/mcp-remote/dist/client.js

    runHook postInstall
  '';

  passthru.updateScript = nix-update-script {};

  meta = {
    description = "Proxy that lets stdio-only MCP clients connect to remote MCP servers";
    homepage = "https://github.com/geelen/mcp-remote";
    license = lib.licenses.mit;
    mainProgram = "mcp-remote";
    platforms = lib.platforms.unix;
  };
})
