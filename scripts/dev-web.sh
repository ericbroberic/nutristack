#!/usr/bin/env bash
# Builds the Flutter web bundle with dart2js (no DDC) and serves it locally.
# DDC (used by `flutter run -d web-server`) has compatibility issues with
# package:web 1.1.1 on Flutter 3.24.5; dart2js does not.
set -euo pipefail
cd "$(dirname "$0")/.."

FLUTTER="${HOME}/fvm/versions/3.24.5/bin/flutter"

echo "Building Flutter web (dart2js --profile)..."
"$FLUTTER" build web --profile

echo "Serving on http://localhost:8080 — open in browser"
cd build/web
python3 -m http.server 8080 --bind 0.0.0.0
