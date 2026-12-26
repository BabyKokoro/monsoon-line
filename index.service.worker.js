// Keeps the whole game on the device, so it opens without a connection after the first visit.
const VERSION = 'ac3907329c3c';
const CACHE = 'monsoon-line-' + VERSION;
const FILES = ["index.144x144.png", "index.180x180.png", "index.512x512.png", "index.apple-touch-icon.png", "index.audio.position.worklet.js", "index.audio.worklet.js", "index.html", "index.icon.png", "index.js", "index.manifest.json", "index.pck.gz", "index.png", "index.wasm.gz", "load_logo.svg", "load_picture.jpg", "load_strong.woff2", "load_text.woff2", "load_title.woff2"];

self.addEventListener('install', (event) => {
	event.waitUntil(caches.open(CACHE).then((cache) => cache.addAll(FILES.map((f) => new Request(f, { cache: 'reload' })))));
});

self.addEventListener('activate', (event) => {
	event.waitUntil(caches.keys()
		.then((keys) => Promise.all(keys.filter((k) => k.startsWith('monsoon-line-') && k !== CACHE).map((k) => caches.delete(k))))
		.then(() => self.clients.claim()));
});

self.addEventListener('fetch', (event) => {
	const url = new URL(event.request.url);
	if (event.request.method !== 'GET' || url.origin !== self.location.origin) return;
	// Every page address inside the game opens the same start page.
	const wanted = event.request.mode === 'navigate' ? new URL('index.html', self.registration.scope).href : url.origin + url.pathname;
	event.respondWith(caches.open(CACHE).then((cache) => cache.match(wanted)).then((hit) => hit || fetch(event.request)));
});

self.addEventListener('message', (event) => {
	if (event.data === 'update' || event.data === 'claim') self.skipWaiting();
});
