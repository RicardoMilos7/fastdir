# FastDir built from this checkout. Used by the repository's flake.nix; a
# nixpkgs submission would fetch the release tag instead of `src` below.
{
  lib,
  stdenv,
  carrot,
  fetchurl,
  makeWrapper,
  unzip,
  fontconfig,
  freetype,
  harfbuzz,
  libxkbcommon,
  openssl,
  wayland,
  xorg,
}:

let
  workspace = lib.importTOML ../../carrot.toml;
  # Opened with dlopen at run time, so they are not in the binary's RUNPATH.
  runtimeLibs = [
    fontconfig
    freetype
    harfbuzz
    stdenv.cc.cc.lib
    libxkbcommon
    wayland
    xorg.libX11
    xorg.libXcursor
    xorg.libXi
  ];
  # Screen reader support, loaded from ../lib/fastdir. Radish is written for
  # exactly this version (see packaging/accesskit.sh).
  accesskitVersion = "0.24.0";
  accesskit = fetchurl {
    url = "https://github.com/AccessKit/accesskit-c/releases/download/${accesskitVersion}/accesskit-c-${accesskitVersion}.zip";
    sha256 = "648da01c966ad94aef91d15b3af3ffb1f988c137368608b441e3ca4e949cc186";
  };
in
stdenv.mkDerivation {
  pname = "fastdir";
  inherit (workspace.workspace.package) version;

  src = lib.fileset.toSource {
    root = ../..;
    fileset = lib.fileset.unions [
      ../../carrot.toml
      ../../carrot.lock
      ../../src
      ../../packages
      ../../assets
      ../../packaging/linux
    ];
  };

  nativeBuildInputs = [
    carrot
    makeWrapper
    unzip
  ];

  buildInputs = [ openssl ];

  buildPhase = ''
    runHook preBuild
    export HOME=$TMPDIR
    carrot build --release --locked -j $NIX_BUILD_CORES
    runHook postBuild
  '';

  # The test suite is run by the project's CI; the GUI tests need a display.
  doCheck = false;

  installPhase = ''
    runHook preInstall
    install -Dm755 target/carrot/release/bin/fastdir $out/bin/fastdir
    install -Dm755 target/carrot/release/bin/fastdir_cli $out/bin/fastdir-cli
    unzip -qj ${accesskit} '*/lib/linux/x86_64/shared/libaccesskit.so'
    install -Dm644 libaccesskit.so $out/lib/fastdir/libaccesskit-${accesskitVersion}.so
    install -Dm644 packaging/linux/io.github.enekocm7.FastDir.desktop \
      $out/share/applications/io.github.enekocm7.FastDir.desktop
    install -Dm644 packaging/linux/io.github.enekocm7.FastDir.metainfo.xml \
      $out/share/metainfo/io.github.enekocm7.FastDir.metainfo.xml
    install -Dm644 assets/logo.svg \
      $out/share/icons/hicolor/scalable/apps/io.github.enekocm7.FastDir.svg
    runHook postInstall
  '';

  postFixup = ''
    wrapProgram $out/bin/fastdir \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath runtimeLibs}
  '';

  passthru = { inherit runtimeLibs; };

  meta = {
    description = "Blazing fast disk usage analyzer with a WinDirStat-style treemap";
    homepage = "https://github.com/enekocm7/fastdir";
    license = lib.licenses.gpl3Plus;
    mainProgram = "fastdir";
    platforms = lib.platforms.linux;
  };
}
