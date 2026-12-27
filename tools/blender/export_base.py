"""The body under the clothes, in a T-shirt and shorts. All characters have the same body, so there is one for everybody; the viewer gives it
the skin of the character. Every piece has the number of what covers it: the arms belong to the uniform, the hands to the gloves, the feet to the boots.
Usage: python3 export_base.py [size]      Writes game/trial/people/base_body.glb and its pictures."""
import sys
sys.argv=[sys.argv[0],'reef',sys.argv[1] if len(sys.argv)>1 else '1024',str(__import__('pathlib').Path(__file__).resolve().parents[2]/'game'/'trial'/'people')]
from export_people import *
import export_people as X
def bare_skin():   # nearly white: the game multiplies it with the tone of the character
    n=P_('bare'); r=n.rest(); c=n.mix(n.ramp(n.noise(9,5,.6,vec=r),(.3,0.),(.8,.5)),'#e6e2df','#cdbfb8'); c=n.mix(n.ramp(n.noise(120,4,.6,vec=r),(.45,0.),(.8,.35)),c,'#c9aea4'); nm=n.bump(n.noise(420,4,.6,vec=r),.22,.0006); nm=n.bump(n.noise(30,3,vec=r),.10,.002,nm); return n.out(c,.52,0.,nm)
def build():
    rscene(); L=LOOKS['reef']; p=Person(L['race'],L['shape']); p.posed(); d=Dress(p,'reef'); world((1,1,1),1.);   # arms and legs as they were made: from there they bend best
    rb=d.rb; ma=bare_skin(); pieces={}
    def along(r):
        """how far down the upper arm, from 0 at the shoulder to 1 at the elbow; -9 for everything that is not arm"""
        out=np.full(len(r),-9.)
        for k in 'lr':
            a=rb['upperarm_'+k]; b=rb['lowerarm_'+k]-a; l=np.linalg.norm(b); b=b/l; q=(r-a)@b; off=np.linalg.norm(r-a-q[:,None]*b,axis=1); out=np.where((r[:,0]*(1 if k=='l' else -1)>.12)&((off<.095)|((q>l)&(np.abs(r[:,0])>.25)))&(q>.02),q/l,out)
        return out
    low=lambda r:np.where(np.abs(r[:,0])<.235,r[:,2]-(W-.080),9.)
    def neat(o,src,pick,cut,n=0):
        """the light copy: the even mesh of the body itself, moved onto the finished surface. Nothing is thinned out, so no face folds over"""
        l=p.shell(o.name+'_low',src,pick,ma); n and finer(l,n); clip(l,cut(attr(l,'rest',vec=True))); rest=attr(l,'rest',vec=True); hr=attr(o,'rest',vec=True); hv=verts(o); kd=KDTree(len(hr)); [kd.insert(V(x),i) for i,x in enumerate(hr)]; kd.balance(); v=np.empty_like(rest)
        for i,x in enumerate(rest):
            q=kd.find_n(V(x),4); w=np.array([1/(d+1e-5) for _,_,d in q]); v[i]=(hv[[j for _,j,_ in q]]*w[:,None]).sum(0)/w.sum()
        put(l,v); (d.weights if src is p.t else p.skin_to)(l); l.hide_render=True; o['low']=l.name; o['tri']=99999; return o
    tp=lambda c:(c[2]>W-.16 and abs(c[0])<.235) or (abs(c[0])>=.2 and c[2]>1.1); tc=lambda r:np.minimum.reduce([low(r),1.515+.10*r[:,1].clip(-.12,.05)-r[:,2],(.56-along(r))*.26])
    tee=d.garment('Tee',tp,tc,lambda r:.007+.006*smooth01(0,.4,along(r))+.021*smooth01(W+.10,W+.01,r[:,2]),cloth(('#454d50',),thread='#5c6568'),pin=lambda r:np.maximum(smooth01(1.44,1.47,r[:,2])*(np.abs(r[:,0])<.16),1-smooth01(W-.02,W+.10,r[:,2])),grow=.035,stiff=6); s_=np.full(len(attr(tee,'rest',vec=True)),9.); attr(tee,'seam',s_); neat(tee,p.t,tp,tc)
    sp=lambda c:.45<c[2]<W+.08 and abs(c[0])<.36 and not(abs(c[0])>.2 and c[2]>.93); sc=lambda r:np.minimum(r[:,2]-.640,W+.010-r[:,2])
    sh=d.garment('Shorts',sp,sc,lambda r:.009+.013*smooth01(.80,.66,r[:,2]),cloth(('#23282b',),thread='#3a4145'),pin=lambda r:smooth01(W-.05,W-.01,r[:,2]),grow=.06,stiff=7); attr(sh,'seam',np.full(len(attr(sh,'rest',vec=True)),9.)); neat(sh,p.t,sp,sc)
    hand=[i for i,b in enumerate(p.bones) if b.startswith(('hand_','thumb_','index_','middle_','ring_','pinky_'))]
    def skin(n,pick,cut,tri,fine=2):
        o=p.shell(n,p.body,pick,ma); finer(o,fine); r=attr(o,'rest',vec=True); clip(o,cut(r)); p.skin_to(o); return neat(o,p.body,pick,cut)
    wl=lambda r:d.wristline(r)
    arms=skin('Arms',lambda c:abs(c[0])>.16 and c[2]>.7,lambda r:np.minimum((along(r)-.40)*.26,-wl(r)+.004),900); hands=skin('Hands',lambda c:abs(c[0])>.25 and c[2]>.5,lambda r:wl(r),2300)
    neck=skin('Neck',lambda c:1.36<c[2]<1.60 and abs(c[0])<.20,lambda r:np.minimum(r[:,2]-1.440,1.500-r[:,2]),260,1); legs=skin('Legs',lambda c:.15<c[2]<.80 and abs(c[0])<.36,lambda r:np.minimum(.740-r[:,2],r[:,2]-.235),900); feet=skin('Feet',lambda c:c[2]<.30,lambda r:.239-r[:,2],1500)
    return p,d,dict(Uniform=[tee,arms,neck],Trousers=[sh,legs],Gloves=[hands],Boots=[feet])
CLOTH=(0,3)   # the T-shirt and the shorts among the pieces that build() returns
def own_colour(low,cloth_,pics):
    """thin faces fall between the dots of the picture and would borrow the colour of whatever lies beside them; they get that of their own cloth"""
    me=low.data; uv=np.empty(len(me.loops)*2); me.uv_layers['UVMap'].data.foreach_get('uv',uv); uv=uv.reshape(-1,2)
    for k,a in pics.items():
        n=a.shape[0]; K=4; sure=np.zeros((n*K,n*K),np.uint8); wide=np.zeros((n,n),np.uint8)
        for q in sorted(set(cloth_)):
            for p in me.polygons:
                if cloth_[p.index]!=q: continue
                c=np.stack([uv[p.loop_start:p.loop_start+p.loop_total,0],1-uv[p.loop_start:p.loop_start+p.loop_total,1]],1)*n; cv2.fillPoly(sure,[np.int32(c*K)],int(q)+1); cv2.polylines(wide,[np.int32(c)],True,int(q)+1,3); cv2.fillPoly(wide,[np.int32(c)],int(q)+1)
        s=cv2.erode(sure,np.ones((7,7),np.uint8)); inner=np.where((s==cv2.dilate(sure,np.ones((3,3),np.uint8))),sure,0)[K//2::K,K//2::K]
        for q in sorted(set(cloth_)):
            ix=distance_transform_edt(inner!=q+1,return_distances=False,return_indices=True); m=(wide==q+1)&(inner!=q+1); a[m]=a[ix[0][m],ix[1][m]]
def main(size):
    REACH.update(Uniform=.018,Trousers=.018)
    p,d,high=build(); d.solid.hide_render=True; [setattr(o,'hide_render',True) for v in d.parts.values() for o in v]; lows=[];ids=[];cl=[]
    for q,os in high.items():
        for o in os: c=light_copy(o); groups_all(c,p.bones); lows.append(c); ids+=[PARTS.index(q)]*len(c.data.polygons); cl+=[len(lows)-1]*len(c.data.polygons)
    low=join(lows,'base_body'); ids=np.array(ids); assert len(ids)==len(low.data.polygons); print('BASE',sum(len(f.vertices)-2 for f in low.data.polygons),'triangles',flush=True); unwrap(low,ids); w=low.data.uv_layers['Part']; n=len(low.data.loops); a=np.empty(n*2); w.data.foreach_get('uv',a); a=a.reshape(-1,2); lp=np.repeat(cl,[f.loop_total for f in low.data.polygons]); a[:,1]=np.where(np.isin(lp,CLOTH),1.,0.); w.data.foreach_set('uv',a.ravel())   # skin or cloth, written on the model
    high={**{q:[] for q in PARTS},**high}; pics=bake_all(low,ids,high,size,[o for v in high.values() for o in v]); pics.pop('all'); own_colour(low,cl,pics); save('base_body_colour.png',srgb(pics['colour'])); save('base_body_normal.png',pics['NORMAL']); save('base_body_surface.png',np.stack([pics['AO'][...,0],pics['rm'][...,1],pics['rm'][...,2]],-1))
    low.data.materials.clear(); low.data.materials.append(bpy.data.materials.new('base_body')); arm=p.arm; bpy.context.view_layer.objects.active=arm; arm.hide_set(False); bpy.ops.object.select_all(action='DESELECT'); arm.select_set(True);     o=low; o.vertex_groups.active_index=0; q=o.modifiers.new('arm','ARMATURE'); q.object=arm; o.parent=arm; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o; bpy.ops.object.vertex_group_limit_total(group_select_mode='ALL',limit=4); bpy.ops.object.vertex_group_normalize_all(group_select_mode='ALL',lock_active=False)
    for x in list(bpy.data.objects):
        if x not in(o,arm): bpy.data.objects.remove(x)
    o.hide_render=arm.hide_render=False; bpy.ops.object.select_all(action='SELECT'); bpy.ops.export_scene.gltf(filepath=X.OUT_+'base_body.glb',use_selection=True,export_format='GLB',export_yup=True,export_animations=False,export_materials='PLACEHOLDER'); print('OK base',flush=True)
if __name__=='__main__': main(int(sys.argv[2]))
