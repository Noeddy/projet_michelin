#!/usr/bin/env bash
set -euo pipefail

source_dir="$HOME/projects/projet_michelin"
pi="isip@raspi-ISIP"

if [[ ! -d "$source_dir" ]]; then
    echo "Source folder not found: $source_dir" >&2
    exit 1
fi

ssh "$pi" 'rm -rf -- "$HOME/projet_michelin"'
scp -r "$source_dir" "$pi:~/"

echo "Copy complete."
