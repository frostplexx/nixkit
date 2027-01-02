{
  cacert,
  fetchFromGitHub,
  lib,
  libssh2,
  libxcrypt-legacy,
  nix-update-script,
  openldap,
  openssl,
  stdenv,
  symlinkJoin,
}: let
  # Stands in for core/vendor, which upstream's scripts/fetch-libs.sh fills
  # with Homebrew bottles.
  vendor = symlinkJoin {
    name = "ldap-studio-vendor";
    paths = lib.concatMap (p: [(lib.getLib p) (lib.getDev p)]) [
      openldap
      libssh2
      libxcrypt-legacy
      openssl
    ];
    postBuild = ''
      ln -s ${cacert}/etc/ssl/certs/ca-bundle.crt "$out/cacert.pem"
    '';
  };
in
  stdenv.mkDerivation (finalAttrs: {
    pname = "ldap-studio";
    version = "1.4.0";

    src = fetchFromGitHub {
      owner = "dethdkn";
      repo = "ldap-studio";
      tag = "v${finalAttrs.version}";
      hash = "sha256-UzqPRlZOUkBxf4ZpcKu+HVxpnqdWdwdfmE2e+PQ33W8=";
    };

    __noChroot = true;

    dontConfigure = true;

    postPatch = ''
      ln -s ${vendor} core/vendor

      # TODO: drop and use OpenSSL 4 once nixpkgs has openldap 2.7; 2.6 doesn't
      # build against it, and this call doesn't exist in OpenSSL 3.
      substituteInPlace core/src/connect.c \
        --replace-fail 'X509_check_certificate_times(NULL, cert, NULL) != 1' \
        'X509_cmp_current_time(X509_get0_notAfter(cert)) <= 0 || X509_cmp_current_time(X509_get0_notBefore(cert)) >= 0'

      # Updates come through nixkit, so drop the daily GitHub release prompt.
      substituteInPlace ldap-studio/ldap_studioApp.swift \
        --replace-fail 'Task { await UpdateChecker.shared.checkOnLaunch() }' ""
    '';

    buildPhase = ''
      runHook preBuild

      export DEVELOPER_DIR="/Applications/Xcode.app/Contents/Developer"
      if [ ! -d "$DEVELOPER_DIR" ]; then
        echo "ERROR: system Xcode not found at $DEVELOPER_DIR." >&2
        echo "       Install Xcode from the App Store (xcodebuild is required to build from source)." >&2
        exit 1
      fi

      export HOME="$TMPDIR/build-home"
      export CFFIXED_USER_HOME="$HOME"
      mkdir -p "$HOME/Library/Caches"

      unset CC CXX CPP LD AS AR NM RANLIB STRIP OBJCOPY SIZE STRINGS LIPO \
        CFLAGS CXXFLAGS CPPFLAGS LDFLAGS ASFLAGS HOST_CC HOST_CXX SDKROOT \
        NIX_CFLAGS_COMPILE NIX_CFLAGS_LINK NIX_LDFLAGS NIX_CC NIX_BINTOOLS
      export PATH="$DEVELOPER_DIR/Toolchains/XcodeDefault.xctoolchain/usr/bin:$DEVELOPER_DIR/usr/bin:/usr/bin:/bin:/usr/sbin:/sbin"

      # With signing disabled the project skips copying the dylibs into the
      # bundle, so the app links them from the store and they stay in its closure.
      /usr/bin/xcodebuild \
        -project ldap-studio.xcodeproj \
        -scheme ldap-studio \
        -configuration Release \
        -derivedDataPath "$TMPDIR/DerivedData" \
        ARCHS=arm64 \
        ONLY_ACTIVE_ARCH=YES \
        CLANG_MODULE_CACHE_PATH="$TMPDIR/ModuleCache" \
        OTHER_SWIFT_FLAGS='$(inherited) -disable-sandbox' \
        DEVELOPMENT_TEAM= \
        CODE_SIGNING_ALLOWED=NO \
        build

      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall

      APP="$TMPDIR/DerivedData/Build/Products/Release/ldap-studio.app"
      if [ ! -d "$APP" ]; then
        echo "ERROR: build product not found at $APP" >&2
        ls -la "$TMPDIR/DerivedData/Build/Products/Release/" 2>/dev/null || true
        exit 1
      fi

      mkdir -p "$out/Applications"
      cp -R "$APP" "$out/Applications/ldap-studio.app"
      /usr/bin/codesign --force --deep --sign - \
        --entitlements ldap-studio/ldap-studio.entitlements \
        "$out/Applications/ldap-studio.app"

      runHook postInstall
    '';

    dontFixup = true;

    passthru.updateScript = nix-update-script {};

    meta = {
      description = "Native macOS LDAP browser and editor (built from source)";
      homepage = "https://github.com/dethdkn/ldap-studio";
      license = lib.licenses.mit;
      platforms = ["aarch64-darwin"];
      sourceProvenance = [lib.sourceTypes.fromSource];
      mainProgram = "ldap-studio";
      maintainers = [];
    };
  })
