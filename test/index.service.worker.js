// Keeps the whole game on the device, so it opens without a connection after the first visit.
// It holds only the small files. The start page fetches the big ones itself, in pieces, so a new version is never held up by a long download.
const VERSION = '49b4e40547df';
const NAME = 'monsoon-line-test';   // monsoon-line, or monsoon-line-test for the trial version next to it
const CACHE = NAME + '-' + VERSION;
const STORE = NAME + '-files';   // the pieces of the big files, looked after by the start page
const FILES = ["index.144x144.png", "index.180x180.png", "index.512x512.png", "index.apple-touch-icon.png", "index.audio.position.worklet.js", "index.audio.worklet.js", "index.html", "index.icon.png", "index.js", "index.manifest.json", "index.png", "load_logo.svg", "load_picture.jpg", "load_strong.woff2", "load_text.woff2", "load_title.woff2"];

self.addEventListener('install', (event) => {
	event.waitUntil(caches.open(CACHE).then((cache) => cache.addAll(FILES.map((f) => new Request(f, { cache: 'reload' })))));
});

self.addEventListener('activate', (event) => {
	event.waitUntil(caches.keys()
		.then((keys) => Promise.all(keys.filter((k) => /^\w+$/.test(k.slice(NAME.length + 1)) && k.startsWith(NAME + '-') && k !== CACHE && k !== STORE).map((k) => caches.delete(k))))
		.then(() => self.clients.claim()));
});

self.addEventListener('fetch', (event) => {
	const url = new URL(event.request.url);
	// The trial version lives in a folder of the real game and looks after itself.
	if (NAME === 'monsoon-line' && url.pathname.startsWith(new URL('test/', self.registration.scope).pathname)) return;
	if (event.request.method !== 'GET' || url.origin !== self.location.origin) return;
	// Which version is newest is always asked from the server, and the pieces are saved by the page.
	if (/\/(version\.txt|piece-[0-9a-f]+\.bin)$/.test(url.pathname)) return;
	// Every page address inside the game opens the same start page.
	const wanted = event.request.mode === 'navigate' ? new URL('index.html', self.registration.scope).href : url.origin + url.pathname;
	event.respondWith(caches.open(CACHE).then((cache) => cache.match(wanted)).then((hit) => hit || fetch(event.request)));
});

self.addEventListener('message', (event) => {
	if (event.data === 'update' || event.data === 'claim') self.skipWaiting();
});
