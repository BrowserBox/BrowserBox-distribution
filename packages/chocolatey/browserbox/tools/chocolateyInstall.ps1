$ErrorActionPreference = 'Stop'

$packageName = 'browserbox'
$toolsDir = Split-Path -Parent $MyInvocation.MyCommand.Definition
$binaryPath = Join-Path $toolsDir 'browserbox.exe'
$packageParameters = Get-PackageParameters
$hostname = $packageParameters['Hostname']
$email = $packageParameters['Email']
$requireFullInstall = $env:BROWSERBOX_REQUIRE_FULL_INSTALL
$manifestDir = Join-Path $env:ProgramData 'dosaygo\bbpro'
$userManifestDir = Join-Path $env:USERPROFILE '.config\dosaygo\bbpro'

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
  url            = 'https://github.com/BrowserBox/BrowserBox/releases/download/v16.2.8/browserbox-win-x64.exe'
  checksum       = 'db977279f27f2aab61a2635b05ae5de85a0226bb7b7f9e4ca65f7705ff8c9768'
  checksumType   = 'sha256'
  softwareName   = 'BrowserBox*'
}

Get-ChocolateyWebFile @packageArgs | Out-Null

$manifestArgs = @{
  PackageName  = $packageName
  FileFullPath = $manifestPath
  Url          = 'https://github.com/BrowserBox/BrowserBox/releases/download/v16.2.8/release.manifest.json'
  Checksum     = '8ac69bf625381f21f2097a91bf6e2d2ae7c2b6612577ba2c647c3b027326f595'
  ChecksumType = 'sha256'
}

$manifestSigArgs = @{
  PackageName  = $packageName
  FileFullPath = $manifestSigPath
  Url          = 'https://github.com/BrowserBox/BrowserBox/releases/download/v16.2.8/release.manifest.json.sig'
  Checksum     = '2bdd44c41c17def56f3b278127d4e56b3e6d22c52c77b5d1e1b219e631c25ad7'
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
