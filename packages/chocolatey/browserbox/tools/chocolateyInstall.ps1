$ErrorActionPreference = 'Stop'

$packageName = 'browserbox'
$toolsDir = Split-Path -Parent $MyInvocation.MyCommand.Definition
$binaryPath = Join-Path $toolsDir 'browserbox.exe'
$packageParameters = Get-PackageParameters
$hostname = $packageParameters['Hostname']
$email = $packageParameters['Email']
$requireFullInstall = $env:BROWSERBOX_REQUIRE_FULL_INSTALL

$packageArgs = @{
  packageName    = $packageName
  fileFullPath   = $binaryPath
  url            = 'https://github.com/BrowserBox/BrowserBox/releases/download/v16.2.8/browserbox-win-x64.exe'
  checksum       = 'db977279f27f2aab61a2635b05ae5de85a0226bb7b7f9e4ca65f7705ff8c9768'
  checksumType   = 'sha256'
  softwareName   = 'BrowserBox*'
}

Get-ChocolateyWebFile @packageArgs | Out-Null

if (-not (Test-Path $binaryPath)) {
  throw 'BrowserBox download completed without a local executable.'
}

Write-Host 'BrowserBox binary installed to Chocolatey tools path.'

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
