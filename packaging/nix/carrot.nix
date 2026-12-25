# The released Carrot compiler with its official packages. FastDir needs a
# release newer than 0.12.1; when one is out, set `version` and take the
# hashes from its SHA256SUMS (`nix hash convert --hash-algo sha256 <hex>`).
{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  libffi,
  zlib,
  zstd,
}:

let
  version = "0.12.1";
  hashes = {
    x86_64-linux = "sha256-iaF81MRtcgUjkE6sjTU4Za3TPkYMalF8kRpBF91mIHk=";
    aarch64-linux = "sha256-TS+NqZjpkeTzTsTvV+29ICQyx8KDfadFJBM6r3tETRY=";
  };
  triple = "${stdenv.hostPlatform.parsed.cpu.name}-unknown-linux-gnu";
in
stdenv.mkDerivation {
  pname = "carrot";
  inherit version;

  src = fetchurl {
    url = "https://github.com/RicardoMilos7/carrot/releases/download/v${version}/carrot-${version}-${triple}.tar.gz";
    hash = hashes.${stdenv.hostPlatform.system};
  };

  nativeBuildInputs = [ autoPatchelfHook ];
  buildInputs = [
    libffi
    stdenv.cc.cc.lib
    zlib
    zstd
  ];
  # Only programs that draw with the GPU load it.
  autoPatchelfIgnoreMissingDeps = true;

  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;

  # The compiler looks for `packages` and `lib` next to itself.
  installPhase = ''
    mkdir -p $out/opt/carrot $out/bin
    cp -r carrot packages lib $out/opt/carrot/
    ln -s $out/opt/carrot/carrot $out/bin/carrot
  '';

  meta = {
    description = "Compiler and tools of the Carrot programming language";
    homepage = "https://github.com/RicardoMilos7/carrot";
    platforms = lib.attrNames hashes;
    mainProgram = "carrot";
  };
}
