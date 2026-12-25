// Shooting model. Same rules as data/ballistics.py; tests compare the two.
const STANCE={crouch:.75,stand:1,walk:1,run:1,air:1},MOVE={crouch:0,stand:0,walk:.45,run:1,air:2.6};
const rad=a=>a*Math.PI/180;
const seedOf=s=>[...s].reduce((t,c,i)=>t+(i+1)*c.charCodeAt(0),0);
function recoilStep(w,n){const s=w.settle_shots,k=Math.min(n/s,1),up=w.recoil_up*(n<s?1.15-.25*k:.34);return[w.recoil_side*(.25+.95*k)*Math.sin(seedOf(w.id)%7*.9+n*2*Math.PI/(s*1.55)),up]}
const spreadOf=(w,st,ads,heat)=>((ads?w.spread_ads:w.spread_hip)+heat*(ads?1:1.35))*STANCE[st]+w.spread_move*MOVE[st]*(ads?1:.8);
function damageAt(w,d,part){const a=w.range_near,b=w.range_far,m=w.damage_far,f=d<=a?1:d>=b?m:1-(1-m)*(d-a)/(b-a);return w.damage*f*(part==='head'?w.head:1)}
// X,Y in metres on the target plane, Y from the ground
function partAt(X,Y){if((X/.105)**2+((Y-1.66)/.135)**2<=1)return'head';if(Math.abs(X)<=.23&&Y>=.95&&Y<=1.5)return'body';if(Math.abs(X)<=.19&&Y>=0&&Y<.95)return'legs';return null}
if(typeof module!=='undefined')module.exports={recoilStep,spreadOf,damageAt,partAt,seedOf};
