#!/usr/bin/env sh
# Post-build step for the web bundle.
#
# Builds made with --pwa-strategy=none register no service worker, so the app
# always loads the current files. This stub replaces any service worker left
# behind by an older build: it clears the cache, unregisters itself and reloads
# the open tabs once, so a stale bundle cannot survive a reload.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
WEB_DIR="$ROOT/build/web"

[ -d "$WEB_DIR" ] || { echo "no build in $WEB_DIR" >&2; exit 1; }

cat > "$WEB_DIR/flutter_service_worker.js" <<'JS'
self.addEventListener('install', () => self.skipWaiting());

self.addEventListener('activate', (event) => {
  event.waitUntil((async () => {
    const keys = await caches.keys();
    await Promise.all(keys.map((key) => caches.delete(key)));
    await self.registration.unregister();
    const clients = await self.clients.matchAll({ type: 'window' });
    await Promise.all(clients.map((client) => client.navigate(client.url)));
  })());
});
JS

printf '%s\n' "service worker stub written to $WEB_DIR"
