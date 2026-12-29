'use strict';
// „Nauka offline”: explicit, resumable download of everything the app needs
// without the network. It runs in the page, not in the service worker, which
// browsers stop during a long download. Only files present in CacheStorage
// count as saved. The texts are in the app; this returns numbers.
(function () {
  const CACHE_NAME = 'geokuna-pwa-v1'; // the same as in sw.js
  const HEADERS = { 'x-geokuna-offline': '1' }; // sw.js lets these through
  const TYPES = { webp: 'image/webp', png: 'image/png', svg: 'image/svg+xml' };

  // The drawing engine flutter_bootstrap.js picks in this browser; the other
  // builds of it are never loaded.
  const chromium = typeof ImageDecoder !== 'undefined' &&
    typeof Intl.v8BreakIterator !== 'undefined' &&
    typeof Intl.Segmenter !== 'undefined';
  function needed(url) {
    if (url === 'sw.js') return false;
    if (!url.startsWith('canvaskit/')) return true;
    return url.startsWith(chromium ? 'canvaskit/chromium/' : 'canvaskit/canvaskit.');
  }

  const absolute = url => new URL(url, document.baseURI).href;
  const sum = list => list.reduce((total, file) => total + file.size, 0);
  const sleep = ms => new Promise(resolve => setTimeout(resolve, ms));

  let running = null, stopped = false, listener = null;

  async function json(cache, url) {
    const response = await fetch(url, { cache: 'no-cache', headers: HEADERS }).catch(() => null);
    const usable = response?.ok ? response : await cache.match(url);
    return usable ? usable.json() : null;
  }

  async function files(cache) {
    const manifest = await json(cache, 'precache_manifest.json');
    if (!manifest?.entries?.length) throw new Error('no manifest');
    return manifest.entries.filter(entry => needed(entry.url))
      .map(entry => ({ url: absolute(entry.url), size: entry.size }));
  }

  async function missingOf(cache, all) {
    const saved = new Set((await cache.keys()).map(request => request.url));
    return all.filter(file => !saved.has(file.url));
  }

  // One file with its progress. A busy server (GitHub Pages answers 429) or a
  // lost connection is retried with a growing pause.
  async function download(url, onBytes) {
    for (let attempt = 0; ; attempt++) {
      if (stopped) throw new Error('stopped');
      let got = 0, wait = 1500 * 2 ** attempt, tries = 5;
      try {
        const response = await fetch(url, { cache: 'no-cache', headers: HEADERS });
        if (response.ok) {
          const parts = [], reader = response.body.getReader();
          for (;;) {
            const { done, value } = await reader.read();
            if (done) break;
            if (stopped) { reader.cancel().catch(() => {}); throw new Error('stopped'); }
            parts.push(value);
            got += value.length;
            onBytes(value.length);
          }
          const type = response.headers.get('content-type') || '';
          return new Blob(parts, { type });
        }
        // The server is there and asks to slow down: worth more patience.
        if (response.status === 429 || response.status >= 500) tries = 8;
        wait = Math.max(wait, 1000 * (Number(response.headers.get('retry-after')) || 0));
      } catch (error) {
        if (error.message === 'stopped') throw error;
      }
      onBytes(-got);
      if (attempt + 1 >= tries) throw new Error('network');
      for (let left = Math.min(wait, 30000); left > 0 && !stopped; left -= 500) await sleep(500);
    }
  }

  const save = (cache, url, blob) => cache.put(url, new Response(blob, {
    headers: { 'content-type': blob.type, 'content-length': String(blob.size) },
  }));

  // Thousands of small files (tiles, flags) come in a few packs
  // (tools/build_offline_packs.py), the rest one by one.
  async function jobs(cache, pending) {
    const packs = (await json(cache, 'offline/index.json').catch(() => null))?.packs ?? [];
    const left = new Map(pending.map(file => [file.url, file]));
    const list = [];
    for (const pack of packs) {
      let offset = 0;
      const inside = [];
      for (const [url, size] of pack.files) {
        if (left.has(absolute(url))) inside.push({ url: absolute(url), offset, size });
        offset += size;
      }
      if (inside.length < 8) continue; // cheaper one by one
      inside.forEach(file => left.delete(file.url));
      list.push({
        size: sum(inside), bytes: pack.size,
        async run(onBytes) {
          const blob = await download(absolute(pack.url), onBytes);
          if (blob.size !== pack.size) throw new Error('network');
          for (let i = 0; i < inside.length; i += 24) {
            if (stopped) throw new Error('stopped');
            await Promise.all(inside.slice(i, i + 24).map(({ url, offset, size }) =>
              save(cache, url, blob.slice(offset, offset + size, TYPES[url.split('.').pop()] ?? ''))));
          }
        },
      });
    }
    for (const { url, size } of left.values()) {
      list.push({
        size, bytes: size,
        run: async onBytes => save(cache, url, await download(url, onBytes)),
      });
    }
    return list;
  }

  async function fill(cache, pending) {
    const list = await jobs(cache, pending);
    const total = list.reduce((bytes, job) => bytes + job.size, 0);
    let done = 0, reason = null, next = 0, shown = 0;
    const lock = await navigator.wakeLock?.request('screen').catch(() => null);
    const show = () => {
      const now = Date.now();
      if (now - shown < 150) return;
      shown = now;
      listener?.(Math.max(0, Math.min(done, total)), total);
    };
    async function worker() {
      while (next < list.length && !reason) {
        const job = list[next++];
        try {
          // A pack counts as much as the files still missing from it.
          await job.run(bytes => { done += bytes * job.size / job.bytes; show(); });
        } catch (error) {
          stopped = true; // the other workers end as well
          reason ??= error.message === 'stopped' ? 'stopped'
            : error.name === 'QuotaExceededError' ? 'space' : 'network';
        }
      }
    }
    listener?.(0, total);
    await Promise.all(Array.from({ length: 4 }, worker));
    lock?.release().catch(() => {});
    return reason;
  }

  async function materials(fetchMissing) {
    if (!navigator.serviceWorker) throw new Error('no service worker');
    const cache = await caches.open(CACHE_NAME);
    const all = await files(cache);
    let pending = await missingOf(cache, all), reason = null;
    if (fetchMissing && pending.length) {
      reason = await fill(cache, pending);
      pending = await missingOf(cache, all);
    }
    return JSON.stringify({ missing: sum(pending), size: sum(all), count: pending.length, reason });
  }

  // While a download runs, any call follows it: the card may have been closed.
  window.geoKunaMaterials = function (fetchMissing, progress) {
    if (running) {
      listener = progress;
      return running;
    }
    if (!fetchMissing) return materials(false);
    listener = progress;
    stopped = false;
    return running = materials(true).finally(() => { running = null; });
  };
  window.geoKunaMaterialsBusy = () => running !== null;
  window.geoKunaMaterialsStop = () => { stopped = true; };
})();
