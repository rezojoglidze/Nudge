#!/bin/zsh
# Renders every popover state, Settings pane, onboarding step, and the design-system gallery
# in light and dark mode. Usage: Scripts/snapshots.sh <output-directory>
set -euo pipefail
cd "${0:A:h}/.."

output="${1:?usage: Scripts/snapshots.sh <output-directory>}"
icon="$PWD/NudgeApp/Resources/Assets.xcassets/AppIcon.appiconset/Nudge-512.png"
xcrun swift run --package-path Tools/SnapshotRenderer SnapshotRenderer "$output" "$icon"
