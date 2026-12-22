#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
test_dir=$(mktemp -d "${TMPDIR:-/tmp}/oit-volume-monitoring.XXXXXX")
trap 'rm -rf "$test_dir"' EXIT
xcrun swiftc -swift-version 5 \
  OpenInTerminalFinderExtension/MountedVolumeMonitor.swift \
  Tests/VolumeMonitoring/main.swift -o "$test_dir/volume-monitoring-tests"
"$test_dir/volume-monitoring-tests"
