"""Veyra third-pass source-only joint articulation. Run after refine_veyra.py."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageChops
from scipy.ndimage import label
import numpy as np,json,re
p=Path('Art/Rigs/Veyra')
meta=json.loads((p/'rig.json').read_text()); parts=meta['parts']; size=(443,443)
def expand(k):
    im=Image.new('RGBA',size)
    q=parts[k]; im.alpha_composite(Image.open(p/(k+'.png')),(q['pivot'][0]+q['offset'][0],q['pivot'][1]+q['offset'][1]))
    return im
def save(k,im,pivot,parent):
    box=im.getbbox();im.crop(box).save(p/(k+'.png'))
    parts[k]={'pivot':pivot,'offset':[box[0]-pivot[0],box[1]-pivot[1]],'parent':parent}
# Hinge cover derived directly from the original bent elbow plate. A modest
# circular overlap under the moving forearm is cut only from actual source art.
source=Image.open('Art/Animations/Vesper/Veyra.png').convert('RGBA').crop((0,0,443,443))
mask=Image.new('L',size);ImageDraw.Draw(mask).ellipse((140,181,163,205),fill=255)
cap=source.copy(); cap.putalpha(ImageChops.multiply(source.getchannel('A'),mask))
save('elbow_cap',cap,[151,192],'upper_arm')
# Reassign detached remnants from the torso to the closest original articulated
# component by distance; the rest position stays unchanged.
body=expand('body'); b=np.array(body); labs,n=label(b[:,:,3]>20)
keys=[k for k in parts if k not in ['body','spear','elbow_cap','shoulder_cap']]
layers={k:np.array(expand(k)) for k in keys}
from scipy.ndimage import distance_transform_edt
dists=np.stack([distance_transform_edt(layers[k][:,:,3]<20) for k in keys])
for i in range(1,n+1):
    sel=labs==i
    if sel[230,217] or sel.sum()>1500: continue
    # Keep central torso/neck fragments. Only transfer distal slivers.
    yy,xx=np.nonzero(sel)
    if 165<xx.mean()<255 and 135<yy.mean()<280:continue
    idx=np.argmin([d[sel].mean() for d in dists]);k=keys[idx]
    target=layers[k]; m=sel&(target[:,:,3]<b[:,:,3]);target[m]=b[m];b[sel]=0
for k,a in layers.items():
    q=parts[k]; save(k,Image.fromarray(a),q['pivot'],q['parent'])
save('body',Image.fromarray(b),parts['body']['pivot'],parts['body']['parent'])
# Put the cap immediately before the upper arm but behind the forearm.
parts2={}
for k,v in parts.items():
    if k=='elbow_cap':continue
    parts2[k]=v
    if k=='forearm': parts2['elbow_cap']=parts['elbow_cap']
meta['parts']=parts2
(p/'rig.json').write_text(json.dumps(meta,indent=2))
s=(p/'rig.gd').read_text();s=re.sub(r'const DATA = .*?\nconst HERO','const DATA = '+json.dumps(meta,indent=2)+'\nconst HERO',s,flags=re.S)
# Rear foot stays planted, lead foot travels only during wind-up, then remains
# at the new position through the release and hold. Body moves in a lower lunge.
s=s.replace('body.position+=Vector2(12.*hit-3.*anticipation,11.*hit)','body.position+=Vector2(22.*hit-7.*anticipation,15.*hit)')
s=s.replace('body.rotation=0.045*hit-0.04*anticipation','body.rotation=0.075*hit-0.07*anticipation')
s=s.replace('0.10*anticipation-0.23*hit','0.18*anticipation-0.55*hit').replace('0.15*anticipation-0.21*hit','0.30*anticipation-0.80*hit').replace('-0.08*anticipation+0.43*hit','-0.35*anticipation+1.62*hit')
s=s.replace('_angle("shield",-0.09*hit)','_angle("elbow_cap",0.15*anticipation-0.40*hit)\n\t\t_angle("shield",-0.09*hit)')
s=s.replace('_legs(Vector2(13.*hit,0),Vector2.ZERO)','_legs(Vector2(25.*smoothstep(0.,RELEASE,t)*(1.-smoothstep(0.12,LENGTH,t)),0),Vector2.ZERO)')
(p/'rig.gd').write_text(s)
# Under-armor at shoulder socket: source-adjacent body pigments only,
# clipped to an authored interior torso silhouette; no new outer contour.
q=parts2['body']; bi=Image.new('RGBA',size); bi.alpha_composite(Image.open(p/'body.png'),(q['pivot'][0]+q['offset'][0],q['pivot'][1]+q['offset'][1]))
under=Image.new('L',size);ImageDraw.Draw(under).polygon([(161,148),(180,145),(199,158),(201,189),(190,205),(171,201),(153,182),(153,167)],fill=255)
b=np.array(bi); a=np.array(source); holes=(np.array(under)>0)&(b[:,:,3]<20)
# Sample existing source body pixels within a small conservative armor region,
# excluding exposed wing and articulated arm; nearest neighbor transfers only
# local material colors to otherwise occluded under-armor.
valid=(np.array(under)>0)&(a[:,:,3]>20)&(np.indices((443,443))[1]>176)
idx=distance_transform_edt(~valid,return_distances=False,return_indices=True)
b[holes]=a[idx[0][holes],idx[1][holes]];b[holes,3]=255
save('body',Image.fromarray(b),q['pivot'],q['parent'])
# Save updated body offset in metadata and script.
meta['parts']['body']=parts['body']
(p/'rig.json').write_text(json.dumps(meta,indent=2))
s=re.sub(r'const DATA = .*?\nconst HERO','const DATA = '+json.dumps(meta,indent=2)+'\nconst HERO',s,flags=re.S)
(p/'rig.gd').write_text(s)
# The original bent arm covers a portion of the back wing root. Extend adjacent
# original wing coloration only into that interior occlusion; attached to the
# wing so the visible edge doesn't tear open as elbow extends.
q=meta['parts']['wing_upper']; wi=Image.new('RGBA',size); wi.alpha_composite(Image.open(p/'wing_upper.png'),(q['pivot'][0]+q['offset'][0],q['pivot'][1]+q['offset'][1]))
w=np.array(wi);rootmask=Image.new('L',size); ImageDraw.Draw(rootmask).polygon([(134,175),(173,171),(192,191),(190,227),(167,246),(137,246),(126,215)],fill=255)
hole=(np.array(rootmask)>0)&(w[:,:,3]<20)
yy,xx=np.indices((443,443))
valid=(w[:,:,3]>150)&(xx>=90)&(xx<=140)&(yy>=170)&(yy<=253)
idx=distance_transform_edt(~valid,return_distances=False,return_indices=True)
w[hole]=w[idx[0][hole],idx[1][hole]];w[hole,3]=255
save('wing_upper',Image.fromarray(w),q['pivot'],q['parent'])
meta['parts']['wing_upper']=parts['wing_upper']
(p/'rig.json').write_text(json.dumps(meta,indent=2))
s=re.sub(r'const DATA = .*?\nconst HERO','const DATA = '+json.dumps(meta,indent=2)+'\nconst HERO',s,flags=re.S)
(p/'rig.gd').write_text(s)
