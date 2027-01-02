{
  lib,
  rustPlatform,
  fetchFromGitHub,
  pkg-config,
  openssl,
  sops,
  libgit2_2,
  nix-update-script,
}:
rustPlatform.buildRustPackage rec {
  pname = "opsops";
  version = "1.4.1";

  src = fetchFromGitHub {
    owner = "frostplexx";
    repo = "opsops";
    rev = "v${version}";
    sha256 = "sha256-dtTOVqfx3yj+4/FD9RTZvx3W4o9xz6pxwaOUSqjf4BY=";
  };

  cargoHash = "sha256-NUoWbVor/x/F6Zhh0f5rezGKBY9/fshQHmQDsEZgcqU=";

  nativeBuildInputs = [
    pkg-config
    sops
  ];

  buildInputs = [
    openssl
    libgit2_2
    sops
  ];

  postInstall = ''
    # Create directories for docs
    mkdir -p $out/share/man/man1
    mkdir -p $out/share/fish/vendor_completions.d

    # Generate docs
    $out/bin/opsops generate-docs --dir $TMPDIR/docs

    # Install man page
    cp $TMPDIR/docs/man/opsops.1 $out/share/man/man1/

    # Install fish completions
    cp $TMPDIR/docs/completions/opsops.fish $out/share/fish/vendor_completions.d/
  '';

  passthru.updateScript = nix-update-script {};

  meta = with lib; {
    description = "A simple tool for managing secrets (with 1password integration)";
    homepage = "https://github.com/frostplexx/opsops";
    license = licenses.mit;
    mainProgram = "opsops";
  };
}
