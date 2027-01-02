// The first seconds after START in Chrome: how long each picture takes, and which shaders, pictures and shapes the graphics card gets only then.
// First: sh tools/dev/serve.sh &      Usage: . tools/dev/env.sh; node tools/dev/browser/start.cjs [seconds]
// SAY=1 names the shaders that are made after START. There should be none.
// The game starts by itself (--play is put into the page on its way). Without a graphics card the times are only good for comparing.
const cp=require('child_process'),p=require('puppeteer-core');(async()=>{
const secs=+(process.argv[2]||16),port=process.env.PORT||8060;
const b=await p.launch({executablePath:cp.execSync('which google-chrome').toString().trim(),args:['--no-sandbox','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist','--autoplay-policy=no-user-gesture-required'],headless:'new',protocolTimeout:600000});
const g=await b.newPage(),bad=[];await g.setViewport({width:640,height:360});
g.on('pageerror',e=>bad.push(e.message));g.on('console',m=>{if(/ERROR/.test(m.text()))bad.push(m.text().slice(0,300))});
await g.setRequestInterception(true);
g.on('request',async r=>{if(r.isNavigationRequest()){const a=await fetch(r.url());let t=await a.text();const n=t.replace(/"args":\[\]/,'"args":["--","--play"]');if(n===t)bad.push('no place for --play');r.respond({status:200,contentType:'text/html',body:n})}else r.continue()});
await g.evaluateOnNewDocument(()=>{
	window.log=[];window.pics=[];window.began=0;
	const G=WebGL2RenderingContext.prototype;
	window.made=[];window.sizes=[];const src=G.shaderSource;
	G.shaderSource=function(sh,...s){sh.said=s.flat().join('');return src.call(this,sh,...s)};
	for(const f of ['compileShader','linkProgram','texImage2D','texSubImage2D','texImage3D','texSubImage3D','compressedTexImage2D','bufferData','bufferSubData','generateMipmap','readPixels','getBufferSubData','getProgramParameter','getShaderParameter','finish','fenceSync','clientWaitSync','drawElements','drawArrays','drawElementsInstanced','drawArraysInstanced']){
		const was=G[f];if(!was)continue;
		G[f]=function(...a){const t=performance.now(),r=was.apply(this,a),d=performance.now()-t;
			if(f==='compileShader'){const s=a[0].said||'';made.push([t,(s.match(/^#define [A-Z_0-9]+ *(true|[0-9]+)?$/gm)||[]).map(q=>q.slice(8)).join(' '),[...new Set(s.match(/m_[a-z_0-9]+/g)||[])].slice(0,8).join(' '),/gl_Position/.test(s)?'vertex':'fragment'])}
			if(f==='texImage2D')sizes.push([t,a[2]+' '+a[3]+'x'+a[4]+(a[8]?' data':'')]);
			let size=0;if(f==='bufferData')size=typeof a[1]==='number'?a[1]:(a[4]||a[1]?.byteLength||0);if(/^tex/.test(f))size=(a[3]>8&&a[4]>8)?a[3]*a[4]:0;
			if(d>2||/compile|link|texImage|compressed|Mipmap|readPixels/.test(f)||size>200000)log.push([t,f,d,size]);return r}}
	const raf=window.requestAnimationFrame.bind(window);
	window.requestAnimationFrame=f=>raf(t=>{const a=performance.now();f(t);pics.push([a,performance.now()-a])});
	const look=setInterval(()=>{if(window.monsoon&&monsoon.play){clearInterval(look);const was=monsoon.play;monsoon.play=(...a)=>{if(!began)began=performance.now();return was(...a)}}},20);
});
await g.goto(`http://localhost:${port}/monsoon-line/test/?test`,{waitUntil:'domcontentloaded'});
await g.waitForFunction(()=>window.began>0,{timeout:300000,polling:200});
await new Promise(r=>setTimeout(r,secs*1000));
const r=await g.evaluate(()=>({log,pics,began,made,sizes}));
for(let s=-3;s<secs;s++){
	const a=r.pics.filter(q=>q[0]>=r.began+s*1000&&q[0]<r.began+s*1000+1000).map(q=>q[1]).sort((x,y)=>x-y);
	const l=r.log.filter(q=>q[0]>=r.began+s*1000&&q[0]<r.began+s*1000+1000),by={};
	for(const q of l){const o=by[q[1]]=by[q[1]]||[0,0,0];o[0]++;o[1]+=q[2];o[2]+=q[3]}
	console.log(`second ${s}: ${a.length} pictures, usual ${(a[a.length>>1]||0).toFixed(0)} ms, longest ${(a[a.length-1]||0).toFixed(0)} | `+Object.entries(by).map(([k,o])=>`${k} ${o[0]}x ${o[1].toFixed(0)} ms${o[2]?' '+(o[2]/1e6).toFixed(1)+'M':''}`).join(', '));
}
if(process.env.SAY){for(const m of r.made)if(m[3]==='fragment'&&m[0]>r.began)console.log('  shader at '+((m[0]-r.began)/1000).toFixed(1)+' s: '+m[2].replace('m_rect m_index ','').slice(0,70)+(/APPLY_TONEMAPPING /.test(m[1])?' | full size':' | smaller picture'));
	const n={};for(const q of r.sizes)if(q[0]>r.began){n[q[1]]=(n[q[1]]||0)+1}console.log('  pictures made after START',Object.entries(n).sort((x,y)=>y[1]-x[1]).slice(0,25))}
await g.screenshot({path:(process.env.WORK||'/tmp/ml')+'/start.png'});
console.log('errors',bad);await b.close()})().catch(e=>{console.log('ERR',e.message);process.exit(1)})
