"""Draws the map from above for the small map on screen, straight from the blocks the map is made of.
16 pixels to a metre; the picture covers x -31 to 31 and z -23.5 to 23.5 of the game.
Usage: python3 tools/blender/minimap.py"""
import bpy,cv2,numpy as np,pathlib
H=pathlib.Path(__file__).parent; S=4; K=16*S; W,D=62,47
bpy.ops.wm.open_mainfile(filepath=str(H/'map_spice_depot.blend'))
bgr=lambda c:tuple(int(c[i:i+2],16) for i in(5,3,1))
im=np.zeros((D*K,W*K,3),np.uint8); al=np.zeros((D*K,W*K),np.uint8)
px=lambda x,y:(int(round((x+31)*K)),int(round((23.5-y)*K)))      # blender +y is the game's -z, up on the picture
SKIP=('Sea','Stair','Pilaster','Lamp','Boat','Pile','Bollard','Tyre','Crane_arm','Crane_cable','Crane_load','Lintel','Loft','Pipe','Win_','Shed_awning','Shed_door','Door','Shed_win','Shed_in','Shed_sill','Shed_roof','Winch_roof','Scale_roof','Roof','Truss','Beam','Clerestory','Sack_','Cable','Puddle','Coping','Gutter')
tall,low,floors=[],[],[]
for x0,x1 in((-20,-10),(-6,6),(10,20)): tall.append(('Shed',np.array([px(x0,-8.6),px(x1,-8.6),px(x1,-5.6),px(x0,-5.6)],np.int32),3.4))   # hollow, but nobody can go in
for o in bpy.data.objects:
    if o.type!='MESH' or not o.data.vertices: continue
    P=np.array([o.matrix_world@v.co for v in o.data.vertices]); lo,hi=P.min(0),P.max(0)
    if o.name.startswith('Floor'): floors.append((o.name,lo,hi)); continue
    if o.name.startswith(SKIP) or lo[2]>1.0 or hi[2]<.45: continue
    hull=cv2.convexHull(np.array([px(*q[:2]) for q in P],np.int32)); (tall if hi[2]>1.45 else low).append((o.name,hull,hi[2]))
FLOOR=dict(Floor_pier='#46584f',Floor_yard='#3b4b4f',Floor_warehouse='#54514a')
for n,lo,hi in floors: cv2.rectangle(im,px(lo[0],hi[1]),px(hi[0],lo[1]),bgr(FLOOR[n]),-1); cv2.rectangle(al,px(lo[0],hi[1]),px(hi[0],lo[1]),235,-1)
r=np.random.default_rng(3)   # planks and setts, only just visible
for x in np.arange(-30,30,.5): cv2.line(im,px(x,-22),px(x,-8.7),bgr('#3f5049'),S,cv2.LINE_AA)
cv2.rectangle(im,px(-5,21.9),px(5,14),bgr('#66604f'),-1)          # under the loft
for side in(-1,1):                                               # the stairs up
    for i in range(12): x=side*(5.3+i*.44); cv2.line(im,px(x,21.6),px(x,19.8),bgr('#a89c78'),S*3,cv2.LINE_AA)
for n,h,z in low: cv2.fillPoly(im,[h],bgr('#7d8c80'),cv2.LINE_AA)
for n,h,z in low: cv2.polylines(im,[h],True,bgr('#2c3a3c'),S*2,cv2.LINE_AA)
for n,h,z in tall: cv2.fillPoly(im,[h],bgr('#d9d2bd'),cv2.LINE_AA); cv2.fillPoly(al,[h],255)
for n,h,z in tall: cv2.polylines(im,[h],True,bgr('#2c3a3c'),S,cv2.LINE_AA)
for a,b in(((-5,14),(-1.5,14)),((1.5,14),(5,14)),((-5,14),(-5,19.5)),((5,14),(5,19.5))): cv2.line(im,px(*a),px(*b),bgr('#c9a24a'),S*3,cv2.LINE_AA)
small=lambda a:cv2.resize(a,(W*16,D*16),interpolation=cv2.INTER_AREA)
cv2.imwrite(str(H.parents[1]/'game/assets/minimap.png'),np.dstack([small(im),small(al)])); bg=np.full((D*16,W*16,3),30,np.uint8); a=small(al)[...,None]/255; cv2.imwrite('/tmp/a.png',(small(im)*a+bg*(1-a)).astype(np.uint8)); print(sorted({n.split('.')[0] for n,_,_ in tall}),'\n',sorted({n.split('.')[0] for n,_,_ in low}))
