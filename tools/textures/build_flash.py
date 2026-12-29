"""How hot the burning gas at a muzzle is, seen from behind (upper row, four of them) and from the side (lower row, the muzzle on the left).
Only the heat is painted here. shaders/flash.gdshader gives it its colour and lets it cool down.
Usage: python3 tools/textures/build_flash.py"""
import numpy as np,cv2,pathlib
A=pathlib.Path(__file__).resolve().parents[2]/'game/assets'; N=256; rng=np.random.default_rng(23); out=np.zeros((N*2,N*4),np.float32)
def noise(cells):
    s=np.zeros((N,N),np.float32); w=1.
    for c in cells: s+=w*cv2.resize(rng.random((c,c)).astype(np.float32),(N,N),interpolation=cv2.INTER_CUBIC); w*=.55
    return (s-s.min())/(s.max()-s.min())
y,x=np.mgrid[0:N,0:N].astype(np.float32); x=(x+.5)/N*2-1; y=(y+.5)/N*2-1; rim=np.clip((1-np.hypot(x,y))/.25,0,1)
for k in range(4):
    # from behind: a small hot middle and thin rays of gas, each of another length, torn by the air
    u=x+(noise((5,11,23))-.5)*.10; v=y+(noise((5,11,23))-.5)*.10; r=np.hypot(u,v); a=np.arctan2(v,u); h=.80*np.exp(-(r/.065)**2)+.15*np.exp(-(r/.20)**2)
    for i in range(int(rng.integers(11,16))):
        d=np.angle(np.exp(1j*(a-rng.random()*6.283))); long=rng.uniform(.45,1.)*rng.uniform(.7,1); h+=rng.uniform(.30,.62)*np.exp(-(np.abs(d)*np.clip(r,.08,1)/rng.uniform(.009,.020))**2)*np.clip(1-r/long,0,1)**1.2*(np.cos(d)>0)
    h*=.45+.85*noise((9,19,41,83)); out[:N,k*N:(k+1)*N]=np.clip(h,0,1)*rim
    # from the side: a short narrow cone with a few streaks that run ahead of it
    s=(x+1)/2; v=y+(noise((5,11,23))-.5)*.14*s; long=rng.uniform(.38,.52); q=s/long; h=.50*np.exp(-(v/(.020+.075*np.clip(q,0,1)))**2)*np.clip(1-q,0,1)**1.1
    for i in range(int(rng.integers(4,7))): t=rng.uniform(-.24,.24); far=rng.uniform(.5,.98); h+=rng.uniform(.18,.38)*np.exp(-((v-t*s)/rng.uniform(.007,.015))**2)*np.clip(1-s/far,0,1)
    h*=(.40+.90*noise((9,19,41,83)))*np.clip(s*16,0,1); out[N:,k*N:(k+1)*N]=np.clip(h,0,1)*np.clip((1-np.abs(y))/.2,0,1)
cv2.imwrite(str(A/'flash.png'),(cv2.GaussianBlur(out,(0,0),.6)*255).astype(np.uint8)); print('flash.png')
