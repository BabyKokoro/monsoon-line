"""The sleeves and gloves of the player's own arms as a Terrorist, printed over the plain ones of Elias Marlow. Usage: python3 sleeve_ember.py
The cloth has the colour of each character's jacket (char_ember_colour.png), the gloves are brown leather."""
import numpy as np,pathlib,cv2
from scipy.ndimage import gaussian_filter
A=pathlib.Path(__file__).resolve().parents[2]/'game'/'assets'
im=cv2.imread(str(A/'starters'/'hands_colour.png'))[...,::-1].astype(np.float32); N=im.shape[0]; r,g,b=im[...,0],im[...,1],im[...,2]; lum=im@np.array([.30,.59,.11],np.float32)
soft=lambda m:gaussian_filter(m.astype(np.float32),.9)[...,None]; cloth=(g-r>18)&(b-r>18); pads=lum>120; glove=~cloth&~pads&(lum>34)&(lum<110)&(r>=b)
def noise(size,seed): q=np.random.default_rng(seed).random((size,size)).astype(np.float32); q=cv2.resize(q,(N,N),interpolation=cv2.INTER_CUBIC); return q
def print_(jacket,patches,out):
    shade=lambda m:(lum/np.median(lum[m]))[...,None].clip(.55,1.6); c=np.array(jacket,np.float32)*shade(cloth)
    if patches: k=soft(gaussian_filter(noise(26,3),9)>np.quantile(gaussian_filter(noise(26,3),9)[cloth],.70)); c=c*(1-k*.18)
    o=im.copy()
    for m,col in((cloth,c),(glove,np.array([43,35,30],np.float32)*shade(glove)),(pads,np.array([104,84,58],np.float32)*shade(pads))): k=soft(m); o=o*(1-k)+col*k
    cv2.imwrite(str(out),o.clip(0,255).astype(np.uint8)[...,::-1]); print('PRINTED',out.relative_to(A))
print_((86,48,48),False,A/'starters'/'hands_ember_colour.png'); print_((88,44,38),True,A/'hands_ember_colour.png')
