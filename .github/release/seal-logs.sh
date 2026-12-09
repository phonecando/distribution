#!/usr/bin/env bash
# Seals a release job's logs (step.sh's) for us: one tarball, encrypted with
# age to the public key in log-key.txt, into <out-dir>, and the plain logs
# deleted. Only the key's owner can read them; the job uploads the sealed
# file as an artifact kept 7 days. With no key in log-key.txt yet the logs
# are deleted unread: they are never uploaded in the clear.
#
# Usage: seal-logs.sh <out-dir>
# Env: RELEASE_LOGS (default $RUNNER_TEMP/release-logs), RELEASE_JOB.
set -euo pipefail
out="${1:?usage: seal-logs.sh <out-dir>}"
here="$(cd "$(dirname "$0")" && pwd)"
logs="${RELEASE_LOGS:-$RUNNER_TEMP/release-logs}"
# shellcheck source=age.sh
. "$here/age.sh"

if [ ! -d "$logs" ]; then
  echo "no logs to seal"
  exit 0
fi
key="$(age_key)"
if [ -z "$key" ]; then
  rm -rf "$logs"
  echo "log-key.txt holds no age public key yet: the logs were deleted, not kept"
  exit 0
fi
age="$(age_install)" || { rm -rf "$logs"; exit 1; }

mkdir -p "$out"
sealed="$out/${RELEASE_JOB:-release}-logs.tar.gz.age"
tar -czf - -C "$logs" . | "$age" --encrypt --recipient "$key" --output "$sealed"
rm -rf "$logs"
echo "logs sealed: $(basename "$sealed")"
