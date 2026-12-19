# herdr-core (`hc`), from Herdr's own release: not in nixpkgs or Homebrew.
# url and sha256 come from https://releases.herdr.dev/core/latest.json; bump
# both together.
#
# The binary is signed by Herdr with the hardened runtime, so it is copied
# as-is: no strip, no fixup, which would break the signature and get it
# killed on Apple Silicon.
{ stdenvNoCC, fetchurl }:

stdenvNoCC.mkDerivation rec {
  pname = "herdr-core";
  version = "0.1.23";

  src = fetchurl {
    url = "https://releases.herdr.dev/core/${version}/herdr-core-macos-aarch64.tar.gz";
    sha256 = "42627cb9328d181b80aaa82f64e4f404fd7df12f9f8c723269d7208d5ea76d09";
  };

  sourceRoot = ".";
  dontConfigure = true;
  dontBuild = true;
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 herdr-core "$out/bin/herdr-core"
    ln -s herdr-core "$out/bin/hc"
    runHook postInstall
  '';

  meta = {
    description = "Herdr's terminal and agent core, what the Herdr phone app talks to";
    homepage = "https://herdr.dev/core/";
    platforms = [ "aarch64-darwin" ];
    mainProgram = "hc";
  };
}
