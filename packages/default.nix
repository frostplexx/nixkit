{
  pkgs ? import <nixpkgs> {},
  system ? builtins.currentSystem,
}: let
  isLinux = system == "x86_64-linux" || system == "aarch64-linux";
  isDarwin = system == "x86_64-darwin" || system == "aarch64-darwin";

  dimclient = pkgs.callPackage ./dimclient {};
  ndcli = pkgs.callPackage ./ndcli {inherit dimclient;};
  prlspPkgs = pkgs.callPackage ./prlsp {};
  inherit (prlspPkgs) prlsp prlsp-nvim;

  packages =
    {
      better-json5-lsp = pkgs.callPackage ./better-json5-lsp {};
      flate = pkgs.callPackage ./flate {};
      mcp-remote = pkgs.callPackage ./mcp-remote {};
      prometheus-mcp-server = pkgs.callPackage ./prometheus-mcp-server {};
      kubernetes-mcp-server = pkgs.callPackage ./kubernetes-mcp-server {};
      renovate-jhc = pkgs.callPackage ./renovate-jhc {inherit (pkgs) renovate;};
      topf = pkgs.callPackage ./topf {};
    }
    // (
      if isDarwin
      then {
        defaultbrowser = pkgs.callPackage ./defaultbrowser {};
        nixupdater = pkgs.callPackage ./nixupdater {};
        opsops = pkgs.callPackage ./opsops {};
        skhd_zig = pkgs.callPackage ./skhd_zig {};
        yabai = pkgs.callPackage ./yabai {};
        podman-mac-helper = pkgs.callPackage ./podman-mac-helper {};
        ghostty-tip = pkgs.callPackage ./ghostty-tip {};
        mac-mouse-fix = pkgs.callPackage ./mac-mouse-fix {};
        ldap-studio = pkgs.callPackage ./ldap-studio {};
        rex-app = pkgs.callPackage ./rex-app {};
      }
      else {}
    )
    // (
      if isLinux
      then {
        sunshine-virt-display = pkgs.callPackage ./sunshine-virt-display {};
        opsops = pkgs.callPackage ./opsops {};
      }
      else {}
    );
in
  packages // {inherit dimclient ndcli prlsp prlsp-nvim;}
