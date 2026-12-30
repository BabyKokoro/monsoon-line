// Proves in Chrome that an update always arrives: on a device that is held by an older version, after a broken download, without a
// connection, and while the game is open. Uses build/web (sh tools/web/build.sh test) and plays GitHub Pages itself on port 8061.
// Usage: . tools/dev/env.sh; node tools/dev/browser/update.cjs [folder with an older trial build]
const cp = require('child_process'), fs = require('fs'), path = require('path'), http = require('http'), p = require('puppeteer-core');
const WORK = process.env.WORK || '/tmp/ml', NEW = path.resolve('build/web'), OLD = process.argv[2], SITE = WORK + '/update_site';
const U = 'http://localhost:8061/monsoon-line/test/?test', s = (t) => new Promise((r) => setTimeout(r, t));
let rate = 200, sent = 0, broken = false, server = null, bad = 0;
const open = new Set();
const start = () => new Promise((go) => {
	server = http.createServer(async (q, a) => {
		const f = SITE + '/' + decodeURIComponent(q.url.split('?')[0].replace('/monsoon-line/test/', '') || 'index.html');
		if (!fs.existsSync(f)) { a.writeHead(404); return a.end(); }
		const all = fs.readFileSync(f), type = { '.html': 'text/html', '.js': 'text/javascript', '.json': 'application/json', '.txt': 'text/plain' }[path.extname(f)] || 'application/octet-stream';
		a.writeHead(200, { 'Content-Type': type, 'Content-Length': all.length, 'Cache-Control': 'max-age=600' });
		for (let i = 0; i < all.length; i += 65536) {
			if (broken && all.length > 1e6 && i > all.length / 2) return a.destroy();
			if (a.destroyed) return;
			a.write(all.subarray(i, i + 65536)); sent += Math.min(65536, all.length - i);
			if (all.length > 1e6 && rate < 100) await s(65536 / rate / 1000);
		}
		a.end();
	});
	server.on('connection', (c) => { open.add(c); c.on('close', () => open.delete(c)); });
	server.listen(8061, go);
});
const stop = () => new Promise((go) => { for (const c of open) c.destroy(); server.close(go); });
const publish = (dir, change) => { fs.rmSync(SITE, { recursive: true, force: true }); fs.cpSync(dir, SITE, { recursive: true }); if (change) change(); };
const swap = (f, a, b) => fs.writeFileSync(SITE + '/' + f, fs.readFileSync(SITE + '/' + f, 'utf8').split(a).join(b));
const check = (what, ok) => { console.log((ok ? 'PASS ' : 'FAIL ') + what); if (!ok) bad++; };
(async () => {
	const version = fs.readFileSync(NEW + '/version.txt', 'utf8').trim(), later = 'f'.repeat(12);
	const b = await p.launch({ executablePath: cp.execSync('which google-chrome').toString().trim(), args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--autoplay-policy=no-user-gesture-required'] });
	const now = (g) => g.evaluate(() => ({ version: typeof VERSION === 'undefined' ? 'older' : VERSION, game: !!window.game, text: (document.querySelector('#what') || {}).textContent, newer: !!document.querySelector('#newer') && !document.querySelector('#newer').hidden, again: !!document.querySelector('#again') && !document.querySelector('#again').hidden })).catch(() => ({}));
	const until = async (g, right, most) => { const t = Date.now(); let n = await now(g); while (!right(n) && Date.now() - t < most) { await s(250); n = await now(g); } n.after = (Date.now() - t) / 1000; return n; };
	const page = async (c) => { const g = await c.newPage(); await g.goto(U); return g; };
	const running = (v) => (n) => n.game && n.version === v;
	await start();
	if (OLD) {
		const c = await b.createBrowserContext();
		publish(OLD, () => swap('index.service.worker.js', "VERSION = '", "VERSION = 'aa"));
		let g = await page(c); await until(g, (n) => n.game, 60000); await s(4000); await g.close();
		await g.close().catch(() => {});
		rate = 0.8; publish(OLD);   // the release whose download was broken off
		g = await page(c); await s(4000); await g.close();
		rate = 20; publish(NEW);
		// The old start page may still open the old game once. Meanwhile the new one arrives, so the second time is the latest.
		g = await page(c); let n = await until(g, running(version), 15000);
		if (!running(version)(n)) { await g.close(); g = await page(c); n = await until(g, running(version), 60000); }
		check(`a device that was held by an older version gets the new one by itself, at the latest the second time it is opened (${n.version}, ${n.after} s)`, running(version)(n));
		await c.close();
	}
	const c = await b.createBrowserContext(); rate = 200; publish(NEW);
	let g = await c.newPage(); await g.goto(U); await g.evaluate(() => Promise.all(['another-app-1', 'monsoon-line-0123456789ab'].map((k) => caches.open(k))));
	let n = await until(g, running(version), 60000); check(`first visit (${n.after} s)`, running(version)(n)); await s(1500);
	const first = sent; sent = 0; await g.reload(); n = await until(g, running(version), 60000);
	check(`the second visit takes nothing big from the net (${(first / 1e6).toFixed(0)} MB, then ${(sent / 1e6).toFixed(1)} MB)`, running(version)(n) && sent < 2e6);
	await stop(); await g.reload(); n = await until(g, running(version), 60000); check('it starts without a connection', running(version)(n));
	await start();
	// The next release: three pieces are new. Its download breaks.
	const page0 = fs.readFileSync(NEW + '/index.html', 'utf8'), names = [...page0.matchAll(/piece-[0-9a-f]+\.bin/g)].map((m) => m[0]).slice(0, 3);
	const next = () => { for (const f of ['index.html', 'index.service.worker.js', 'version.txt']) swap(f, version, later); names.forEach((f, i) => { fs.copyFileSync(NEW + '/' + f, `${SITE}/piece-${String(i).repeat(16)}.bin`); swap('index.html', f, `piece-${String(i).repeat(16)}.bin`); }); };
	publish(NEW, next);
	await g.evaluate(() => lookAgain()); n = await now(g); check('an open game says that there is a new version', n.newer && n.version === version);
	rate = 1.5; sent = 0; await g.reload(); n = await until(g, (m) => m.version === later && /of 24 MB/.test(m.text), 30000);
	check(`the new page comes first and tells how much is left: "${n.text}"`, n.version === later && /of 24 MB/.test(n.text));
	await s(1800); await g.close(); broken = true; g = await page(c); n = await until(g, (m) => m.again, 60000); check(`a download that keeps breaking says so: "${n.text}"`, n.again === true);
	broken = false; rate = 200; await g.click('#again'); n = await until(g, running(later), 60000); check('and goes on afterwards', running(later)(n));
	const keys = await g.evaluate(() => caches.keys()), kept = await g.evaluate(async () => (await (await caches.open(STORE)).keys()).length);
	check(`other apps and the real game keep their files, old versions are gone: ${keys} with ${kept} pieces`, keys.includes('another-app-1') && keys.includes('monsoon-line-0123456789ab') && keys.length === 4 && kept === new Set([...fs.readFileSync(SITE + '/index.html', 'utf8').matchAll(/piece-[0-9a-f]+\.bin/g)].map((m) => m[0])).size);
	await g.screenshot({ path: WORK + '/shots/update.png' });
	await b.close(); await stop(); console.log(bad ? 'UPDATE FAILED' : 'UPDATE OK'); process.exit(bad ? 1 : 0);
})().catch((e) => { console.log('ERR', e.stack); process.exit(1); });
