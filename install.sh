#!/bin/bash
# Copyright (c) 2026 AD2L7ER. All rights reserved.
# SPDX-License-Identifier: LicenseRef-AD2L7ER-Proprietary
#
# Installs the newest version of AD2L7ER on this server, or updates the one that is there:
#
#   bash <(curl -fsSL https://github.com/AD2L7ER/panel/releases/latest/download/install.sh)
#
# What follows the command goes to the installer of the hub, such as -domain panel.example.com
set -euo pipefail

releases=https://github.com/AD2L7ER/panel/releases

fail() {
  echo "install.sh: $*" >&2
  exit 1
}

# get PLACE NAME fetches a file of a release.
get() {
  curl -fL --proto =https --connect-timeout 20 --speed-limit 1000 --speed-time 60 "${@:3}" -o "$folder/$2" "$releases/$1/$2"
}

# All of it is a function, so that nothing runs when only a part of this file has arrived.
main() {
  local program version want try
  case "$(uname -sm)" in
    'Linux x86_64') program=ad2l7er-linux-amd64 ;;
    'Linux aarch64') program=ad2l7er-linux-arm64 ;;
    *) fail "this works on Linux with an x86_64 or ARM64 processor, not on $(uname -sm)" ;;
  esac
  [ "$(id -u)" = 0 ] || command -v sudo > /dev/null || fail "this needs root: run su - first, then the same command again"
  folder=$(mktemp -d "${HOME:-/root}/ad2l7er.XXXXXX") # not /tmp, where some servers let nothing run
  trap 'rm -rf "$folder"' EXIT

  get latest/download manifest.json -sS --retry 5 || fail "the newest version was not found, see $releases"
  version=$(grep -oE '^\{"manifest":\{"version":"[^"]+' "$folder/manifest.json" | cut -d'"' -f6) || fail "the newest version was not understood"
  want=$(grep -oE "/$program\",\"size\":[0-9]+,\"sha256\":\"[0-9a-f]{64}" "$folder/manifest.json" | grep -oE '[0-9a-f]{64}$') ||
    fail "version $version has no $program"
  [ "$(df --output=avail -k "$folder" | tail -1)" -gt 200000 ] || fail "this needs 200 MB of free space in $(dirname "$folder")"
  echo "Downloading AD2L7ER $version"
  for try in 1 2 3 4 5 6 7 8 9 10; do # each goes on where the last one stopped
    get "download/v$version" "$program" -# -C - && break
    [ "$try" != 10 ] || fail "the download broke off, please start again"
    sleep 5
  done
  [ "$(sha256sum < "$folder/$program" | cut -c1-64)" = "$want" ] || fail "the file arrived damaged, please start again"

  chmod +x "$folder/$program"
  if [ "$(id -u)" = 0 ]; then
    "$folder/$program" install "$@"
  else
    sudo "$folder/$program" install "$@"
  fi
}

main "$@"
