#!/bin/zsh
# Runs every package's Swift Testing suite with the Xcode toolchain.
set -euo pipefail
cd "${0:A:h}/.."

packages=(NudgeCore NudgeServices NudgeDesignSystem MenuBarFeature SettingsFeature OnboardingFeature)
for package in $packages; do
    print -P "%B▸ $package%b"
    xcrun swift test --package-path "Packages/$package"
done
