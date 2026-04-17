{ pkgs ? import <nixpkgs> {} }:

pkgs.stdenvNoCC.mkDerivation rec {
  pname = "browserbox";
  version = "16.2.8";

  nativeBuildInputs = [ pkgs.makeWrapper ];

  binarySrc = pkgs.fetchurl {
    url = "https://github.com/BrowserBox/BrowserBox/releases/download/v${version}/browserbox-linux-x64";
    sha256 = "db0c56417fa8c6b23dc941ab168ed789240af2c01df972cfae16e34fbf5ac6e5";
  };

  releaseManifestSrc = pkgs.fetchurl {
    url = "https://github.com/BrowserBox/BrowserBox/releases/download/v${version}/release.manifest.json";
    sha256 = "8ac69bf625381f21f2097a91bf6e2d2ae7c2b6612577ba2c647c3b027326f595";
  };

  releaseManifestSigSrc = pkgs.fetchurl {
    url = "https://github.com/BrowserBox/BrowserBox/releases/download/v${version}/release.manifest.json.sig";
    sha256 = "2bdd44c41c17def56f3b278127d4e56b3e6d22c52c77b5d1e1b219e631c25ad7";
  };

  dontUnpack = true;

  installPhase = ''
    install -Dm755 "$binarySrc" "$out/libexec/browserbox/browserbox"
    install -Dm644 "$releaseManifestSrc" "$out/share/dosaygo/bbpro/release.manifest.json"
    install -Dm644 "$releaseManifestSigSrc" "$out/share/dosaygo/bbpro/release.manifest.json.sig"
    makeWrapper "$out/libexec/browserbox/browserbox" "$out/bin/browserbox"       --set BBX_RELEASE_MANIFEST_PATH "$out/share/dosaygo/bbpro/release.manifest.json"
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
