// The browser model must match data/ballistics.py. Usage: node test_range_parity.js < cases.json
const m=require('../tools/range/model.js'),C=JSON.parse(require('fs').readFileSync(0));let bad=0;const near=(a,b)=>Math.abs(a-b)<1e-9;
for(const c of C){const a=m.recoilStep(c.w,c.n);if(!near(a[0],c.path[0])||!near(a[1],c.path[1])||!near(m.spreadOf(c.w,c.st,c.ads,c.heat),c.spread)||!near(m.damageAt(c.w,c.d,c.head?'head':'body'),c.damage)||m.partAt(c.X,c.Y)!==c.part)bad++}
console.log((bad?'FAIL ':'PASS ')+`browser and reference models agree on ${C.length-bad} of ${C.length} cases`);process.exit(bad?1:0)
