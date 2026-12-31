"""Rebuild source-derived RGBA cutouts from the existing Ignivar portrait.
Partitions track armor joints; overlapping source pixels help cover seams.
"""
from pathlib import Path
import json
from PIL import Image,ImageDraw,ImageChops,ImageFilter
here=Path(__file__).resolve().parent
im=Image.open(here.parent.parent/'Characters/Caraphex/Ignivar.png').convert('RGBA')
im.thumbnail((333,500),Image.Resampling.LANCZOS)
assert im.size==(333,500)
polys={
 'cannon':([(0,0),(202,0),(208,54),(192,72),(187,94),(183,106),(178,118),(160,135),(144,151),(129,157),(121,174),(99,179),(80,148),(54,124),(0,112)],(157,135),'core',5),
 'front_upper':([(104,264),(150,270),(174,263),(195,276),(206,312),(215,339),(207,352),(118,355),(96,325)],(163,272),'core',3),
 'front_lower':([(0,336),(145,336),(176,334),(210,343),(221,500),(0,500)],(167,342),'front_upper',3),
 'back_upper':([(202,264),(240,243),(258,259),(270,297),(303,315),(333,352),(218,357),(203,331),(193,298)],(223,267),'core',1),
 'back_lower':([(221,339),(333,300),(333,500),(221,500)],(267,346),'back_upper',1)
}
taken=Image.new('L',im.size); parts={}
for k,(points,pivot,parent,z) in polys.items():
 mask=Image.new('L',im.size);ImageDraw.Draw(mask).polygon(points,fill=255)
 mask=ImageChops.subtract(mask,taken);taken=ImageChops.lighter(mask,taken)
 expanded=mask.filter(ImageFilter.MaxFilter(11))
 alpha=ImageChops.multiply(im.getchannel('A'),expanded)
 layer=im.copy();layer.putalpha(alpha);box=layer.getbbox(); layer=layer.crop(box)
 layer.save(here/(k+'.png'));parts[k]={'pivot':list(pivot),'offset':[box[0]-pivot[0],box[1]-pivot[1]],'parent':parent,'z':z}
core=im.copy();core.putalpha(ImageChops.multiply(im.getchannel('A'),ImageChops.invert(taken)));box=core.getbbox();core.crop(box).save(here/'core.png')
parts['core']={'pivot':[189,223],'offset':[box[0]-189,box[1]-223],'parent':'','z':2}
cfg={'name':'Ignivar','origin':[207,496],'height':495,'parts':parts}
(here/'profile.json').write_text(json.dumps(cfg,indent=2)+'\n')
