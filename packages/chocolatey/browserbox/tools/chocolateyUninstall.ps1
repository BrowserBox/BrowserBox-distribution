$ErrorActionPreference = 'Stop'

$toolsDir = Split-Path -Parent $MyInvocation.MyCommand.Definition
$binaryPath = Join-Path $toolsDir 'browserbox.exe'

if (Test-Path $binaryPath) {
  Remove-Item -Path $binaryPath -Force
}

