#!/usr/bin/env bash
set -euo pipefail

source_dir="${1:?Usage: package-infrastructure.sh <source-directory> <destination-directory>}"
destination_dir="${2:?Usage: package-infrastructure.sh <source-directory> <destination-directory>}"

if [[ ! -d "$source_dir" ]]; then
  echo "Infrastructure source directory does not exist: $source_dir" >&2
  exit 1
fi

mkdir -p "$destination_dir"

rsync -av --progress \
  --exclude='/build/***' \
  --exclude='/.vscode/***' \
  --exclude='/.azdo/***' \
  --exclude='/.local/***' \
  --exclude='/docs/***' \
  --exclude='/.ps-rule/***' \
  --exclude='/.ps-docs/***' \
  --exclude='/.git/***' \
  --exclude='/.editorconfig' \
  --exclude='/.gitattributes' \
  --exclude='/.gitignore' \
  --exclude='/.prettierrc.json' \
  --exclude='/README.md' \
  --exclude='*.md' \
  "$source_dir/" "$destination_dir/"
