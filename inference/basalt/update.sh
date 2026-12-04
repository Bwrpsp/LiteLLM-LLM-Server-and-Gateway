#!/bin/bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

usage() {
  cat <<'EOF'
Usage: ./update.sh [--git [REF]] [--release]

  --release      Build from the newest release archive.
  --git [REF]    Build from the git repository. REF is a branch, tag or
                 commit; default main.

Without an argument, the source recorded in .env is used.
EOF
}

env_value() {
  awk -F= -v key="$1" '$1 == key { sub(/^[^=]*=/, ""); print; exit }' .env 2>/dev/null || true
}

set_env_value() {
  local key="$1" value="$2" tmp
  tmp="$(mktemp)"
  awk -v key="$key" -v value="$value" '
    index($0, key "=") == 1 { print key "=" value; found = 1; next }
    { print }
    END { if (!found) print key "=" value }
  ' .env > "$tmp"
  cat "$tmp" > .env
  rm -f "$tmp"
}

source_kind=""
ref=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --git)
      source_kind=git
      if [[ $# -gt 1 && "$2" != -* ]]; then
        ref="$2"
        shift
      fi
      ;;
    --release)
      source_kind=release
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
  shift
done

# setup.sh writes this file on a full setup; update.sh can run before that.
[[ -f .env ]] || cp .env.example .env

if [[ -z "$source_kind" ]]; then
  if [[ "$(env_value BASALT_DOCKERFILE)" == "Dockerfile.git" ]]; then
    source_kind=git
  else
    source_kind=release
  fi
fi

if [[ "$source_kind" == git ]]; then
  ref="${ref:-${BASALT_GIT_REF:-}}"
  ref="${ref:-$(env_value BASALT_GIT_REF)}"
  ref="${ref:-main}"
  set_env_value BASALT_DOCKERFILE Dockerfile.git
  set_env_value BASALT_GIT_REF "$ref"
  echo "Building Basalt from git ($ref)"
else
  set_env_value BASALT_DOCKERFILE Dockerfile
  echo "Building Basalt from the newest release"
fi

# --no-cache makes the build resolve the newest release or git commit again
# instead of reusing the layer from the previous build.
docker compose build --pull --no-cache
