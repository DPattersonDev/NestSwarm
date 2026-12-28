from PIL import Image,ImageDraw,ImageFilter,ImageChops
from scipy.ndimage import distance_transform_edt
import numpy as np, json
from pathlib import Path
p=Path('Art/Rigs/Veyra'); f=Image.open('Art/Animations/Vesper/Veyra.png').convert('RGBA').crop((0,0,443,443)); im=np.array(f)
size=f.size
def polygon(poly):
 m=Image.new('L',size,0); ImageDraw.Draw(m).polygon(poly,fill=255); return m
# Trace the opaque spear shaft and tip more tightly; include actual closed glove.
spear_poly=[(47,292),(66,278),(88,268),(118,258),(147,247),(166,239),(166,228),(178,223),(191,226),(207,220),(255,204),(291,191),(309,183),(322,178),(332,173),(329,168),(348,163),(355,157),(371,154),(391,150),(435,138),(436,141),(413,155),(394,167),(376,180),(366,187),(363,195),(353,199),(355,188),(342,190),(337,203),(334,194),(316,194),(307,198),(278,208),(244,222),(205,236),(190,244),(179,247),(165,248),(112,270),(88,281),(48,293)]
sm=polygon(spear_poly)
# At x>=317 the original opaque pixels are exclusively the spear head.
ImageDraw.Draw(sm).rectangle((317,125,442,207),fill=255)
# Reconstruct ONLY hidden shaft-covered interior from nearest original adjacent
# colors; external spear pixels are cleared, never duplicated in body masks.
# The body outline is authored conservatively at source resolution.
hull=polygon([(10,273),(31,242),(70,214),(111,192),(145,171),(178,143),(223,145),(246,154),(272,126),(297,155),(305,186),(316,213),(305,276),(290,312),(284,347),(254,382),(214,362),(181,363),(161,354),(137,374),(125,385),(106,347),(60,362),(64,331),(87,286),(101,264),(55,272)])
masked=np.array(sm)>0
opaque=im[:,:,3]>20
valid=opaque&~masked
# Nearest source color, excluding the shaft/hand. In the shaft gap do not copy
# transparent pixels. Dilate hole area just one pixel to eliminate glints.
idx=distance_transform_edt(~valid,return_distances=False,return_indices=True)
behind=masked & (np.array(hull)>0)
base=im.copy()
base[masked]=0
base[behind]=im[idx[0][behind],idx[1][behind]]
base[behind,3]=255
base=Image.fromarray(base)
parts=[
('shield',(270,181),'body',[(259,120),(279,121),(298,151),(316,207),(314,260),(291,315),(278,263),(262,226),(253,179)]),
('forearm',(151,192),'upper_arm',[(139,188),(159,180),(168,196),(177,213),(194,223),(194,239),(176,247),(153,226),(140,207)]),
('upper_arm',(172,150),'body',[(145,139),(170,129),(190,139),(197,158),(179,184),(164,204),(144,203),(137,188),(139,161)]),
('head',(230,139),'body',[(181,75),(187,44),(245,45),(265,74),(263,111),(248,139),(222,149),(207,131),(194,110)]),
('near_lower',(267,337),'near_upper',[(255,328),(278,322),(298,359),(309,390),(341,404),(340,423),(299,429),(279,405),(268,373)]),
('near_upper',(235,253),'body',[(220,231),(248,237),(265,263),(278,300),(281,335),(263,350),(246,337),(233,296)]),
('far_lower',(151,344),'far_upper',[(142,330),(168,331),(158,365),(142,395),(155,413),(150,427),(114,421),(109,392),(120,363)]),
('far_upper',(193,250),'body',[(169,249),(204,244),(206,275),(183,309),(165,348),(141,354),(132,330),(153,294)]),
('coat',(209,237),'body',[(191,233),(223,232),(240,257),(229,317),(183,380),(187,320),(166,337)]),
# Both wings share one hinge and source silhouette. Avoid a cut across the wings.
('wing_upper',(170,163),'body',[(4,272),(10,247),(62,204),(101,185),(114,161),(139,126),(167,124),(173,157),(160,192),(160,226),(148,266),(110,320),(80,350),(56,364),(56,330),(68,302),(86,279),(92,264),(53,274),(24,275)])]
meta={}
def save(key,pivot,parent,image,mask):
 layer=image.copy();layer.putalpha(ImageChops.multiply(image.getchannel('A'),mask));box=layer.getbbox()
 if box is None:raise RuntimeError(key)
 layer.crop(box).save(p/(key+'.png'))
 meta[key]={'pivot':pivot,'offset':[box[0]-pivot[0],box[1]-pivot[1]],'parent':parent}
save('spear',(184,235),'forearm',f,sm)
remaining=Image.new('L',size,255)
jointzones=Image.new('L',size,0);d=ImageDraw.Draw(jointzones)
for q in [(172,150),(151,192),(184,235),(230,139),(170,163),(235,253),(267,337),(193,250),(151,344),(209,237),(270,181)]:
 x,y=q;d.ellipse((x-17,y-17,x+17,y+17),fill=255)
# Overlap only at actual pivot disks, not along whole silhouette.
def near_joint_overlap(mask):
 extended=mask.filter(ImageFilter.MaxFilter(9))
 delta=ImageChops.subtract(extended,mask)
 return ImageChops.lighter(mask,ImageChops.multiply(delta,jointzones))
for key,pivot,parent,poly in parts:
 mask=ImageChops.multiply(polygon(poly),remaining)
 remaining=ImageChops.subtract(remaining,mask)
 save(key,pivot,parent,base,near_joint_overlap(mask))
save('body',(217,230),'root',base,near_joint_overlap(remaining))
# Original plate cap protects the shoulder cut as the upper arm moves.
cap=polygon([(144,143),(164,129),(184,135),(192,145),(184,157),(168,160),(149,153)])
# Put the cap immediately in front of arm, not behind the torso.
save('shoulder_cap',(172,150),'body',base,cap)
meta={'spear':meta.pop('spear'),'shield':meta.pop('shield'),'shoulder_cap':meta.pop('shoulder_cap'),**meta}
# Remove obsolete lower wing; the entire connected wing now rotates as a unit.
(p/'wing_lower.png').unlink(missing_ok=True)
(p/'wing_lower.png.import').unlink(missing_ok=True)
(p/'rig.json').write_text(json.dumps({'origin':[224,421],'height':373,'parts':meta},indent=2))
import re
script=p/'rig.gd';s=script.read_text()
s=re.sub(r'const DATA = .*?\nconst HERO','const DATA = '+(p/'rig.json').read_text()+'\nconst HERO',s,flags=re.S)
s=s.replace('8.*hit-3.*anticipation,8.*hit','12.*hit-3.*anticipation,11.*hit')
s=s.replace('-0.16*anticipation+0.13*hit','0.10*anticipation-0.23*hit').replace('0.20*anticipation-0.18*hit','0.15*anticipation-0.21*hit').replace('-0.15*anticipation+0.15*hit','-0.08*anticipation+0.43*hit').replace('Vector2(8.*hit,0)','Vector2(13.*hit,0)')
# Keep strong shaft/hand anchor and avoid flipping the clipped joint region.
s=s.replace('-0.06*anticipation+0.12*follow','-0.03*anticipation+0.065*follow')
script.write_text(s)
