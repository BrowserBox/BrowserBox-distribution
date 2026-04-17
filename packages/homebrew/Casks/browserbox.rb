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

  postflight do
    manifest_dir = File.join(Dir.home, ".config", "dosaygo", "bbpro")
    manifest_path = File.join(manifest_dir, "release.manifest.json")
    sig_path = File.join(manifest_dir, "release.manifest.json.sig")

    system_command "/bin/mkdir", args: ["-p", manifest_dir]
    system_command "/usr/bin/curl",
                   args: [
                     "-fsSL",
                     "https://github.com/BrowserBox/BrowserBox/releases/download/v16.2.8/release.manifest.json",
                     "-o",
                     manifest_path,
                   ]
    system_command "/usr/bin/curl",
                   args: [
                     "-fsSL",
                     "https://github.com/BrowserBox/BrowserBox/releases/download/v16.2.8/release.manifest.json.sig",
                     "-o",
                     sig_path,
                   ]

    manifest_sha = system_command("/usr/bin/shasum", args: ["-a", "256", manifest_path]).stdout.split.first
    raise CaskError, "BrowserBox release manifest checksum mismatch" unless manifest_sha == "8ac69bf625381f21f2097a91bf6e2d2ae7c2b6612577ba2c647c3b027326f595"

    sig_sha = system_command("/usr/bin/shasum", args: ["-a", "256", sig_path]).stdout.split.first
    raise CaskError, "BrowserBox release manifest signature checksum mismatch" unless sig_sha == "2bdd44c41c17def56f3b278127d4e56b3e6d22c52c77b5d1e1b219e631c25ad7"

    system_command "/bin/chmod", args: ["0644", manifest_path, sig_path]
  end

  caveats <<~EOS
    Release manifest installed to:

      ~/.config/dosaygo/bbpro/release.manifest.json

    Complete machine setup with:

      browserbox --full-install <hostname> <email>

    Example:

      browserbox --full-install localhost you@example.com
  EOS
end
