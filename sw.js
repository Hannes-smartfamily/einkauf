// Einkauf – Service Worker
// Strategie "Netz zuerst": Ist das iPhone online, kommt immer die neueste Version
// von GitHub (= Updates sind automatisch da). Offline wird die letzte Version gezeigt.
// Bei Änderungen an dieser Datei die Nummer erhöhen:
const CACHE = 'smartfamily-v2'; // 1.3.0 Redesign – neuer Name löscht den alten Cache beim Aktivieren

self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', (e) => {
  e.waitUntil((async () => {
    for (const k of await caches.keys()) if (k !== CACHE) await caches.delete(k);
    await self.clients.claim();
  })());
});
self.addEventListener('fetch', (e) => {
  const url = new URL(e.request.url);
  if (e.request.method !== 'GET' || url.origin !== location.origin) return; // Datenbank-Aufrufe nie cachen
  e.respondWith((async () => {
    try {
      const fresh = await fetch(e.request, { cache: 'no-store' });
      const c = await caches.open(CACHE); c.put(e.request, fresh.clone());
      return fresh;
    } catch (err) {
      return (await caches.match(e.request)) || (await caches.match('./')) || Response.error();
    }
  })());
});
