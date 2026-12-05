#!/usr/bin/env bash
set -euo pipefail

FLUTTER_DIR="${HOME}/.flutter-sdk"
if [ ! -x "${FLUTTER_DIR}/bin/flutter" ]; then
  echo "Installing Flutter SDK (stable) into ${FLUTTER_DIR}..."
  rm -rf "${FLUTTER_DIR}"
  git clone --depth 1 --branch stable https://github.com/flutter/flutter.git "${FLUTTER_DIR}"
fi

export PATH="${FLUTTER_DIR}/bin:${FLUTTER_DIR}/bin/cache/dart-sdk/bin:${PATH}"
export PUB_CACHE="${HOME}/.pub-cache"
export CI=true

flutter --version
flutter config --enable-web --no-analytics
flutter pub get
flutter build web --release --no-web-resources-cdn
