#!/usr/bin/env bash
set -euo pipefail

root_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
release_json="${root_dir}/packages/release/current-release.json"
dist_dir="${root_dir}/dist"
linux_dir="${dist_dir}/linux"
package_dir="${dist_dir}/packages"

if ! command -v jq >/dev/null 2>&1; then
  echo "jq is required." >&2
  exit 1
fi

if ! command -v nfpm >/dev/null 2>&1; then
  echo "nfpm is required." >&2
  exit 1
fi

version="$(jq -r '.version' "$release_json")"
linux_url="$(jq -r '.assets.linuxX64.url' "$release_json")"
linux_sha="$(jq -r '.assets.linuxX64.sha256' "$release_json")"

rm -rf "$linux_dir" "$package_dir"
mkdir -p "$linux_dir" "$package_dir"

curl -fsSL "$linux_url" -o "${linux_dir}/browserbox"
chmod 0755 "${linux_dir}/browserbox"

actual_sha="$(sha256sum "${linux_dir}/browserbox" | awk '{print $1}')"
if [[ "$actual_sha" != "$linux_sha" ]]; then
  echo "Linux binary checksum mismatch: expected ${linux_sha}, got ${actual_sha}" >&2
  exit 1
fi

export VERSION="$version"
nfpm package --packager deb --config "${root_dir}/packages/linux/nfpm.yaml" --target "$package_dir"
nfpm package --packager rpm --config "${root_dir}/packages/linux/nfpm.yaml" --target "$package_dir"

echo "Built Linux packages:"
find "$package_dir" -maxdepth 1 -type f | sort

