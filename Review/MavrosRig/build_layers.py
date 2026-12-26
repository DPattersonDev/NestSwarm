"""Manual review-only cutout pilot from the exact approved Mavros ready frame."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter
import json, math
import numpy as np
from scipy.ndimage import distance_transform_edt, gaussian_filter
HERE=Path(__file__).parent
ROOT=HERE.parent.parent
src=Image.open(ROOT/'Art/Animations/Lepidra/MavrosAttack/Mavros_polished_motion.png').convert('RGBA').crop((0,0,560,460))
OUT=HERE/'layers'; OUT.mkdir(exist_ok=True)
n=np.array(src)
def poly(points,feather=.65):
    # Antialias actual cut edges at native scale, never stretch source pixels.
    m=Image.new('L',src.size)
    ImageDraw.Draw(m).polygon(points,fill=255)
    return m.filter(ImageFilter.GaussianBlur(feather))
def line_mask(a,b,width):
    m=Image.new('L',src.size); ImageDraw.Draw(m).line([a,b],fill=255,width=width);return m
# Spear shaft and spear metal behind both gauntlets need a clean torso.
shaft=line_mask((175,116),(350,271),12)
weapon_hole=np.array(shaft)>0
spec={
 # name: polygon, pivot, distal optional, occlusion restoration mode
 'wing_back': ([(178,73),(203,75),(226,86),(247,110),(257,131),(251,153),(247,173),(244,191),(228,207),(191,236),(184,249),(188,217),(202,198),(206,175),(211,164),(198,147),(194,121)],(247,132),None,'shaft'),
 'wing_front': ([(305,137),(321,126),(336,122),(332,135),(330,150),(323,168),(318,179),(310,189),(303,179)],(309,161),None,'shaft'),
 'coat_back': ([(266,190),(286,216),(266,244),(261,274),(258,295),(248,321),(229,331),(229,354),(214,373),(183,400),(165,400),(164,386),(174,357),(149,333),(137,342),(139,316),(151,292),(175,274),(181,252),(147,284),(144,267),(157,251),(172,238),(194,217),(219,202),(244,193)],(270,219),None,'shaft'),
 'coat_front': ([(281,294),(292,295),(298,311),(293,332),(281,346),(273,357),(280,372),(286,389),(295,406),(282,410),(264,384),(252,362),(254,348),(265,332),(272,314)],(271,247),None,'shaft'),
 'head': ([(239,17),(261,22),(278,39),(286,64),(286,72),(290,73),(288,51),(287,33),(305,45),(316,59),(318,77),(309,86),(315,99),(310,112),(301,121),(289,126),(273,124),(260,120),(245,111),(242,97),(245,85),(255,76),(273,71),(261,56)],(281,124),None,None),
 'torso': ([(263,120),(276,119),(287,125),(300,140),(313,148),(320,161),(311,179),(304,189),(306,204),(311,219),(304,235),(291,247),(275,248),(253,236),(245,222),(253,205),(257,187),(247,174),(250,155),(254,137)],(276,226),None,'shaft'),
 'arm_near_upper': ([(256,126),(268,124),(275,131),(270,143),(259,152),(253,157),(241,154),(231,149),(238,143),(247,138)],(264,132),(247,150),'shaft'),
 'arm_near_lower': ([(246,143),(253,150),(249,158),(236,165),(222,170),(214,165),(216,157),(226,149),(236,147)],(247,150),(221,161),'shaft'),
 'hand_near': ([(215,150),(225,150),(235,157),(235,165),(228,174),(219,172),(210,164),(208,158)],(221,161),None,None),
 'arm_far_upper': ([(304,171),(313,174),(318,191),(323,204),(320,216),(311,217),(307,209),(301,194),(299,181)],(306,175),(315,207),'shaft'),
 'arm_far_lower': ([(311,201),(321,202),(331,219),(341,238),(339,247),(329,248),(320,235),(309,221),(306,213)],(315,207),(333,251),'shaft'),
 'hand_far': ([(327,237),(337,235),(344,245),(345,254),(339,266),(329,266),(320,257),(322,246)],(333,251),None,None),
 'leg_back_upper': ([(258,235),(274,239),(282,256),(282,271),(271,289),(264,301),(255,319),(243,320),(238,306),(247,289),(251,267)],(267,245),(253,309),None),
 'leg_back_lower': ([(245,303),(264,310),(267,324),(256,351),(239,377),(230,396),(216,397),(210,386),(218,365),(228,344),(234,319)],(253,309),(223,389),None),
 'foot_back': ([(215,380),(228,379),(238,389),(233,399),(242,407),(252,418),(239,422),(210,419),(203,413),(207,392)],(223,389),(246,418),None),
 'leg_front_upper': ([(273,232),(291,228),(306,242),(308,260),(316,279),(325,296),(319,309),(304,309),(294,295),(288,280),(277,266),(268,249)],(291,241),(316,304),None),
 'leg_front_lower': ([(304,294),(322,294),(329,307),(335,326),(339,346),(344,368),(349,385),(341,397),(329,392),(322,374),(315,351),(307,330),(303,312)],(316,304),(340,387),None),
 'foot_front': ([(332,380),(345,378),(351,389),(353,402),(365,414),(380,425),(362,429),(328,424),(326,416),(327,397)],(340,387),(374,424),None),
}
# Distal segments overlap a few pixels at skin/armour joints. Underpaint
# narrow shaft occlusions by closest same-part pixels, then smooth only fill.
meta={}
for key,(points,pivot,distal,repair) in spec.items():
    m=np.array(poly(points)).astype(np.float32)/255
    data=n.copy()
    occlusion=weapon_hole.copy()
    if key=='wing_back':
        # The visible near gauntlet crosses the original wing; it must not
        # ride along as a duplicate hand when the wing articulates.
        for k in ('hand_near','arm_near_lower','arm_near_upper'):
            occlusion |= np.array(poly(spec[k][0],.25))>64
    valid=(m>.65)&(data[:,:,3]>120)&(~occlusion if repair else True)
    fill=(m>.05)&occlusion&(data[:,:,3]>8) if repair else np.zeros(m.shape,dtype=bool)
    if repair and np.any(valid) and np.any(fill):
        _, inds=distance_transform_edt(~valid,return_indices=True)
        extrap=data[inds[0],inds[1],:3].astype(np.float32)
        for c in range(3): extrap[:,:,c]=gaussian_filter(extrap[:,:,c],.7)
        data[fill,:3]=extrap[fill].astype(np.uint8)
    data[:,:,3]=np.clip(data[:,:,3].astype(np.float32)*m,0,255).astype(np.uint8)
    layer=Image.fromarray(data)
    # For occluded body joints, draw a conservative feathered underlay using
    # the existing local colour (not a claim of finished anatomical artwork).
    if key in {'arm_near_upper','arm_far_upper','arm_near_lower','arm_far_lower','leg_back_upper','leg_back_lower','leg_front_upper','leg_front_lower','torso'}:
        under=Image.new('RGBA',src.size)
        dr=ImageDraw.Draw(under)
        for anchor in [pivot]+([distal] if distal else []):
            x,y=anchor
            r=5 if 'arm' in key else 8
            patch=n[max(0,y-6):y+7,max(0,x-6):x+7]
            colors=patch[patch[:,:,3]>220,:3]
            if len(colors)==0: continue
            col=tuple(np.median(colors,axis=0).astype(int))+(255,)
            dr.ellipse((x-r,y-r,x+r,y+r),fill=col)
        under=under.filter(ImageFilter.GaussianBlur(.65))
        under.alpha_composite(layer);layer=under
    bbox=layer.getbbox()
    if bbox is None: raise RuntimeError(key)
    layer.crop(bbox).save(OUT/f'{key}.png')
    meta[key]={'file':f'{key}.png','pivot':list(pivot),'offset':[bbox[0]-pivot[0],bbox[1]-pivot[1]],'size':[bbox[2]-bbox[0],bbox[3]-bbox[1]],'distal':distal}
# Rigid spear built from the actual two blade pixels, with an uninterrupted
# shaft underneath the hands. Reconstruct only its hidden narrow shaft.
weapon=Image.new('RGBA',src.size)
d=ImageDraw.Draw(weapon)
a,b=(156,100),(378,295)
d.line([a,b],fill=(31,25,26,255),width=7)
d.line([(155,98),(377,293)],fill=(146,133,115,255),width=2)
d.line([(157,101),(379,296)],fill=(70,76,83,255),width=2)
for points in [
 [(103,52),(148,71),(174,100),(180,116),(194,132),(188,139),(171,124),(153,119),(130,110),(124,96)],
 [(343,262),(354,262),(379,271),(398,285),(410,297),(430,340),(392,324),(370,313),(360,301),(354,280)],
]:
    piece=src.copy();piece.putalpha(Image.fromarray((n[:,:,3].astype(np.float32)*np.array(poly(points))/255).astype(np.uint8)));weapon.alpha_composite(piece)
# Spear neutral orientation, midpoint anchor and true rigid grip offsets.
bbox=weapon.getbbox();weapon.crop(bbox).save(OUT/'weapon.png')
p=(278,210);meta['weapon']={'file':'weapon.png','pivot':list(p),'offset':[bbox[0]-p[0],bbox[1]-p[1]],'size':[bbox[2]-bbox[0],bbox[3]-bbox[1]],'distal':None}
(HERE/'layers.json').write_text(json.dumps(meta,indent=2)+'\n')
# Diagnostic composite of separated pixels in source pose, not game art.
assembly=Image.new('RGBA',src.size,(24,34,44,255))
order=['wing_back','wing_front','coat_back','leg_back_upper','leg_back_lower','foot_back','coat_front','leg_front_upper','leg_front_lower','foot_front','arm_far_upper','arm_far_lower','torso','arm_near_upper','arm_near_lower','head','weapon','hand_near','hand_far']
for key in order:
    q=meta[key];pos=tuple(q['pivot'][i]+q['offset'][i] for i in range(2));assembly.alpha_composite(Image.open(OUT/q['file']),pos)
assembly.resize((1120,920)).convert('RGB').save('/tmp/mavros-rig-assembly.png')
print('layers:',len(meta))
