"""Rebuild Virex cutouts from the original portrait. No invented pixels.
The scythe and gripping arm stay rigid; the side armor fins remain with the body.
"""
from pathlib import Path
import json
from PIL import Image, ImageDraw, ImageChops, ImageFilter
here=Path(__file__).resolve().parent
im=Image.open(here.parent.parent/'Characters/Caraphex/Virex.png').convert('RGBA')
im.thumbnail((333,500),Image.Resampling.LANCZOS)
assert im.size==(333,500)
polys={
 'scythe': ([(0,0),(163,0),(172,75),(189,91),(176,120),(153,136),(129,135),(107,130),(88,149),(74,178),(56,211),(41,230),(31,245),(20,265),(11,280),(0,285)],(168,111),'core',5),
 'guard': ([(260,92),(333,91),(333,201),(309,205),(279,189),(261,170),(248,157),(257,136)],(258,128),'core',4),
 'tucked': ([(216,208),(243,207),(280,221),(310,232),(333,253),(333,290),(315,307),(276,310),(264,329),(298,375),(303,384),(246,380),(227,358),(225,336),(238,315),(236,288),(214,265)],(226,230),'core',1),
 'extended': ([(174,246),(204,253),(228,280),(229,313),(210,344),(182,386),(165,428),(148,478),(140,500),(94,500),(88,462),(108,423),(125,388),(141,352),(148,310)],(196,253),'core',3)
}
taken=Image.new('L',im.size);parts={}
for k,(points,pivot,parent,z) in polys.items():
 mask=Image.new('L',im.size);ImageDraw.Draw(mask).polygon(points,fill=255)
 mask=ImageChops.subtract(mask,taken);taken=ImageChops.lighter(mask,taken)
 expanded=mask.filter(ImageFilter.MaxFilter(11))
 layer=im.copy();layer.putalpha(ImageChops.multiply(im.getchannel('A'),expanded))
 box=layer.getbbox();layer.crop(box).save(here/(k+'.png'))
 parts[k]={'pivot':list(pivot),'offset':[box[0]-pivot[0],box[1]-pivot[1]],'parent':parent,'z':z}
core=im.copy();core.putalpha(ImageChops.multiply(im.getchannel('A'),ImageChops.invert(taken)));box=core.getbbox();core.crop(box).save(here/'core.png')
parts['core']={'pivot':[203,210],'offset':[box[0]-203,box[1]-210],'parent':'','z':2}
cfg={'name':'Virex','origin':[190,480],'height':480,'parts':parts}
(here/'profile.json').write_text(json.dumps(cfg,indent=2)+'\n')
