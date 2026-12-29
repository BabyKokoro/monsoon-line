"""Muzzle flash: four different ones, each a hot core with uneven tongues of fire. Drawn by code, added to the picture (black: nothing).
Usage: python3 build_flash.py"""
import numpy as np,cv2,pathlib
A=pathlib.Path(__file__).resolve().parents[2]/'game/assets'; N=256; rng=np.random.default_rng(11); out=np.zeros((N*2,N*2,3),np.float32)
def noise(n,cells):
    s=np.zeros((n,n),np.float32); w=1.
    for c in cells: s+=w*cv2.resize(rng.random((c,c)).astype(np.float32),(n,n),interpolation=cv2.INTER_CUBIC); w*=.55
    return (s-s.min())/(s.max()-s.min())
y,x=np.mgrid[0:N,0:N].astype(np.float32); x=(x+.5)/N*2-1; y=(y+.5)/N*2-1
for k in range(4):
    warp=(noise(N,(5,11,23))-.5)*.20; u,v=x+warp,y+(noise(N,(5,11,23))-.5)*.20; r=np.hypot(u,v); a=np.arctan2(v,u); heat=1.25*np.exp(-(r/.17)**2)+.42*np.exp(-(r/.34)**2)
    n=rng.integers(5,8); base=rng.random()*6.283
    for i in range(n):
        t=base+6.283*(i+rng.uniform(-.28,.28))/n; long=rng.uniform(.50,.92); wide=rng.uniform(.10,.17); d=np.angle(np.exp(1j*(a-t))); along=r*np.cos(d); off=np.abs(r*np.sin(d))
        taper=np.clip(1-along/long,0,1); heat+=(along>0)*np.exp(-(off/(wide*(.25+.75*taper)*np.clip(along*5+.35,0,1)+1e-3))**2)*taper**1.1*.95
    heat*=.72+.55*noise(N,(9,21,45)); heat*=np.clip((1-np.hypot(x,y))/.16,0,1); heat=np.clip(heat,0,1.6)
    c=np.stack([np.clip(heat*1.55,0,1),np.clip(heat*1.05-.10,0,1)**1.25,np.clip(heat*.95-.42,0,1)**1.3],-1); out[(k//2)*N:(k//2+1)*N,(k%2)*N:(k%2+1)*N]=c
cv2.imwrite(str(A/'flash.png'),(out[...,::-1]*255).astype(np.uint8)); print('flash.png')
