// Keeps the whole game on the device, so it opens without a connection after the first visit.
const VERSION = '__VERSION__';
const NAME = '__NAME__';   // monsoon-line, or monsoon-line-test for the trial version next to it
const CACHE = NAME + '-' + VERSION;
const FILES = __FILES__;

self.addEventListener('install', (event) => {
	event.waitUntil(caches.open(CACHE).then((cache) => cache.addAll(FILES.map((f) => new Request(f, { cache: 'reload' })))));
});

self.addEventListener('activate', (event) => {
	event.waitUntil(caches.keys()
		.then((keys) => Promise.all(keys.filter((k) => /^\w+$/.test(k.slice(NAME.length + 1)) && k.startsWith(NAME + '-') && k !== CACHE).map((k) => caches.delete(k))))
		.then(() => self.clients.claim()));
});

self.addEventListener('fetch', (event) => {
	const url = new URL(event.request.url);
	// The trial version lives in a folder of the real game and looks after itself.
	if (NAME === 'monsoon-line' && url.pathname.startsWith(new URL('test/', self.registration.scope).pathname)) return;
	if (event.request.method !== 'GET' || url.origin !== self.location.origin) return;
	// Every page address inside the game opens the same start page.
	const wanted = event.request.mode === 'navigate' ? new URL('index.html', self.registration.scope).href : url.origin + url.pathname;
	event.respondWith(caches.open(CACHE).then((cache) => cache.match(wanted)).then((hit) => hit || fetch(event.request)));
});

self.addEventListener('message', (event) => {
	if (event.data === 'update' || event.data === 'claim') self.skipWaiting();
});
