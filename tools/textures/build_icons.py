"""Silhouettes for the screen: every weapon from its own picture, a targeted head, and a helmet worn or lost.
All are white with transparency, so the game can tint them. Usage: python3 tools/textures/build_icons.py"""
import cairocffi as C,cv2,numpy as np,pathlib,math,json
A=pathlib.Path(__file__).parents[2]/'game/assets'; O=A/'icons'; O.mkdir(exist_ok=True); sizes={}
def save(n,a):
    a=np.clip(a,0,255).astype(np.uint8); cv2.imwrite(str(O/f'{n}.png'),np.dstack([np.full_like(a,255)]*3+[a])); sizes[n]=[a.shape[1],a.shape[0]]
for n in('ironhorn','swiftlet','bulkhead','heron','tern','kelp_knife','squall','fogbank','whiteout','parrot','c4'):
    a=cv2.imread(str(A/f'items/{n}.png'),-1)[...,3].astype(np.float32); y,x=np.where(a>40); a=a[y.min():y.max()+1,x.min():x.max()+1]; a=np.clip((a-30)*1.4,0,255)   # the muzzle points right, to the one who is hit
    k=min(168/a.shape[1],56/a.shape[0]); a=cv2.resize(a,(max(8,round(a.shape[1]*k)),max(8,round(a.shape[0]*k))),interpolation=cv2.INTER_AREA); a=cv2.copyMakeBorder(a,2,2,2,2,cv2.BORDER_CONSTANT); save(n,a)
def draw(n,w,h,f,s=4):
    q=C.ImageSurface(C.FORMAT_A8,w*s,h*s); c=C.Context(q); c.scale(s,s); f(c); q.flush(); a=np.frombuffer(q.get_data(),np.uint8).reshape(h*s,q.get_stride())[:,:w*s]; save(n,cv2.resize(a,(w,h),interpolation=cv2.INTER_AREA))
def head(c):   # a head from the side, inside a sight
    c.set_source_rgba(1,1,1,1); c.move_to(21,50); c.curve_to(21,44,20,42,18,39); c.curve_to(11,30,14,13,29,12); c.curve_to(41,11,47,20,46,28); c.line_to(49.5,34.5); c.curve_to(50,36,48,36.5,46.5,36.6); c.curve_to(46.6,40,47,44,43,44.6); c.curve_to(40,45,38,44.6,37,45); c.line_to(37,50); c.close_path(); c.fill()
    c.set_line_width(3.2); c.set_operator(C.OPERATOR_CLEAR); c.arc(30,27,8.6,0,7); c.stroke(); c.move_to(30,12); c.line_to(30,42); c.move_to(14,27); c.line_to(46,27); c.stroke(); c.set_operator(C.OPERATOR_OVER); c.arc(30,27,3.1,0,7); c.fill()
    c.set_line_width(3.6); 
    for a in range(4): c.save(); c.translate(32,31); c.rotate(a*math.pi/2); c.arc(0,0,27,-.42,.42); c.stroke(); c.restore()
def lid(c):
    c.move_to(8,36); c.curve_to(6,16,20,7,33,7); c.curve_to(48,7,57,18,56,33); c.line_to(59,37); c.curve_to(59,39.5,57,40,55,39.6); c.line_to(41,37.2); c.line_to(38,43); c.line_to(22,43); c.curve_to(18,43,14,41,8,36); c.close_path()
def helmet_on(c):
    c.set_source_rgba(1,1,1,1); lid(c); c.fill(); c.set_line_width(2.4); c.move_to(24,43); c.curve_to(26,52,33,55,39,52); c.line_to(41,38); c.stroke(); c.set_operator(C.OPERATOR_CLEAR); c.set_line_width(2.2); c.move_to(9,31); c.curve_to(22,37,40,34,56,30); c.stroke()
def helmet_off(c):
    c.set_source_rgba(1,1,1,1); lid(c); c.set_line_width(2.8); c.set_line_join(C.LINE_JOIN_ROUND); c.set_dash([5,3.4]); c.stroke()
def arrow(c): c.set_source_rgba(1,1,1,1); c.move_to(60,32); c.line_to(8,9); c.line_to(20,32); c.line_to(8,55); c.close_path(); c.fill()
def dot(c): c.set_source_rgba(1,1,1,1); c.arc(16,16,14.5,0,7); c.fill()
draw('arrow',64,64,arrow); draw('dot',32,32,dot)
draw('head',64,62,head); draw('helmet_on',64,58,helmet_on); draw('helmet_off',64,58,helmet_off)
n=[p for p in sizes]; W=760; sheet=np.full((260,W,3),215,np.uint8); x=y=10
for k in n:
    a=cv2.imread(str(O/f'{k}.png'),-1)[...,3:]/255.
    if x+a.shape[1]>W-10: x=10; y+=80
    sheet[y:y+a.shape[0],x:x+a.shape[1]]=(sheet[y:y+a.shape[0],x:x+a.shape[1]]*(1-a)).astype(np.uint8); x+=a.shape[1]+24
cv2.imwrite('/tmp/a.png',cv2.resize(sheet,None,fx=2,fy=2)); print(sizes)
