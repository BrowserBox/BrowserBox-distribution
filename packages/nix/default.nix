{ pkgs ? import <nixpkgs> {} }:

pkgs.stdenvNoCC.mkDerivation rec {
  pname = "browserbox";
  version = "16.2.8";

  src = pkgs.fetchurl {
    url = "https://github.com/BrowserBox/BrowserBox/releases/download/v${version}/browserbox-linux-x64";
    sha256 = "db0c56417fa8c6b23dc941ab168ed789240af2c01df972cfae16e34fbf5ac6e5";
  };

  dontUnpack = true;

  installPhase = ''
    install -Dm755 "$src" "$out/bin/browserbox"
  '';

  meta = with pkgs.lib; {
    description = "Standalone BrowserBox Linux binary";
    homepage = "https://github.com/BrowserBox/BrowserBox";
    license = licenses.unfreeRedistributable;
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ sourceTypes.binaryNativeCode ];
    mainProgram = "browserbox";
  };
}
