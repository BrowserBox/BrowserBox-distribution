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
manifest_url="$(jq -r '.assets.releaseManifest.url' "$release_json")"
manifest_sha="$(jq -r '.assets.releaseManifest.sha256' "$release_json")"
manifest_sig_url="$(jq -r '.assets.releaseManifestSig.url' "$release_json")"
manifest_sig_sha="$(jq -r '.assets.releaseManifestSig.sha256' "$release_json")"

rm -rf "$linux_dir" "$package_dir"
mkdir -p "$linux_dir" "$package_dir"

curl -fsSL "$linux_url" -o "${linux_dir}/browserbox"
chmod 0755 "${linux_dir}/browserbox"
curl -fsSL "$manifest_url" -o "${linux_dir}/release.manifest.json"
curl -fsSL "$manifest_sig_url" -o "${linux_dir}/release.manifest.json.sig"
chmod 0644 "${linux_dir}/release.manifest.json" "${linux_dir}/release.manifest.json.sig"

actual_sha="$(sha256sum "${linux_dir}/browserbox" | awk '{print $1}')"
if [[ "$actual_sha" != "$linux_sha" ]]; then
  echo "Linux binary checksum mismatch: expected ${linux_sha}, got ${actual_sha}" >&2
  exit 1
fi

actual_manifest_sha="$(sha256sum "${linux_dir}/release.manifest.json" | awk '{print $1}')"
if [[ "$actual_manifest_sha" != "$manifest_sha" ]]; then
  echo "Release manifest checksum mismatch: expected ${manifest_sha}, got ${actual_manifest_sha}" >&2
  exit 1
fi

actual_manifest_sig_sha="$(sha256sum "${linux_dir}/release.manifest.json.sig" | awk '{print $1}')"
if [[ "$actual_manifest_sig_sha" != "$manifest_sig_sha" ]]; then
  echo "Release manifest signature checksum mismatch: expected ${manifest_sig_sha}, got ${actual_manifest_sig_sha}" >&2
  exit 1
fi

export VERSION="$version"
nfpm package --packager deb --config "${root_dir}/packages/linux/nfpm.yaml" --target "$package_dir"
nfpm package --packager rpm --config "${root_dir}/packages/linux/nfpm.yaml" --target "$package_dir"

echo "Built Linux packages:"
find "$package_dir" -maxdepth 1 -type f | sort
