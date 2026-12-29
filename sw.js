'use strict';

const CACHE_NAME = 'geokuna-pwa-v1';
const APP_SHELL_URLS = [
  './',
  'index.html',
  'flutter_bootstrap.js',
  'manifest.json',
  'favicon.png',
  'version.json',
  'offline.js',
];

const NETWORK_FIRST_PATHS = new Set([
  '/',
  '/index.html',
  '/flutter_bootstrap.js',
  '/version.json',
  '/manifest.json',
  // Same name in every build (not content-hashed): cache-first would keep
  // an old database engine next to a new app after an update.
  '/flutter.js',
  '/offline.js',
  '/sqlite3.wasm',
  '/drift_worker.dart.js',
]);

// The engine flutter_bootstrap.js loads in this browser; see web/offline.js
// (its ImageDecoder is not visible in a service worker).
const CHROMIUM_ENGINE =
  typeof Intl.v8BreakIterator !== 'undefined' &&
  typeof Intl.Segmenter !== 'undefined';

function isCorePrecacheUrl(url) {
  if (url.startsWith('assets/assets/maps/')) return false;
  if (url.startsWith('assets/assets/flags/')) return false;
  if (url.startsWith('canvaskit/')) {
    return url.startsWith(CHROMIUM_ENGINE ? 'canvaskit/chromium/' : 'canvaskit/canvaskit.');
  }
  return true;
}

async function cacheBatch(cache, urls, concurrency = 6) {
  let index = 0;
  async function worker() {
    while (index < urls.length) {
      const url = urls[index++];
      try {
        const existing = await cache.match(url);
        if (existing) continue;
        const response = await fetch(url, { cache: 'no-cache' });
        if (response && response.ok) {
          await cache.put(url, response);
        }
      } catch (_) {
        // Ignore individual precache failures; runtime cache-first will retry.
      }
    }
  }
  const workers = Array.from({ length: Math.min(concurrency, urls.length) }, worker);
  await Promise.all(workers);
}

self.addEventListener('install', (event) => {
  self.skipWaiting();
  event.waitUntil(
    (async () => {
      const cache = await caches.open(CACHE_NAME);
      let coreUrls = [...APP_SHELL_URLS];

      try {
        const manifestRes = await fetch('precache_manifest.json', { cache: 'no-store' });
        if (manifestRes.ok) {
          const before = await cache.match('precache_manifest.json');
          const old = before ? await before.json().catch(() => null) : null;
          await cache.put('precache_manifest.json', manifestRes.clone());
          const manifest = await manifestRes.json();
          if (manifest && Array.isArray(manifest.entries)) {
            // Files that keep their name (the drawing engine): a changed one
            // would otherwise stay old next to a new app.
            const hashes = new Map((old?.entries ?? []).map((entry) => [entry.url, entry.hash]));
            for (const entry of manifest.entries) {
              if (!entry.urlHashed && hashes.has(entry.url) && hashes.get(entry.url) !== entry.hash) {
                await cache.delete(entry.url);
              }
            }
            const manifestUrls = manifest.entries
              .map((entry) => entry.url)
              .filter((url) => typeof url === 'string' && isCorePrecacheUrl(url));
            coreUrls = Array.from(new Set([...coreUrls, ...manifestUrls]));
          }
        }
      } catch (_) {
        // Fallback to app shell URLs if manifest fetch fails.
      }

      await cacheBatch(cache, coreUrls);
    })()
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    (async () => {
      const keys = await caches.keys();
      await Promise.all(
        keys
          .filter((key) => key.startsWith('geokuna-pwa-') && key !== CACHE_NAME)
          .map((key) => caches.delete(key))
      );

      try {
        const manifestRes = await fetch('precache_manifest.json', { cache: 'no-store' });
        if (manifestRes.ok) {
          const cache = await caches.open(CACHE_NAME);
          await cache.put('precache_manifest.json', manifestRes.clone());
          const manifest = await manifestRes.json();
          if (manifest && Array.isArray(manifest.entries)) {
            const validUrls = new Set(
              manifest.entries
                // Engines of other browsers, saved by versions before 0.13.
                .filter(({ url }) => !url.startsWith('canvaskit/') || isCorePrecacheUrl(url))
                .map((entry) => new URL(entry.url, self.registration.scope).href)
            );
            validUrls.add(new URL('precache_manifest.json', self.registration.scope).href);
            for (const shellUrl of APP_SHELL_URLS) {
              validUrls.add(new URL(shellUrl, self.registration.scope).href);
            }
            const cachedRequests = await cache.keys();
            await Promise.all(
              cachedRequests
                .filter((req) => !validUrls.has(req.url))
                .map((req) => cache.delete(req))
            );
          }
        }
      } catch (_) {
        // Keep existing cache intact when offline.
      }

      await self.clients.claim();
    })()
  );
});

async function networkFirst(request, fallbackUrl = null) {
  const cache = await caches.open(CACHE_NAME);
  try {
    const response = await fetch(request, { cache: 'no-cache' });
    if (response && response.ok) {
      cache.put(request, response.clone()).catch(() => {});
      return response;
    }
    // A busy server (429, 5xx) is no reason to fail when a copy is here.
    return (await cache.match(request)) ?? response;
  } catch (_) {
    const cached = await cache.match(request);
    if (cached) return cached;
    if (fallbackUrl) {
      const fallback = await cache.match(fallbackUrl);
      if (fallback) return fallback;
    }
    throw _;
  }
}

async function cacheFirst(request) {
  const cache = await caches.open(CACHE_NAME);
  const cached = await cache.match(request);
  if (cached) return cached;

  const response = await fetch(request);
  if (response && response.ok) {
    cache.put(request, response.clone()).catch(() => {});
  }
  return response;
}

self.addEventListener('fetch', (event) => {
  const { request } = event;
  if (request.method !== 'GET') return;

  const requestUrl = new URL(request.url);
  if (requestUrl.origin !== self.location.origin) return;

  const scopePath = new URL(self.registration.scope).pathname;
  const relativePath = requestUrl.pathname.startsWith(scopePath)
    ? '/' + requestUrl.pathname.slice(scopePath.length)
    : requestUrl.pathname;

  if (relativePath === '/precache_manifest.json' || relativePath === '/sw.js') {
    return;
  }
  // „Nauka offline” (web/offline.js) saves its files itself.
  if (request.headers.has('x-geokuna-offline')) return;

  if (request.mode === 'navigate') {
    event.respondWith(networkFirst(request, 'index.html'));
    return;
  }

  if (NETWORK_FIRST_PATHS.has(relativePath)) {
    event.respondWith(networkFirst(request));
    return;
  }

  event.respondWith(cacheFirst(request));
});
