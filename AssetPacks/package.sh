#!/bin/sh
# Packages the five competency models into the enem-aes-models asset pack.
#
# Usage: sh AssetPacks/package.sh
# Output: AssetPacks/build/CompetencyModels.aar, for `xcrun ba-serve` or upload to App Store Connect.
#
# ba-package resolves the manifest's paths from the current directory, so it runs from the models' folder.
# The app finds each model at the same relative path, e.g. EnemEssayC1Classifier.mlpackage/Manifest.json.

set -eu

repo_root=$(cd "$(dirname "$0")/.." && pwd)
output="$repo_root/AssetPacks/build/CompetencyModels.aar"

mkdir -p "$(dirname "$output")"
# ba-package leaves an existing archive in place, so remove it to pick up manifest changes.
rm -f "$output"
cd "$repo_root/TCC/Models/CoreML"

xcrun ba-package "$repo_root/AssetPacks/Manifest.json" -o "$output"

echo "Wrote $output"
