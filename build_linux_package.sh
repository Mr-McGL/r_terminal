#!/usr/bin/env bash

set -euo pipefail

ENV_NAME="${ENV_NAME:-r-terminal-app}"
PACK_ENV_NAME="${PACK_ENV_NAME:-pack-tools}"

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_SPEC_FILE="$PROJECT_DIR/resources/conda_env/r-terminal-app-minimal.yml"
PACK_ENV_SPEC_FILE="$PROJECT_DIR/resources/conda_env/pack-tools.yml"
DIST_DIR="$PROJECT_DIR/dist"
PACKAGE_DIR="$DIST_DIR/r-terminal-app"
ENV_DIR="$PACKAGE_DIR/env"
ENV_ZIP="$DIST_DIR/env.zip"
PACKAGE_ZIP="$DIST_DIR/r-terminal-app-linux.zip"

TEMP_APP_ENV_CREATED=0
TEMP_PACK_ENV_CREATED=0
APP_ENV_REMOVE_MODE=""

cleanup() {
  local exit_code=$?

  if [[ "$TEMP_APP_ENV_CREATED" -eq 1 ]]; then
    echo
    echo "Removing temporary environment '$ENV_NAME'..."
    if [[ "$APP_ENV_REMOVE_MODE" == "prefix" ]]; then
      micromamba env remove -y -p "$SELECTED_ENV_PATH" >/dev/null 2>&1 || true
    else
      micromamba env remove -y -n "$ENV_NAME" >/dev/null 2>&1 || true
    fi
  fi

  if [[ "$TEMP_PACK_ENV_CREATED" -eq 1 ]]; then
    echo
    echo "Removing temporary environment '$PACK_ENV_NAME'..."
    micromamba env remove -y -n "$PACK_ENV_NAME" >/dev/null 2>&1 || true
  fi

  if [[ "$TEMP_APP_ENV_CREATED" -eq 1 || "$TEMP_PACK_ENV_CREATED" -eq 1 ]]; then
    echo
    echo "Cleaning micromamba cache..."
    micromamba clean --index-cache --tarballs --locks --yes >/dev/null 2>&1 || true
  fi

  trap - EXIT
  exit "$exit_code"
}

trap cleanup EXIT

env_exists() {
  local env_name="$1"
  micromamba env list | awk 'NR > 1 {print $1}' | grep -Fxq "$env_name"
}

resolve_named_env_path() {
  local env_name="$1"
  local mamba_root_local="$2"
  local candidates_local=(
    "$mamba_root_local/envs/$env_name"
    "$HOME/micromamba/envs/$env_name"
    "$HOME/.local/share/mamba/envs/$env_name"
    "$HOME/.conda/envs/$env_name"
  )

  for candidate in "${candidates_local[@]}"; do
    if [[ -d "$candidate" ]]; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done

  return 1
}

for command in micromamba unzip zip; do
  if ! command -v "$command" >/dev/null 2>&1; then
    echo "Required command not found: $command" >&2
    exit 1
  fi
done

if [[ -n "${ENV_PATH:-}" ]]; then
  SELECTED_ENV_PATH="$ENV_PATH"
else
  mamba_root="${MAMBA_ROOT_PREFIX:-$HOME/micromamba}"
  SELECTED_ENV_PATH="$(resolve_named_env_path "$ENV_NAME" "$mamba_root" || true)"
fi

if [[ -z "$SELECTED_ENV_PATH" || ! -d "$SELECTED_ENV_PATH" ]]; then
  if [[ ! -f "$ENV_SPEC_FILE" ]]; then
    echo "Environment file not found: $ENV_SPEC_FILE" >&2
    exit 1
  fi

  echo "Environment '$ENV_NAME' not found. Creating it from $ENV_SPEC_FILE..."

  if [[ -n "${ENV_PATH:-}" ]]; then
    micromamba env create -y -p "$ENV_PATH" -f "$ENV_SPEC_FILE"
    SELECTED_ENV_PATH="$ENV_PATH"
    APP_ENV_REMOVE_MODE="prefix"
  else
    micromamba env create -y -n "$ENV_NAME" -f "$ENV_SPEC_FILE"
    mamba_root="${MAMBA_ROOT_PREFIX:-$HOME/micromamba}"
    SELECTED_ENV_PATH="$(resolve_named_env_path "$ENV_NAME" "$mamba_root" || true)"
    APP_ENV_REMOVE_MODE="name"
  fi

  if [[ -z "$SELECTED_ENV_PATH" || ! -d "$SELECTED_ENV_PATH" ]]; then
    echo "Could not resolve created environment path for '$ENV_NAME'." >&2
    exit 1
  fi

  TEMP_APP_ENV_CREATED=1
fi

if ! env_exists "$PACK_ENV_NAME"; then
  if [[ ! -f "$PACK_ENV_SPEC_FILE" ]]; then
    echo "Environment file not found: $PACK_ENV_SPEC_FILE" >&2
    exit 1
  fi

  echo "Environment '$PACK_ENV_NAME' not found. Creating it from $PACK_ENV_SPEC_FILE..."
  micromamba env create -y -n "$PACK_ENV_NAME" -f "$PACK_ENV_SPEC_FILE"
  TEMP_PACK_ENV_CREATED=1
fi

echo "Project directory: $PROJECT_DIR"
echo "Environment path: $SELECTED_ENV_PATH"

rm -rf "$DIST_DIR"
mkdir -p "$PACKAGE_DIR"

echo
echo "Packing environment..."

micromamba run -n "$PACK_ENV_NAME" conda-pack \
  --zip-symlinks \
  -p "$SELECTED_ENV_PATH" \
  -o "$ENV_ZIP"

echo
echo "Extracting environment..."

unzip -q -o "$ENV_ZIP" -d "$ENV_DIR"

echo
echo "Copying launcher..."

cp -f "$PROJECT_DIR/resources/scripts/run_r_console.sh_" "$PACKAGE_DIR/run_r_console.sh"
chmod +x "$PACKAGE_DIR/run_r_console.sh"

echo
echo "Creating final ZIP..."

rm -f "$PACKAGE_ZIP"
(
  cd "$PACKAGE_DIR"
  zip -qry "$PACKAGE_ZIP" .
)

echo
echo "Package created:"
echo "$PACKAGE_ZIP"