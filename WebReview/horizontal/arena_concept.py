"""Standalone layout concept; no game runtime files imported or changed."""
from pathlib import Path
import re, ast, math, argparse
from PIL import Image, ImageDraw, ImageFont

ROOT=Path(__file__).resolve().parents[2]
SOURCE=(ROOT/'scripts/board_layout.gd').read_text()
def array(name):
    return ast.literal_eval(re.search(r'const '+name+r' := (.*)',SOURCE).group(1))
xs,ys,rw,rh=map(array, ('ROW_X','ROW_Y','ROW_WIDTH','ROW_HEIGHT'))
CELLS=[(lane,row) for row in range(8) for lane in range(4)]
def center(cell):
    lane,row=cell
    return (200+460*xs[row][lane]/1024,690*ys[row]/1536)
def polygon(cell):
    lane,row=cell
    x,y=center(cell);w=rw[row]*460/1024/2;h=rh[row]*690/1536/2
    return [(x,y-h),(x+w,y-h/2),(x+w,y+h/2),(x,y+h),(x-w,y+h/2),(x-w,y-h/2)]
def neighbors(a,b):
    x,y=a; u,v=b
    return (a!=b and abs(v-y)<=1 and
            (abs(x-u)==1 if y==v else u in ([x-1,x] if y%2==0 else [x,x+1])))
def projection(p, width, height, horizontal=False):
    # Source/world coordinates remain exactly the same.
    x,y=p[0]-430,p[1]-355
    if horizontal:
        side=max(104,width*.135)
        z=min((width-2*side-16)/560,(height-46)/340)
        return width/2-y*z, height/2+12+x*z
    z=min(height/560,width*.45/460)
    return width*.225+x*z,height/2+y*z
def inverse(p,width,height,horizontal=False):
    if horizontal:
        side=max(104,width*.135)
        z=min((width-2*side-16)/560,(height-46)/340)
        return (430+(p[1]-height/2-12)/z,355-(p[0]-width/2)/z)
    z=min(height/560,width*.45/460)
    return (430+(p[0]-width*.225)/z,355+(p[1]-height/2)/z)
def zoom(width,height,horizontal):
    a=projection((430,355),width,height,horizontal)
    b=projection((431,355),width,height,horizontal)
    return math.dist(a,b)
def check():
    for w,h in [(844,340),(740,320),(1024,768),(1152,760)]:
        for horizontal in [False,True]:
            for a in CELLS:
                p=center(a); q=projection(p,w,h,horizontal)
                assert math.dist(p,inverse(q,w,h,horizontal))<1e-8
                assert all(math.dist(v,inverse(projection(v,w,h,horizontal),w,h,horizontal))<1e-8 for v in polygon(a))
                for b in CELLS:
                    d=math.dist(center(a),center(b))
                    dp=math.dist(q,projection(center(b),w,h,horizontal))
                    assert abs(dp-d*zoom(w,h,horizontal))<1e-7
            assert len({projection(center(c),w,h,horizontal) for c in CELLS})==32
        before=zoom(w,h,False);after=zoom(w,h,True)
        print(f'{w}x{h}: 32 unique cells, inverse and all pairwise distances pass; scale {before:.3f}->{after:.3f} ({(after/before-1)*100:+.1f}%)')
    for c in CELLS:
        assert all(0 <= p[0] <= 844 and 0 <= p[1] <= 340 for p in [projection(v,844,340,True) for v in polygon(c)])
    bounds=[(max(x for x,y in q)-min(x for x,y in q),max(y for x,y in q)-min(y for x,y in q)) for q in [[projection(v,844,340,True) for v in polygon(c)] for c in CELLS]]
    print('Horizontal cell bounds at 844x340: minimum %.1fx%.1fpx; use current placement until touch targets are redesigned' % (min(w for w,h in bounds),min(h for w,h in bounds)))
    print('Topology preserved by projection only:',sum(neighbors(a,b) for a in CELLS for b in CELLS)//2,'undirected edges')
    assert projection(center((1,7)),844,340,True)[0] < projection(center((1,0)),844,340,True)[0]

def font(size):
    return ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',size)
def label(d,at,t,size=14,color='#f5e4be',anchor=None):
    d.text(at,t,font=font(size),fill=color,anchor=anchor)
TEAM=[('Veyra',(0,6),205,205),('Mavros',(1,7),140,140),('Veltrix',(2,6),225,225),('Solvyr',(3,7),125,125),
      ('Melora',(0,1),200,200),('Brontis',(1,0),260,260),('Nyzara',(2,1),150,150),('Aurelia',(3,0),130,130)]
def get_art(name):
    data=(ROOT/'Data'/f'{name}.tres').read_text()
    m=re.search(r'type="Texture2D"[^\n]*path="res://([^"]+)"',data)
    im=Image.open(ROOT/m.group(1)).convert('RGBA')
    bbox=im.getbbox()
    return im.crop(bbox)
def render(horizontal,w=844,h=340):
    im=Image.new('RGB',(w,h),'#151a25');d=ImageDraw.Draw(im)
    z=zoom(w,h,horizontal)
    pp=lambda p: projection(p,w,h,horizontal)
    if not horizontal:
        art=Image.open(ROOT/'Art/Arenas/Vesper/vesper_hex_arena.png').convert('RGB')
        art=art.resize((round(460*z),round(690*z)),Image.Resampling.LANCZOS)
        x,y=pp((200,0));im.paste(art,(round(x),round(y)))
        d=ImageDraw.Draw(im)
        d.rectangle((w*.45+3,3,w-3,h-3),fill='#202735',outline='#886d43')
        label(d,(w*.725,13),'ROUND 1  ·  0–0',16,anchor='mt')
    else:
        # Vector layout only: gold stone geometry; not finished replacement art.
        side=max(104,w*.135)
        d.rounded_rectangle((side+7,36,w-side-7,h-8),radius=12,fill='#45352b',outline='#bc9658',width=2)
        d.rounded_rectangle((side+12,42,w-side-12,h-14),radius=10,fill='#2b2829',outline='#5f4c3a')
        for c in CELLS:
            points=[pp(v) for v in polygon(c)]
            d.polygon(points,fill=('#62513b' if c[1]>3 else '#594438'),outline='#c49a55',width=2)
        label(d,(w/2,13),'ROUND 1  ·  0–0',16,anchor='mt')
        label(d,(w/2,43),'MIDLINE',11,'#dbb86d','mt')
    team=[(name,c,int(re.search(r'max_health = (\d+)',(ROOT/'Data'/f'{name}.tres').read_text()).group(1))) for name,c,_,_ in TEAM]
    for idx,(name,c,hp) in enumerate(team):
        x,y=pp(center(c)); art=get_art(name);sz=round(56*z);art.thumbnail((sz,sz),Image.Resampling.LANCZOS)
        im.paste(art,(round(x-art.width/2),round(y-art.height*.75)),art)
        d=ImageDraw.Draw(im)
    for i,(name,c,hp) in enumerate(team):
        ally=i<4
        if horizontal:
            x=(8 if ally else w-max(104,w*.135)+4);y=58+(i%4)*62
            bw=max(104,w*.135)-12;bh=52
        else:
            x=w*.45+13+(i//4)*((w*.55-24)/2);y=47+(i%4)*59
            bw=(w*.55-24)/2-5;bh=52
        d.rounded_rectangle((x,y,x+bw,y+bh),radius=4,outline='#806d4d',fill='#222e3c')
        label(d,(x+bw/2,y+8),name,12,('#7de3ff' if ally else '#ffb580'),'mt')
        label(d,(x+bw/2,y+27),f'{hp}/{hp}',11,'#f5e4be','mt')
    if horizontal:
        label(d,(55,29),'ALLIES',11,'#7de3ff','mt');label(d,(w-55,29),'OPPONENT',11,'#ffb580','mt')
    return im
def main():
    p=argparse.ArgumentParser();p.add_argument('--output',type=Path);args=p.parse_args()
    check()
    if args.output:
        out=Image.new('RGB',(868,824),'#0d1118');d=ImageDraw.Draw(out)
        label(d,(12,12),'NESTSWARM · HORIZONTAL ARENA STUDY',22)
        label(d,(12,42),'Same 32 cells, same character art, no gameplay changes.',13)
        label(d,(12,72),'A  |  CURRENT MOBILE LAYOUT (reconstructed)',15)
        out.paste(render(False),(12,94))
        label(d,(12,449),'B  |  HORIZONTAL PRESENTATION CONCEPT — NOT FINAL ART',15)
        out.paste(render(True),(12,472))
        out.save(args.output)
if __name__=='__main__': main()
