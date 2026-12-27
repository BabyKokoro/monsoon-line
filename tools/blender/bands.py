"""Cloth for the rank band. Usage: python3 bands.py out_folder"""
import cairocffi as cairo,math,sys,random
S=1024
def H(c,a=1.): return tuple(int(c[i:i+2],16)/255 for i in(1,3,5))+(a,)
class Pad:
    def __init__(s,w=S,h=S,k=1.): s.f=cairo.ImageSurface(cairo.FORMAT_ARGB32,int(w*k),int(h*k)); s.c=cairo.Context(s.f); s.c.scale(k,k)
    def curve(s,p,close=True):
        """a smooth line through points; a point given with a third value stays a sharp corner"""
        c=s.c; n=len(p); q=[(a[0],a[1]) for a in p]; sharp=[len(a)>2 for a in p]; c.move_to(*q[0])
        for i in range(n if close else n-1):
            a,b=q[i],q[(i+1)%n]; pa,nb=q[i-1] if close or i else a,q[(i+2)%n] if close or i+2<n else b; k=.19
            ta=(0,0) if sharp[i] else ((b[0]-pa[0])*k,(b[1]-pa[1])*k); tb=(0,0) if sharp[(i+1)%n] else ((nb[0]-a[0])*k,(nb[1]-a[1])*k); c.curve_to(a[0]+ta[0],a[1]+ta[1],b[0]-tb[0],b[1]-tb[1],*b)
        if close: c.close_path()
    def fill(s,p,col,line=None,w=0,a=1.):
        s.curve(p); s.c.set_source_rgba(*H(col,a))
        if line: s.c.fill_preserve(); s.c.set_source_rgba(*H(line)); s.c.set_line_width(w); s.c.set_line_join(cairo.LINE_JOIN_ROUND); s.c.stroke()
        else: s.c.fill()
    def line(s,p,col,w,a=1.): s.curve(p,False); s.c.set_source_rgba(*H(col,a)); s.c.set_line_width(w); s.c.set_line_cap(cairo.LINE_CAP_ROUND); s.c.stroke()
    def both(s,p,*a,**k): s.fill(p,*a,**k); s.fill([(S-x[0],*x[1:]) for x in p][::-1],*a,**k)
    def text(s,t,x,y,size,col,track=0.):
        c=s.c; c.select_font_face('Saira ExtraCondensed',weight=cairo.FONT_WEIGHT_BOLD); c.set_font_size(size); w=sum(c.text_extents(q)[4]+track for q in t)-track; x-=w/2; c.set_source_rgba(*H(col))
        for q in t: c.move_to(x,y); c.show_text(q); x+=c.text_extents(q)[4]+track
    def glow(s,x,y,r,col,a=1.):
        g=cairo.RadialGradient(x,y,0,x,y,r); g.add_color_stop_rgba(0,*H(col,a)); g.add_color_stop_rgba(1,*H(col,0)); s.c.set_source(g); s.c.arc(x,y,r,0,7); s.c.fill()
    def save(s,p): s.f.write_to_png(p)
def band(team,rows=2,star=True):
    """cloth for the arm: the rank is worn on the right arm by everybody"""
    p=Pad(2048,512,1.); c=p.c; A,E,I=('#1a0f0c','#d9902a','#f0c46a') if team=='ember' else ('#0b2023','#c9a34a','#efe2b8'); c.set_source_rgba(*H(A)); c.paint(); c.set_source_rgba(*H(E))
    for y in(30,452): c.rectangle(0,y,2048,30); c.fill()
    for k in(512,):
        for i in range(rows): y=330-i*92; p.fill([(k-150,y,1),(k,y-92,1),(k+150,y,1),(k+150,y+50,1),(k,y-42,1),(k-150,y+50,1)],I)
    return p
if __name__=='__main__':
    o=sys.argv[1].rstrip('/')+'/'
    for t in('ember','reef'): band(t).save(o+f'band_{t}.png')
