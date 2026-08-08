#!/usr/bin/env bash

tb336fu_reference_dir() {
  local tree="$1"
  local default_dir="$tree/stock_reference"
  local reference_dir="${TB336FU_REFERENCE_DIR:-$default_dir}"

  if [[ ! -d "$reference_dir" ]]; then
    echo "Missing TB336FU reference artifact directory: $reference_dir" >&2
    echo "Set TB336FU_REFERENCE_DIR to a directory containing stock_reference files." >&2
    return 1
  fi

  (cd "$reference_dir" && pwd)
}

tb336fu_require_reference_file() {
  local reference_dir="$1"
  local relative_path="$2"
  local full_path="$reference_dir/$relative_path"

  if [[ ! -f "$full_path" ]]; then
    echo "Missing TB336FU reference artifact: $full_path" >&2
    echo "Use the matching reference artifact bundle, or set TB336FU_REFERENCE_DIR." >&2
    return 1
  fi
}
