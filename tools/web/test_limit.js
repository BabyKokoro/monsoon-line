// The frame limit of the start page, tried on several screens, with turns that come unevenly, and on slow computers.
const fs = require('fs'), path = require('path');
const page = fs.readFileSync(path.join(__dirname, '../../game/web/shell.html'), 'utf8');
const code = page.slice(page.indexOf('let most = 0'), page.indexOf('window.requestAnimationFrame = (draw)'));
const make = (n) => { const m = new Function(code + ';return { skip, set(v) { most = v; } }')(); m.set(n); return m; };
let seed = 7, bad = 0;
const random = () => (seed = seed * 16807 % 2147483647) / 2147483647 - 0.5;
function check(name, got, want) { if (Math.abs(got - want) > Math.max(1, want * 0.04)) { bad++; console.log('FAIL ' + name + ': ' + got.toFixed(1) + ', expected ' + want.toFixed(1)); } }
for (const uneven of [0.3, 2, 5]) for (const screen of [60, 59.94, 75, 120, 144]) for (const n of [30, 60, 120]) {
	const m = make(n); let drawn = 0;
	for (let k = 0; k < screen * 20; k++) if (!m.skip(1000 + k * 1000 / screen + random() * uneven)) drawn++;
	check(`limit ${n} on a ${screen} Hz screen, uneven by ${uneven} ms`, drawn / 20, Math.min(n, screen));
}
for (const cost of [12, 18, 24, 36]) for (const n of [0, 30, 60, 120]) {
	const m = make(n), turn = 1000 / 60; let drawn = 0, t = 1000;
	while (t < 21000) if (m.skip(t + random())) t += turn; else { drawn++; t = Math.ceil((t + cost) / turn - 1e-6) * turn; }
	const free = 60 / Math.ceil(cost / turn);
	check(`limit ${n} when a picture takes ${cost} ms`, drawn / 20, n ? Math.min(n, free) : free);
}
console.log(bad ? `${bad} CASES FAILED` : 'PASS the frame limit holds on every screen and never slows a slow computer');
process.exit(bad ? 1 : 0);
