#!/bin/bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

usage() {
  cat <<'EOF'
Usage: ./update.sh [--git [REF]] [--release] [--model NAME] [--model-list]

  --release      Build from the newest release archive.
  --git [REF]    Build from the git repository. REF is a branch, tag or
                 commit; default main.
  --model NAME   Compile only the named model architecture(s), such as
                 qwen4exp or qwen4exp,deepseek41. Use "all" for every model,
                 which is the default. Only git builds compile models.
                 Stored as BASALT_MODELS in .env.
  --model-list   Print the models a git build can include, then exit.

Without an argument, the source recorded in .env is used.
EOF
}

# The architecture ids Basalt can build, from its cmake/models.cmake.
available_models="all qwen4exp deepseek41 qwen35 qwen35moe hy4flash inkling2 ernie55 gemma4 glm5next"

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
models=""
model_list=false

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
    --model)
      if [[ $# -lt 2 || -z "$2" || "$2" == -* ]]; then
        echo "--model needs a model name, such as qwen4exp" >&2
        exit 1
      fi
      # CMake expects a semicolon list; accept commas from the command line.
      models="${2//,/;}"
      shift
      ;;
    --model-list)
      model_list=true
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

if $model_list; then
  echo "Models a git build can include (--model):"
  for model in $available_models; do
    if [[ "$model" == all ]]; then
      echo "  all          every model (default)"
    else
      echo "  $model"
    fi
  done
  exit 0
fi

# setup.sh writes this file on a full setup; update.sh can run before that.
[[ -f .env ]] || cp .env.example .env

if [[ -z "$source_kind" ]]; then
  if [[ "$(env_value BASALT_DOCKERFILE)" == "Dockerfile.git" ]]; then
    source_kind=git
  else
    source_kind=release
  fi
fi

if [[ -n "$models" && "$source_kind" != git ]]; then
  echo "--model only applies to git builds; add --git." >&2
  exit 1
fi

if [[ "$source_kind" == git ]]; then
  ref="${ref:-${BASALT_GIT_REF:-}}"
  ref="${ref:-$(env_value BASALT_GIT_REF)}"
  ref="${ref:-main}"
  set_env_value BASALT_DOCKERFILE Dockerfile.git
  set_env_value BASALT_GIT_REF "$ref"
  if [[ -n "$models" ]]; then
    set_env_value BASALT_MODELS "$models"
  fi
  echo "Building Basalt from git ($ref)"
  resolved_models="${models:-$(env_value BASALT_MODELS)}"
  echo "Compiling models: ${resolved_models:-all}"
else
  set_env_value BASALT_DOCKERFILE Dockerfile
  echo "Building Basalt from the newest release"
fi

# --no-cache makes the build resolve the newest release or git commit again
# instead of reusing the layer from the previous build.
docker compose build --pull --no-cache
