# shellcheck shell=bash
# age for the release jobs, sourced by seal-logs.sh and seal.sh (not run on
# its own). Everything we seal is encrypted to the one public key in
# log-key.txt, so only we can open it (./manage release logs, and the app's
# release scripts for a bundle or symbols).
#
#   age_key       prints log-key.txt's age1... key line, or nothing
#   age_install   downloads the pinned age release for this runner, checks
#                 its SHA-256 and prints its binary's path; returns 1 on a
#                 runner with no age build
AGE_VERSION=v1.3.2
declare -A AGE_SHA256=(
  [amd64]=cbe24006683f8eb669266162894b9a522a1af52f2665fbc63a4bb032ed26ac10
  [arm64]=6b8dc4333c53a5a57c9e5834e3a48f92605d7154014cd07269ff3327db5d37f4
)
AGE_HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

age_key() {
  grep -E '^age1[0-9a-z]+$' "$AGE_HERE/log-key.txt" | head -n 1 || true
}

age_install() {
  local arch tools tgz
  case "$(uname -m)" in
    x86_64) arch=amd64 ;;
    aarch64 | arm64) arch=arm64 ;;
    *) echo "no age build for $(uname -m)" >&2; return 1 ;;
  esac
  tools="$RUNNER_TEMP/age"
  tgz="$tools/age-$AGE_VERSION-linux-$arch.tar.gz"
  # Called as $(age_install), where errexit does not reach: each step
  # stops it by hand.
  mkdir -p "$tools" || return 1
  curl -fsSL --retry 3 -o "$tgz" "https://github.com/FiloSottile/age/releases/download/$AGE_VERSION/age-$AGE_VERSION-linux-$arch.tar.gz" || return 1
  echo "${AGE_SHA256[$arch]}  $tgz" | sha256sum --check --strict --quiet >&2 || return 1
  tar -xzf "$tgz" -C "$tools" || return 1
  echo "$tools/age/age"
}
