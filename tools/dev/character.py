"""Dresses a character, reports pieces that hang in the air, and renders it before the long bake.
Usage: . tools/dev/env.sh; python3 tools/dev/character.py reef|ember|marlow|luo front,back,face,side,nape,arm"""
import os,pathlib,sys
sys.path.insert(0,str(pathlib.Path(__file__).resolve().parents[1]/'blender'))
from outfits import *
t=sys.argv[1]; to=os.environ.get('WORK','/tmp/ml')+'/shots/'; os.makedirs(to,exist_ok=True); rscene(); p,d=person(t); print('LOOSE',t,loose(d))
for k in 'lr': eyeball(p,k,LOOKS[t]['look']['iris'])
d.solid.hide_render=True; p.arm.hide_render=True
world((.52,.56,.62),.6); light((-2.2,-2.8,3.0),(0,0,1.2),190,1.2,(1,.93,.85)); light((2.4,-1.6,1.8),(0,0,1.2),110,1.2,(.75,.88,1)); light((-1.4,2.6,2.6),(0,0,1.2),170,.8,(1,.8,.6)); light((2.2,2.2,2.),(0,0,1.),90,1.,(.8,.9,1))
V_=dict(front=((-.7,-4.6,1.25),(0,-.03,.93),70,(520,960)),back=((1.4,4.4,1.45),(0,0,.95),70,(520,960)),face=((-.30,-1.15,1.68),(0,-.03,1.62),80,(720,720)),side=((-1.2,-.35,1.72),(0,.02,1.62),80,(720,720)),nape=((.75,1.0,1.75),(0,.05,1.60),75,(720,720)),arm=((1.2,-1.0,1.25),(.1,-.15,1.15),50,(720,720)))
for v in (sys.argv[2] if len(sys.argv)>2 else 'front,back,face').split(','): l,c,f,s=V_[v]; cam(l,c,f); render(f'{to}{t}_{v}.png',*s,False,14)
