#!/bin/bash
HELPERS_DIR="$(dirname "$(realpath "$0")")"
PDIR="$(dirname "$HELPERS_DIR")"
CONF="${CONF_FILE:-$PDIR/.conf}"
awk '/^\[NAME\]$/{f=1; next} /^\[END\]$/{f=0} f && NF' "$CONF" | tr -d '"'
