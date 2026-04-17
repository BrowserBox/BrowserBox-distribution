cask "browserbox" do
  version "16.2.8"
  sha256 "bf68126ff294927c9b3e4e600d32a299483ef0962fe8a4184ee7a123f576b5d7"

  url "https://github.com/BrowserBox/BrowserBox/releases/download/v#{version}/browserbox-macos-arm64",
      verified: "github.com/BrowserBox/BrowserBox/"
  name "BrowserBox"
  desc "Standalone BrowserBox binary"
  homepage "https://github.com/BrowserBox/BrowserBox"

  depends_on arch: :arm64

  binary "browserbox-macos-arm64", target: "browserbox"

  caveats <<~EOS
    Complete machine setup with:

      browserbox --full-install <hostname> <email>

    Example:

      browserbox --full-install localhost you@example.com
  EOS
end
