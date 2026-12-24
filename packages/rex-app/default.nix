{
  fetchurl,
  lib,
  nix-update-script,
  stdenvNoCC,
  undmg,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "rex-app";
  version = "1.0.2-2522";

  src = fetchurl {
    url = "https://blob.superlogical.com/public/rex-app/preview/Rex-${finalAttrs.version}.dmg";
    hash = "sha256-PaYTcPZx25odogBC5N58baJo9bFQWD9DI1iiWbfkgh0=";
  };

  nativeBuildInputs = [undmg];

  sourceRoot = ".";

  installPhase = ''
    runHook preInstall

    mkdir -p "$out/Applications"
    cp -R Rex.app "$out/Applications/"

    runHook postInstall
  '';

  # Any change to the bundle breaks its code signature
  dontFixup = true;

  passthru = {
    updateScript = nix-update-script {};
    renovate.datasource = "custom.rex-app";
  };

  meta = {
    description = "Mac app for Rex, the multiplexer for all work (preview channel)";
    homepage = "https://superlogical.com";
    license = lib.licenses.unfree;
    platforms = ["aarch64-darwin"];
    sourceProvenance = [lib.sourceTypes.binaryNativeCode];
    maintainers = [];
  };
})
