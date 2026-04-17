# Package Manager Notes

## Homebrew

Homebrew is a cask surface here, not `homebrew/core`. The cask installs the BrowserBox binary and prints the required `--full-install` step.

It does not try to run privileged machine setup inside the cask transaction.

## Chocolatey

Chocolatey supports package parameters. The scaffold accepts:

- `/Hostname:<value>`
- `/Email:<value>`

When both are present, the installer runs:

```powershell
browserbox.exe --full-install <hostname> <email>
```

Otherwise it installs the binary and prints the next-step command.

## Debian / RPM

The Linux packages install the standalone binary and use a conservative `postinstall` script:

- if `BROWSERBOX_HOSTNAME` and `BROWSERBOX_EMAIL` are set, it runs `browserbox --full-install`
- otherwise it prints the exact follow-up command

This avoids turning `apt` and `dnf` transactions into implicit interactive provisioning.

## Nix

The Nix surface packages the public Linux binary as unfree, redistributable software.

It installs the binary only. Operators still run:

```bash
browserbox --full-install <hostname> <email>
```

