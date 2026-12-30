"""Side pictures of every item in the inventory, on a clear background. Usage: python3 icons.py [ids]"""
from progress_art import *
OUT_=pathlib.Path(__file__).resolve().parents[2]/'game/assets/items'; OUT_.mkdir(exist_ok=True)
# item id: model, centre along the barrel, centre height, width of the picture in metres, turn
ICONS=dict(ironhorn=('ironhorn',-.110,-.030,1.0,None),swiftlet=('swiftlet',-.055,-.040,.86,None),bulkhead=('bulkhead',-.115,.000,.95,None),heron=('heron',-.255,.025,1.30,None),tern=('tern',-.050,-.012,.50,None),
 kelp_knife=('knife',-.080,-.002,.36,None),squall=('grenade',0,.012,.30,.5),fogbank=('smoke',0,.010,.46,.5),whiteout=('flash',0,.008,.42,.5),parrot=('decoy',0,.010,.42,.5),c4=('charge',0,.004,.62,.5))
if __name__=='__main__':
    for n,(f,y,z,w,turn) in ICONS.items():
        if sys.argv[1:] and n not in sys.argv[1:]: continue
        rscene(); RITEMS[f](M.Rotation(turn,4,'Z') if turn else M()); world((.72,.76,.80),1.0); k=w/.9
        light((-1.1*k,y-.5*k,1.5*k),(0,y,z),46*k*k,.7*k); light((-.9*k,y+.9*k,-.2),(0,y,z),16*k*k,.8*k,(1,.82,.62)); light((.8*k,y,1.0*k),(0,y,z),30*k*k,.6*k,(.75,.9,1))
        cam((-3,y,z),(0,y,z),50,w); s=bpy.context.scene; render(str(OUT_/(n+'.png')),640,256,True,40); print('ICON',n,flush=True)
