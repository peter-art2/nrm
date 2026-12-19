// NRM Sola Gratia offline-first Service Worker template.
// Placeholders below are populated by scripts/build_sw.py after `flutter build web`.
const CACHE_NAME = "nrm-sola-gratia-d22bcf102fe4";
const PRECACHE_URLS = [
  "./",
  "./index.html",
  "./manifest.json",
  "./favicon.png",
  "./icons/apple-touch-icon.png",
  "./icons/Icon-192.png",
  "./icons/Icon-512.png",
  "./icons/Icon-maskable-192.png",
  "./icons/Icon-maskable-512.png",
  "./assets/AssetManifest.69d59b9d.bin",
  "./assets/AssetManifest.bin.082f3537.json",
  "./assets/FontManifest.90af065b.json",
  "./assets/NOTICES.c6731882",
  "./assets/assets/data/nrm_songs_clean.fc557223.json",
  "./assets/assets/fonts/PlusJakartaSans-Bold.71af7a0a.ttf",
  "./assets/assets/fonts/PlusJakartaSans-Medium.00ec3471.ttf",
  "./assets/assets/fonts/PlusJakartaSans-Regular.ca6ef907.ttf",
  "./assets/assets/fonts/PlusJakartaSans-SemiBold.bbaa1d21.ttf",
  "./assets/assets/images/logo_methodist_dark.f1fcbe96.png",
  "./assets/assets/images/logo_methodist_light.fa751597.png",
  "./assets/fonts/MaterialIcons-Regular.93ec9443.otf",
  "./assets/fonts/fallback/Roboto-Regular.79e85140.ttf",
  "./assets/shaders/ink_sparkle.2dca5ab9.frag",
  "./assets/shaders/stretch_effect.ab412f07.frag",
  "./canvaskit/canvaskit.js",
  "./canvaskit/canvaskit.wasm",
  "./canvaskit/chromium/canvaskit.js",
  "./canvaskit/chromium/canvaskit.wasm",
  "./canvaskit/skwasm.js",
  "./canvaskit/skwasm.wasm",
  "./canvaskit/skwasm_heavy.js",
  "./canvaskit/skwasm_heavy.wasm",
  "./canvaskit/webparagraph/canvaskit.js",
  "./canvaskit/webparagraph/canvaskit.wasm",
  "./canvaskit/wimp.js",
  "./canvaskit/wimp.wasm",
  "./flutter.js",
  "./flutter_bootstrap.js",
  "./main.dart.438b5638.js",
  "./version.json",
  "./canvaskit/canvaskit.js.symbols",
  "./canvaskit/chromium/canvaskit.js.symbols",
  "./canvaskit/skwasm.js.symbols",
  "./canvaskit/skwasm_heavy.js.symbols",
  "./canvaskit/webparagraph/canvaskit.js.symbols",
  "./canvaskit/wimp.js.symbols"
];

const NETWORK_FIRST_FILES = new Set([
  'index.html',
  'flutter_bootstrap.js',
  'sw.js',
  'manifest.json',
  'version.json',
]);

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches.open(CACHE_NAME).then((cache) => {
      const requests = PRECACHE_URLS.map((url) => new Request(url, { cache: 'reload' }));
      return cache.addAll(requests);
    }).then(() => self.skipWaiting())
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches.keys().then((keys) =>
      Promise.all(
        keys
          .filter((key) => key !== CACHE_NAME)
          .map((key) => caches.delete(key))
      )
    ).then(() => self.clients.claim())
  );
});

function isNetworkFirstRequest(request, url) {
  if (request.mode === 'navigate') return true;
  const scopePath = new URL(self.registration.scope).pathname;
  const relativePath = url.pathname.startsWith(scopePath)
    ? url.pathname.slice(scopePath.length)
    : url.pathname.replace(/^\/+/, '');
  if (relativePath === '' || relativePath.endsWith('/')) return true;
  return NETWORK_FIRST_FILES.has(relativePath);
}

self.addEventListener('fetch', (event) => {
  const { request } = event;
  if (request.method !== 'GET') return;

  const url = new URL(request.url);
  if (url.origin !== self.location.origin) return;

  if (isNetworkFirstRequest(request, url)) {
    event.respondWith(
      fetch(request)
        .then((response) => {
          if (response && response.ok && !url.pathname.endsWith('/sw.js')) {
            const copy = response.clone();
            caches.open(CACHE_NAME).then((cache) => cache.put(request, copy));
          }
          return response;
        })
        .catch(async () => {
          const cached = await caches.match(request);
          if (cached) return cached;
          if (request.mode === 'navigate') {
            return caches.match('./index.html');
          }
          return Response.error();
        })
    );
    return;
  }

  event.respondWith(
    caches.match(request).then((cached) => {
      if (cached) return cached;
      return fetch(request).then((response) => {
        if (response && response.ok) {
          const copy = response.clone();
          caches.open(CACHE_NAME).then((cache) => cache.put(request, copy));
        }
        return response;
      });
    })
  );
});
