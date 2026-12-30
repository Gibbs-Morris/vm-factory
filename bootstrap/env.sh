#!/usr/bin/env bash
# Source from Bash in the checkout to use the pinned tools.
tools_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/.tools"
export PATH="$tools_dir/installed/bin:$tools_dir/installed/venv/bin:$PATH"
export XDG_CACHE_HOME="$tools_dir/cache" XDG_CONFIG_HOME="$tools_dir/config" XDG_DATA_HOME="$tools_dir/data"
export POWERSHELL_TELEMETRY_OPTOUT=1 CHECKPOINT_DISABLE=1
unset tools_dir
