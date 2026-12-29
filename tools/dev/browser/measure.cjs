// Starts the served trial build in Chrome and prints the time per picture and every error. First: sh tools/dev/serve.sh &
// Usage: . tools/dev/env.sh; node tools/dev/browser/measure.cjs        Without a graphics card the numbers are only good for comparing.
const cp=require('child_process'),p=require('puppeteer-core');(async()=>{
const b=await p.launch({executablePath:cp.execSync('which google-chrome').toString().trim(),args:['--no-sandbox','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist','--autoplay-policy=no-user-gesture-required'],headless:'new',protocolTimeout:120000});
const g=await b.newPage(),bad=[];await g.setViewport({width:1280,height:640});const s=t=>new Promise(r=>setTimeout(r,t)),t0=Date.now();
g.on('pageerror',e=>bad.push(e.message));g.on('console',m=>{if(/ERROR/.test(m.text()))bad.push(m.text().slice(0,300))});
await g.evaluateOnNewDocument(()=>{window.fr=[];let l=performance.now();const f=()=>{const n=performance.now();fr.push(n-l);l=n;requestAnimationFrame(f)};requestAnimationFrame(f)});
await g.goto('http://localhost:8060/monsoon-line/test/?test',{waitUntil:'domcontentloaded'});
await g.waitForFunction(()=>window.game,{timeout:100000,polling:500});console.log('ready after',(Date.now()-t0)/1000,'s');
for(let i=0;i<4;i++){await s(6000);console.log(await g.evaluate(()=>{const a=fr.splice(0).sort((x,y)=>x-y);return 'pictures '+a.length+'  usual '+Math.round(a[a.length>>1]||0)+' ms  work '+(window.monsoon.work?monsoon.work():'')}))}
await g.screenshot({path:(process.env.WORK||'/tmp/ml')+'/shots/browser.png'});console.log('errors',bad);await b.close()})().catch(e=>{console.log('ERR',e.message);process.exit(1)})
