#!/usr/bin/env bash
#
# Builds a complete, buildable Flutter project from the sources in app/.
#
# The android/ and ios/ folders are generated, not written by hand, so they
# are not kept in this repository: a hundred files of Gradle and Xcode
# boilerplate would drown the parts that are actually ours. This script
# regenerates that shell and copies our sources over it, which also proves
# the app still builds against a clean platform scaffold.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${1:-$ROOT/.ci-shell}"

rm -rf "$OUT"
flutter create \
  --org com.dailyhisab \
  --project-name daily_hisab \
  --platforms=android,ios \
  "$OUT"

# Drop what the template generated: its main.dart and widget_test.dart
# refer to a MyApp that is not ours, and a stale test fails the build.
rm -rf "$OUT/lib" "$OUT/test"
cp -R "$ROOT/app/lib" "$OUT/"
cp -R "$ROOT/app/test" "$OUT/"
cp "$ROOT/app/pubspec.yaml" "$OUT/pubspec.yaml"
cp "$ROOT/app/analysis_options.yaml" "$OUT/analysis_options.yaml"

cd "$OUT"
flutter pub get
echo "assembled at $OUT"
