import { execFileSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import process from "node:process";
import { fileURLToPath } from "node:url";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const rootDir = path.resolve(__dirname, "..");
const workflowName = "bbx Saga Test Suite (Public Release)";
const sourceRepo = "BrowserBox/BrowserBox";
const requiredAssets = [
  "browserbox-linux-x64",
  "browserbox-macos-arm64",
  "browserbox-win-x64.exe",
  "release.manifest.json",
  "release.manifest.json.sig"
];

function ghJson(args) {
  const stdout = execFileSync("gh", args, {
    cwd: rootDir,
    encoding: "utf8"
  });
  return JSON.parse(stdout);
}

function sha256Digest(asset) {
  const digest = typeof asset.digest === "string" ? asset.digest : "";
  if (!digest.startsWith("sha256:")) {
    throw new Error(`Asset ${asset.name} is missing a sha256 digest.`);
  }
  return digest.slice("sha256:".length);
}

function assetMap(release) {
  const assets = new Map(release.assets.map((asset) => [asset.name, asset]));
  for (const assetName of requiredAssets) {
    if (!assets.has(assetName)) {
      throw new Error(`Release ${release.tagName} is missing asset ${assetName}.`);
    }
  }
  return assets;
}

function workflowRuns() {
  return ghJson([
    "api",
    `repos/${sourceRepo}/actions/runs?event=release&per_page=50`
  ]).workflow_runs;
}

function findSuccessfulSagaTag() {
  const runs = workflowRuns();
  const run = runs.find((candidate) => (
    candidate.name === workflowName &&
    candidate.conclusion === "success" &&
    typeof candidate.head_branch === "string" &&
    candidate.head_branch.startsWith("v")
  ));
  if (!run) {
    throw new Error("No successful public saga run was found.");
  }
  return run.head_branch;
}

function sagaSucceededForTag(tag) {
  const runs = workflowRuns().filter((candidate) => (
    candidate.name === workflowName &&
    candidate.head_branch === tag
  ));
  if (runs.some((candidate) => candidate.conclusion === "success")) {
    return true;
  }
  if (runs.some((candidate) => candidate.conclusion === "failure")) {
    return false;
  }
  return false;
}

function latestReleaseTag() {
  return ghJson(["api", `repos/${sourceRepo}/releases/latest`]).tag_name;
}

function resolveTag() {
  const explicitTag = process.argv[2] || process.env.BROWSERBOX_TAG || "";
  if (explicitTag) {
    if (!sagaSucceededForTag(explicitTag)) {
      throw new Error(`Refusing to sync ${explicitTag}: public saga has not succeeded.`);
    }
    return explicitTag;
  }

  const latestTag = latestReleaseTag();
  if (sagaSucceededForTag(latestTag)) {
    return latestTag;
  }
  return findSuccessfulSagaTag();
}

function releaseForTag(tag) {
  return ghJson(["release", "view", tag, "--repo", sourceRepo, "--json", "tagName,publishedAt,assets"]);
}

function versionFromTag(tag) {
  return tag.startsWith("v") ? tag.slice(1) : tag;
}

function renderCurrentRelease(metadata) {
  return `${JSON.stringify(metadata, null, 2)}\n`;
}

function renderHomebrew(version, macAsset, metadataAssets) {
  const manifestUrl = `https://github.com/BrowserBox/BrowserBox/releases/download/v${version}/release.manifest.json`;
  const manifestSigUrl = `https://github.com/BrowserBox/BrowserBox/releases/download/v${version}/release.manifest.json.sig`;
  return `cask "browserbox" do
  version "${version}"
  sha256 "${macAsset.sha256}"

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
                     "${manifestUrl}",
                     "-o",
                     manifest_path,
                   ]
    system_command "/usr/bin/curl",
                   args: [
                     "-fsSL",
                     "${manifestSigUrl}",
                     "-o",
                     sig_path,
                   ]

    manifest_sha = system_command("/usr/bin/shasum", args: ["-a", "256", manifest_path]).stdout.split.first
    raise CaskError, "BrowserBox release manifest checksum mismatch" unless manifest_sha == "${metadataAssets.releaseManifest.sha256}"

    sig_sha = system_command("/usr/bin/shasum", args: ["-a", "256", sig_path]).stdout.split.first
    raise CaskError, "BrowserBox release manifest signature checksum mismatch" unless sig_sha == "${metadataAssets.releaseManifestSig.sha256}"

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
`;
}

function renderChocolateyNuspec(version) {
  return `<?xml version="1.0"?>
<package xmlns="http://schemas.microsoft.com/packaging/2015/06/nuspec.xsd">
  <metadata>
    <id>browserbox</id>
    <version>${version}</version>
    <title>BrowserBox</title>
    <authors>BrowserBox</authors>
    <owners>BrowserBox</owners>
    <requireLicenseAcceptance>true</requireLicenseAcceptance>
    <projectUrl>https://github.com/BrowserBox/BrowserBox</projectUrl>
    <licenseUrl>https://github.com/BrowserBox/BrowserBox/blob/main/LICENSE.md</licenseUrl>
    <description>Install the standalone BrowserBox Windows binary from the public BrowserBox release channel.</description>
    <summary>BrowserBox standalone binary package scaffold.</summary>
    <tags>browserbox bbx remote-browser browser dosaygo</tags>
  </metadata>
</package>
`;
}

function renderChocolateyInstall(tag, windowsAsset, metadataAssets) {
  return `$ErrorActionPreference = 'Stop'

$packageName = 'browserbox'
$toolsDir = Split-Path -Parent $MyInvocation.MyCommand.Definition
$binaryPath = Join-Path $toolsDir 'browserbox.exe'
$packageParameters = Get-PackageParameters
$hostname = $packageParameters['Hostname']
$email = $packageParameters['Email']
$requireFullInstall = $env:BROWSERBOX_REQUIRE_FULL_INSTALL
$manifestDir = Join-Path $env:ProgramData 'dosaygo\\bbpro'
$userManifestDir = Join-Path $env:USERPROFILE '.config\\dosaygo\\bbpro'

try {
  if (-not (Test-Path $manifestDir)) {
    New-Item -ItemType Directory -Path $manifestDir -Force -ErrorAction Stop | Out-Null
  }
} catch {
  $manifestDir = $userManifestDir
  if (-not (Test-Path $manifestDir)) {
    New-Item -ItemType Directory -Path $manifestDir -Force | Out-Null
  }
}

$manifestPath = Join-Path $manifestDir 'release.manifest.json'
$manifestSigPath = Join-Path $manifestDir 'release.manifest.json.sig'

$packageArgs = @{
  packageName    = $packageName
  fileFullPath   = $binaryPath
  url            = 'https://github.com/BrowserBox/BrowserBox/releases/download/${tag}/browserbox-win-x64.exe'
  checksum       = '${windowsAsset.sha256}'
  checksumType   = 'sha256'
  softwareName   = 'BrowserBox*'
}

Get-ChocolateyWebFile @packageArgs | Out-Null

$manifestArgs = @{
  PackageName  = $packageName
  FileFullPath = $manifestPath
  Url          = 'https://github.com/BrowserBox/BrowserBox/releases/download/${tag}/release.manifest.json'
  Checksum     = '${metadataAssets.releaseManifest.sha256}'
  ChecksumType = 'sha256'
}

$manifestSigArgs = @{
  PackageName  = $packageName
  FileFullPath = $manifestSigPath
  Url          = 'https://github.com/BrowserBox/BrowserBox/releases/download/${tag}/release.manifest.json.sig'
  Checksum     = '${metadataAssets.releaseManifestSig.sha256}'
  ChecksumType = 'sha256'
}

Get-ChocolateyWebFile @manifestArgs | Out-Null
Get-ChocolateyWebFile @manifestSigArgs | Out-Null

if (-not (Test-Path $binaryPath)) {
  throw 'BrowserBox download completed without a local executable.'
}

Write-Host "BrowserBox binary installed to Chocolatey tools path."
Write-Host "BrowserBox release manifest installed to $manifestDir."

if ($hostname -and $email) {
  Write-Host "Running full BrowserBox setup for $hostname ..."
  & $binaryPath '--full-install' $hostname $email
  if ($LASTEXITCODE -ne 0) {
    throw "browserbox --full-install failed with exit code $LASTEXITCODE"
  }
} elseif ($requireFullInstall -and $requireFullInstall -ne '0' -and $requireFullInstall.ToLowerInvariant() -ne 'false') {
  throw 'BROWSERBOX_REQUIRE_FULL_INSTALL is set, but /Hostname: and /Email: package parameters were not provided.'
} else {
  Write-Warning 'BrowserBox machine setup was not run.'
  Write-Host 'Next step: browserbox --full-install <hostname> <email>'
  Write-Host 'Chocolatey example: choco install browserbox --params ''"/Hostname:localhost /Email:you@example.com"'''
}
`;
}

function renderNix(version, metadataAssets) {
  return `{ pkgs ? import <nixpkgs> {} }:

pkgs.stdenvNoCC.mkDerivation rec {
  pname = "browserbox";
  version = "${version}";

  nativeBuildInputs = [ pkgs.makeWrapper ];

  binarySrc = pkgs.fetchurl {
    url = "https://github.com/BrowserBox/BrowserBox/releases/download/v\${version}/browserbox-linux-x64";
    sha256 = "${metadataAssets.linuxX64.sha256}";
  };

  releaseManifestSrc = pkgs.fetchurl {
    url = "https://github.com/BrowserBox/BrowserBox/releases/download/v\${version}/release.manifest.json";
    sha256 = "${metadataAssets.releaseManifest.sha256}";
  };

  releaseManifestSigSrc = pkgs.fetchurl {
    url = "https://github.com/BrowserBox/BrowserBox/releases/download/v\${version}/release.manifest.json.sig";
    sha256 = "${metadataAssets.releaseManifestSig.sha256}";
  };

  dontUnpack = true;

  installPhase = ''
    install -Dm755 "$binarySrc" "$out/libexec/browserbox/browserbox"
    install -Dm644 "$releaseManifestSrc" "$out/share/dosaygo/bbpro/release.manifest.json"
    install -Dm644 "$releaseManifestSigSrc" "$out/share/dosaygo/bbpro/release.manifest.json.sig"
    makeWrapper "$out/libexec/browserbox/browserbox" "$out/bin/browserbox" \
      --set BBX_RELEASE_MANIFEST_PATH "$out/share/dosaygo/bbpro/release.manifest.json"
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
`;
}

function writeFile(relativePath, contents) {
  const absolutePath = path.join(rootDir, relativePath);
  fs.mkdirSync(path.dirname(absolutePath), { recursive: true });
  fs.writeFileSync(absolutePath, contents, "utf8");
}

function main() {
  const tag = resolveTag();
  const release = releaseForTag(tag);
  const assets = assetMap(release);
  const version = versionFromTag(tag);

  const metadata = {
    sourceRepo,
    selectedAt: new Date().toISOString(),
    selectionReason: "latest public release with successful public saga",
    tag,
    version,
    publishedAt: release.publishedAt,
    saga: {
      workflowName,
      conclusion: "success"
    },
    assets: {
      linuxX64: {
        name: "browserbox-linux-x64",
        url: assets.get("browserbox-linux-x64").url,
        sha256: sha256Digest(assets.get("browserbox-linux-x64"))
      },
      macosArm64: {
        name: "browserbox-macos-arm64",
        url: assets.get("browserbox-macos-arm64").url,
        sha256: sha256Digest(assets.get("browserbox-macos-arm64"))
      },
      windowsX64: {
        name: "browserbox-win-x64.exe",
        url: assets.get("browserbox-win-x64.exe").url,
        sha256: sha256Digest(assets.get("browserbox-win-x64.exe"))
      },
      releaseManifest: {
        name: "release.manifest.json",
        url: assets.get("release.manifest.json").url,
        sha256: sha256Digest(assets.get("release.manifest.json"))
      },
      releaseManifestSig: {
        name: "release.manifest.json.sig",
        url: assets.get("release.manifest.json.sig").url,
        sha256: sha256Digest(assets.get("release.manifest.json.sig"))
      }
    }
  };

  writeFile("packages/release/current-release.json", renderCurrentRelease(metadata));
  writeFile("packages/homebrew/Casks/browserbox.rb", renderHomebrew(version, metadata.assets.macosArm64, metadata.assets));
  writeFile("packages/chocolatey/browserbox/browserbox.nuspec", renderChocolateyNuspec(version));
  writeFile("packages/chocolatey/browserbox/tools/chocolateyInstall.ps1", renderChocolateyInstall(tag, metadata.assets.windowsX64, metadata.assets));
  writeFile("packages/nix/default.nix", renderNix(version, metadata.assets));

  console.log(`Synced package surfaces to ${tag}.`);
}

main();
