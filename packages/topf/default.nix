{
  lib,
  buildGoLatestModule,
  fetchFromGitHub,
  nix-update-script,
}:
buildGoLatestModule rec {
  pname = "topf";
  version = "0.7.0";

  src = fetchFromGitHub {
    owner = "postfinance";
    repo = "topf";
    rev = "v${version}";
    hash = "sha256-m5g0W6ESPaw8ehFeO4Bm3RRB+cVlpa3IExI93U5JpqQ=";
  };

  vendorHash = "sha256-JK1QvB1gZuQ4wfgEnt94i9DiKgr5j47CDzCdS2/95vY=";

  subPackages = ["cmd/topf"];

  ldflags = ["-s" "-w" "-X" "main.version=${version}"];

  passthru.updateScript = nix-update-script {};

  meta = with lib; {
    description = "Talos Orchestrator by PostFinance for managing Talos based Kubernetes clusters";
    homepage = "https://github.com/postfinance/topf";
    license = licenses.mit;
    mainProgram = "topf";
  };
}
