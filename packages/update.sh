#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

if [[ $# -gt 1 || ( -n ${1:-} && $1 != nixpkgs ) ]]; then
    echo "Usage: just update-packages [nixpkgs]" >&2
    exit 2
fi

pins=packages/sources.json
sources=$(<"$pins")

# Each API filter selects the Linux x86_64 release as [version, url, checksum].
update() {
    local name=$1 api=$2 filter=$3
    local release version url checksum previous result hash
    if ! release=$(curl -fsSL --retry 2 --max-time 45 "$api" | jq -er "$filter | @tsv") || [[ -z $release ]]; then
        echo "$name: failed to get release metadata from $api" >&2
        exit 1
    fi
    IFS=$'\t' read -r version url checksum <<<"$release"
    if [[ ! $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ || ! $checksum =~ ^([a-f0-9]{32}|[a-f0-9]{64})$ ]]; then
        echo "$name: invalid version or checksum" >&2
        exit 1
    fi

    previous=$(jq -er --arg name "$name" '.[$name].version // "0"' <<<"$sources")
    if [[ $version == "$previous" ]]; then
        echo "$name: $version (unchanged)"
        return
    fi
    if ! jq -en --arg old "$previous" --arg new "$version" \
        'def parts: split(".") | map(tonumber); ($new | parts) > ($old | parts)' >/dev/null; then
        echo "$name: refusing downgrade $previous -> $version" >&2
        exit 1
    fi

    echo "$name: $previous -> $version"
    if [[ ${#checksum} == 64 ]]; then
        result=$(nix store prefetch-file --json --expected-hash "$checksum" "$url")
    else
        # Lark only publishes MD5. Check the download, but pin SHA-256 in Nix.
        result=$(nix store prefetch-file --json "$url")
        if [[ $(nix hash file --type md5 --base16 "$(jq -er .storePath <<<"$result")") != "$checksum" ]]; then
            echo "$name: checksum mismatch" >&2
            exit 1
        fi
    fi
    hash=$(jq -er .hash <<<"$result")
    sources=$(jq --arg name "$name" --arg version "$version" --arg url "$url" --arg hash "$hash" \
        '.[$name] = {version: $version, url: $url, hash: $hash}' <<<"$sources")
}

# Use the persistent build URL rather than a potentially signed download link.
update tern 'https://build.stencil.so/api/products/tern/latest/linux-x86_64?channel=stable' '
    .build.version as $v | .file |
    select(.url | startswith("/d/tern/") and endswith("/Tern-\($v)-linux-x86_64.tar.gz")) |
    select(.sha256 | length == 64) |
    [$v, ("https://build.stencil.so" + .url), .sha256]'

update lark 'https://www.larksuite.com/api/downloads' '
    .versions.Linux_deb_x64 |
    (.version_number | ltrimstr("Linux-x64-deb@V")) as $v |
    select(.download_link | test("^https://[a-z0-9-]+[.]larksuitecdn[.]com/") and endswith("/Lark-linux_x64-\($v).deb")) |
    [$v, .download_link, .hash]'

# Publish all pins together only after both downloads passed verification.
if [[ $sources != "$(<"$pins")" ]]; then
    tmp=$(mktemp "$pins.XXXXXX")
    trap 'rm -f "$tmp"' EXIT
    printf '%s\n' "$sources" > "$tmp"
    chmod 644 "$tmp"
    mv "$tmp" "$pins"
fi

if [[ ${1:-} == nixpkgs ]]; then
    nix flake update nixpkgs
fi
