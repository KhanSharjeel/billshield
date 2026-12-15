#!/usr/bin/env bash
set -euo pipefail

if [[ -n "${SUPABASE_URL:-}" && -z "${SUPABASE_PUBLISHABLE_KEY:-}" ]] ||
   [[ -z "${SUPABASE_URL:-}" && -n "${SUPABASE_PUBLISHABLE_KEY:-}" ]]; then
  printf '%s\n' 'Set both SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY for cloud sync.' >&2
  exit 1
fi

flutter_version=3.47.1
flutter_sdk=".dart_tool/vercel-flutter-$flutter_version"
if [[ ! -x "$flutter_sdk/bin/flutter" ]]; then
  git clone --depth 1 --branch "$flutter_version" https://github.com/flutter/flutter.git "$flutter_sdk"
fi

"$flutter_sdk/bin/flutter" config --no-analytics
"$flutter_sdk/bin/flutter" build web --release --base-href /app/ --no-web-resources-cdn --no-wasm-dry-run \
  --dart-define="SUPABASE_URL=${SUPABASE_URL:-}" \
  --dart-define="SUPABASE_PUBLISHABLE_KEY=${SUPABASE_PUBLISHABLE_KEY:-}"

mkdir -p build/vercel/app
cp -R website/assets website/images website/public build/vercel/
cp website/*.html website/robots.txt website/sitemap.xml build/vercel/
cp -R build/web/. build/vercel/app/
