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
  --platforms=android,ios,web \
  "$OUT"

# Drop what the template generated: its main.dart and widget_test.dart
# refer to a MyApp that is not ours, and a stale test fails the build.
rm -rf "$OUT/lib" "$OUT/test"
cp -R "$ROOT/app/lib" "$OUT/"
cp -R "$ROOT/app/fonts" "$OUT/"
cp -R "$ROOT/app/test" "$OUT/"
cp "$ROOT/app/pubspec.yaml" "$OUT/pubspec.yaml"
cp "$ROOT/app/analysis_options.yaml" "$OUT/analysis_options.yaml"

cd "$OUT"
flutter pub get

# SQLite compiled to WebAssembly, plus the worker that runs it. They are
# generated rather than committed so they always match the package version.
dart run sqflite_common_ffi_web:setup

# The template names the app after the project, so the browser tab and the
# iPhone home screen would both read "daily_hisab".
cp "$ROOT/app/web/manifest.json" web/manifest.json

# And the app's own mark, in place of the default Flutter logo. Drawn by
# tool/make_icons.py; committed, so this build needs no image library.
cp "$ROOT/app/web/favicon.png" web/favicon.png
cp "$ROOT/app/web/icons/"*.png web/icons/

# sed, not python: this also runs on Vercel's build image, where only the
# basics are guaranteed. The suffix keeps -i portable between BSD and GNU.
sed -i.bak \
  -e 's|<!-- \(<meta name="viewport"[^>]*>\) -->|\1|' \
  -e 's|<title>daily_hisab</title>|<title>Daily Hisab · দৈনিক হিসাব</title>|' \
  -e 's|content="daily_hisab"|content="Daily Hisab"|g' \
  -e 's|content="A new Flutter project."|content="Your daily expenses and income, kept on your own device."|' \
  -e 's|href="icons/Icon-192.png"|href="icons/apple-touch-icon.png"|' \
  -e 's|<meta name="apple-mobile-web-app-title" content="Daily Hisab">|&\
  <meta name="theme-color" media="(prefers-color-scheme: light)" content="#F2F3F7">\
  <meta name="theme-color" media="(prefers-color-scheme: dark)" content="#0A0B0D">\
  <style>html,body{margin:0;padding:0;background:#0A0B0D;overscroll-behavior:none}@media(prefers-color-scheme:light){html,body{background:#F2F3F7}}</style>|' \
  web/index.html
rm -f web/index.html.bak

echo "assembled at $OUT"
