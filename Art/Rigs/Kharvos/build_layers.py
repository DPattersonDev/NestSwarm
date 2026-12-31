"""Rebuild Kharvos review cutouts from the original portrait, no invented art.
The upper torso, both grips and entire hammer are one rigid assembly.
"""
from pathlib import Path
import json
from PIL import Image,ImageDraw,ImageChops,ImageFilter
here=Path(__file__).resolve().parent
im=Image.open(here.parent.parent/'Characters/Caraphex/Kharvos.png').convert('RGBA')
im.thumbnail((333,500),Image.Resampling.LANCZOS)
assert im.size==(333,500)
polys={
 'upper':([(0,0),(333,0),(333,219),(268,228),(262,239),(291,264),(316,281),(333,294),(333,329),(299,330),(285,300),(258,278),(232,252),(216,235),(196,222),(177,230),(138,227),(111,239),(83,226),(0,218)],(184,223),'core',5),
 'front_upper':([(65,247),(127,255),(144,275),(148,305),(151,337),(146,359),(83,358),(62,331),(64,286)],(132,273),'core',3),
 'front_lower':([(0,340),(120,340),(146,333),(152,358),(155,500),(0,500)],(120,345),'front_upper',3),
 'back_upper':([(209,267),(222,244),(241,244),(275,269),(303,305),(306,354),(269,369),(230,359),(215,326)],(220,270),'core',1),
 'back_lower':([(218,340),(238,336),(276,349),(333,345),(333,500),(218,500)],(263,355),'back_upper',1)
}
taken=Image.new('L',im.size);parts={}
for k,(points,pivot,parent,z) in polys.items():
 mask=Image.new('L',im.size);ImageDraw.Draw(mask).polygon(points,fill=255)
 mask=ImageChops.subtract(mask,taken);taken=ImageChops.lighter(mask,taken)
 expanded=mask.filter(ImageFilter.MaxFilter(13));a=ImageChops.multiply(im.getchannel('A'),expanded)
 layer=im.copy();layer.putalpha(a);box=layer.getbbox();layer.crop(box).save(here/(k+'.png'))
 parts[k]={'pivot':list(pivot),'offset':[box[0]-pivot[0],box[1]-pivot[1]],'parent':parent,'z':z}
core=im.copy();core.putalpha(ImageChops.multiply(im.getchannel('A'),ImageChops.invert(taken)));box=core.getbbox();core.crop(box).save(here/'core.png')
parts['core']={'pivot':[184,223],'offset':[box[0]-184,box[1]-223],'parent':'','z':2}
cfg={'name':'Kharvos','origin':[180,480],'height':484,'parts':parts}
(here/'profile.json').write_text(json.dumps(cfg,indent=2)+'\n')
