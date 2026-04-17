#!/usr/bin/env bash
set -euo pipefail

hostname="${BROWSERBOX_HOSTNAME:-}"
email="${BROWSERBOX_EMAIL:-}"
require_full_install="${BROWSERBOX_REQUIRE_FULL_INSTALL:-0}"

if [[ -n "$hostname" && -n "$email" ]]; then
  /usr/bin/browserbox --full-install "$hostname" "$email"
  exit 0
fi

if [[ "$require_full_install" != "0" && "${require_full_install,,}" != "false" ]]; then
  echo "BrowserBox package installed, but BROWSERBOX_HOSTNAME and BROWSERBOX_EMAIL were not provided." >&2
  exit 1
fi

cat >&2 <<'EOF'
BrowserBox binary installed.

Complete machine setup with:
  browserbox --full-install <hostname> <email>

Example:
  browserbox --full-install localhost you@example.com
EOF

