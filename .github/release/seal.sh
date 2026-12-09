#!/usr/bin/env bash
# Seals a folder for us: a gzipped tarball of its contents, encrypted with
# age to the public key in log-key.txt, written to <out-file>. For what a
# run keeps that must never be public, though this repository's artifacts
# and releases are: play's app bundle (it carries R8's mapping) and a
# release's symbols (R8's mapping and the Hermes source maps). Unlike the
# logs, these are needed later, so with no key this fails instead of
# dropping them.
#
# Usage: seal.sh <dir> <out-file>
set -euo pipefail
dir="${1:?usage: seal.sh <dir> <out-file>}"
out="${2:?usage: seal.sh <dir> <out-file>}"
here="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=age.sh
. "$here/age.sh"

[ -d "$dir" ] || { echo "nothing to seal: $dir is not a folder" >&2; exit 1; }
key="$(age_key)"
[ -n "$key" ] || { echo "log-key.txt holds no age public key: nothing can be sealed" >&2; exit 1; }
age="$(age_install)"

mkdir -p "$(dirname "$out")"
tar -czf - -C "$dir" . | "$age" --encrypt --recipient "$key" --output "$out"
echo "sealed: $(basename "$out")"
