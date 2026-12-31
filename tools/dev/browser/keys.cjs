// Presses real keys in a real Chrome window and tells whether the game is still there. First: sh tools/dev/serve.sh &
// Usage: . tools/dev/env.sh; sh tools/dev/browser/keys.sh        Needs xdotool and openbox.
const cp=require('child_process'),fs=require('fs'),p=require('puppeteer-core');
const URL='http://localhost:8060/monsoon-line/test/',s=t=>new Promise(r=>setTimeout(r,t)),key=(...a)=>cp.execSync('xdotool '+a.join(' '));
(async()=>{for(const [name,app,full] of [['tab, window',0,0],['tab, full screen',0,1],['installed, window',1,0],['installed, full screen',1,1]]){
	if(process.env.ONLY&&!name.includes(process.env.ONLY))continue;
	const dir='/tmp/ml/keys_profile';fs.rmSync(dir,{recursive:true,force:true});
	const b=await p.launch({executablePath:cp.execSync('which google-chrome').toString().trim(),headless:false,userDataDir:dir,defaultViewport:null,protocolTimeout:180000,ignoreDefaultArgs:['--enable-automation'],
		args:['--no-sandbox','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist','--window-size=900,600','--window-position=0,0','--no-first-run','--mute-audio',...(app?['--app='+URL]:[])]});
	let g=(await b.pages()).find(q=>app?q.url().startsWith(URL):true)||(await b.pages())[0];
	const said=[];g.on('dialog',d=>{said.push(d.type());d.dismiss()});
	if(!app)await g.goto(URL,{waitUntil:'domcontentloaded'});
	await g.evaluate(f=>localStorage.setItem('monsoon-line-full',f?'yes':'no'),full);await g.reload({waitUntil:'domcontentloaded'});
	await g.waitForFunction(()=>document.querySelector('#load')?.classList.contains('ready'),{timeout:150000,polling:500});
	const box=await g.evaluate(()=>{const r=document.querySelector('#enter').getBoundingClientRect();return [screenX+(outerWidth-innerWidth)/2+r.x+r.width/2,screenY+outerHeight-innerHeight+r.y+r.height/2]});
	key('mousemove',...box.map(Math.round),'click 1');await s(4000);
	const at=await g.evaluate(()=>[screenX+(outerWidth-innerWidth)/2,screenY+outerHeight-innerHeight,innerWidth,innerHeight]);
	const k=at[3]/360;                                         // the menu grows with the height
	key('mousemove',Math.round(at[0]+110*k),Math.round(at[1]+118*k),'click 1');await s(3000);
	const before=await g.evaluate(()=>({playing:!!document.pointerLockElement,full:!!document.fullscreenElement}));
	await g.screenshot({path:'/tmp/keys/'+name.replace(/\W+/g,'_')+'.png'}).catch(()=>{});
	const out=[];
	for(const [what,...how] of [['shift+wasd','shift',['w','a','s','d']],['ctrl+a','ctrl',['a']],['ctrl+d','ctrl',['d']],['ctrl+s','ctrl',['s']],['ctrl+w','ctrl',['w']],['ctrl+shift+w','ctrl shift',['w']]]){
		const n=said.length;key(...how[0].split(' ').map(q=>'keydown '+q));await s(150);for(const q of how[1]){key('keydown',q);await s(250);key('keyup',q)}key(...how[0].split(' ').map(q=>'keyup '+q));await s(1500);
		let now;try{now=await Promise.race([g.evaluate(()=>({playing:!!document.pointerLockElement,focus:document.hasFocus(),full:!!document.fullscreenElement})),s(4000).then(()=>'no answer')])}catch(e){now='CLOSED'}
		out.push(what+': '+(typeof now==='string'?now:(now.playing?'plays on':'PAUSED')+(now.focus?'':', focus lost'))+(said.length>n?', the browser asks whether to leave':''));if(typeof now==='string')break;
	}
	console.log(name,JSON.stringify(before),'\n   '+out.join('\n   '));await b.close().catch(()=>{});
}process.exit(0)})().catch(e=>{console.log('ERR',e.message);process.exit(1)})
