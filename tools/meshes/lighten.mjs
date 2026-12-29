// Takes triangles out of a model where they cannot be seen. Points that stay keep their place, picture coordinates, normal and
// bones, so the pictures of the model still fit and nothing has to be baked again. Edges between two islands of the picture stay closed.
// Usage: node tools/meshes/lighten.mjs <in.glb> <out.glb> <triangles> [largest error in millimetres] [seen.bin from seen.py]
// Always start from the full model (straight from the exporter): a light one that is made lighter again gets worse.
import { createRequire } from 'module';
import { readFileSync } from 'fs';
const need = createRequire((process.env.NODE_PATH || '/tmp/ml/node_modules') + '/');
const { NodeIO } = await import(need.resolve('@gltf-transform/core'));
const { MeshoptSimplifier: S } = await import(need.resolve('meshoptimizer'));
const [from, to, want, most = '1.0', seen] = process.argv.slice(2);
const io = new NodeIO(), doc = await io.read(from);
await S.ready;
const prims = doc.getRoot().listMeshes().flatMap((m) => m.listPrimitives().map((p) => [m, p]));
const count = (p) => p.getIndices().getCount() / 3;
// What nobody can ever see goes first. That changes no picture at all.
const full = prims.reduce((n, [, p]) => n + count(p), 0);
if (full <= +want) { console.log(`KEPT ${from}: ${full} triangles already`); process.exit(0); }
if (seen === 'check') process.exit(1);
if (seen) {
	const keep = readFileSync(seen);
	if (keep.length !== full) throw new Error('seen.bin belongs to another model');
	let k = 0;
	for (const [, p] of prims) {
		const was = p.getIndices().getArray();
		p.getIndices().setArray(was.filter((_, i) => keep[k + Math.floor(i / 3)]));
		k += was.length / 3;
	}
}
const all = prims.reduce((n, [, p]) => n + count(p), 0);
let after = 0, worst = 0;
for (const [mesh, p] of prims) {
	const at = p.getAttribute('POSITION'), n = at.getCount(), pos = new Float32Array(at.getArray());
	const nor = p.getAttribute('NORMAL').getArray(), uv = p.getAttribute('TEXCOORD_0').getArray();
	// Points that hang on different bones are not merged either, or cloth would poke through cloth when the arm bends.
	const joints = p.getAttribute('JOINTS_0'), hold = p.getAttribute('WEIGHTS_0'), bones = joints ? doc.getRoot().listSkins()[0].listJoints().map((b) => b.getName().replace(/_[lr]$/, '')) : [];
	const kinds = [...new Set(bones)], wide = 5 + kinds.length, extra = new Float32Array(n * wide), j4 = [], w4 = [];
	for (let i = 0; i < n; i++) {
		extra.set([nor[i * 3], nor[i * 3 + 1], nor[i * 3 + 2], uv[i * 2], uv[i * 2 + 1]], i * wide);
		if (joints) { joints.getElement(i, j4); hold.getElement(i, w4); j4.forEach((b, e) => { extra[i * wide + 5 + kinds.indexOf(bones[b])] += w4[e]; }); }
	}
	const goal = (count(p) < 300 ? count(p) : Math.floor(count(p) * +want / all)) * 3;   // small pieces have nothing to give
	const [index, error] = S.simplifyWithAttributes(new Uint32Array(p.getIndices().getArray()), pos, 3, extra, wide, [0.004, 0.004, 0.004, 0.02, 0.02, ...kinds.map(() => 0.02)], null, goal, +most / 1000, ['ErrorAbsolute', 'Prune']);
	const [map, used] = S.compactMesh(index);
	for (const name of p.listSemantics()) {
		const a = p.getAttribute(name), k = a.getElementSize(), old = a.getArray(), now = new old.constructor(used * k);
		for (let i = 0; i < n; i++) if (map[i] !== 0xffffffff) for (let e = 0; e < k; e++) now[map[i] * k + e] = old[i * k + e];
		a.setArray(now);
	}
	p.getIndices().setArray(used < 65536 ? new Uint16Array(index) : index);
	after += index.length / 3; worst = Math.max(worst, error);
	console.log(`  ${mesh.getName()}: ${n} -> ${used} points, ${count(p)} triangles, error ${(error * 1000).toFixed(2)} mm`);
}
await io.write(to, doc);
console.log(`OK ${to}: ${full} -> ${all} -> ${after} triangles`);
