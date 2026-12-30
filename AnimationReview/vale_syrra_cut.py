"""Rebuild Syrra rigid cutouts from the original user-owned portrait.
Run in project root. Ownership masks keep entire blade intact and never warp its vertices.
"""
from PIL import Image,ImageDraw,ImageChops
from pathlib import Path
import json
source=Image.open("Art/Characters/Anttalope/Syrra.png").convert("RGBA")
source.thumbnail((560,560),Image.Resampling.LANCZOS)
w,h=source.size
out=Path("Art/Rigs/Syrra");out.mkdir(parents=True,exist_ok=True)
pieces=[
 ("blade", (174,163),"core",4,[(110,118),(170,120),(225,131),(217,162),(171,184),(117,210),(112,240),(108,264),(95,279),(69,292),(58,347),(50,402),(43,472),(0,480),(0,220),(53,182),(100,147)]),
 ("head",(268,132),"core",5,[(135,0),(372,0),(372,143),(306,155),(283,156),(251,147),(235,123),(211,100),(165,102)]),
 ("claw",(270,218),"core",6,[(256,205),(292,218),(328,221),(372,220),(372,319),(333,319),(329,296),(300,290),(286,271),(258,242)]),
 ("front_lower",(274,325),"front_upper",3,[(247,302),(315,299),(319,342),(319,392),(373,498),(373,560),(331,560),(288,499),(273,451),(248,408),(241,355)]),
 ("front_upper",(211,270),"core",3,[(172,239),(224,248),(257,267),(299,309),(306,333),(275,347),(233,321),(205,302),(166,287)]),
 ("back_lower",(182,369),"back_upper",1,[(158,345),(210,337),(215,389),(166,424),(130,453),(159,505),(122,509),(83,458),(77,428),(97,385),(117,351),(148,341)]),
 ("back_upper",(194,277),"core",1,[(148,259),(202,254),(218,300),(208,351),(180,385),(154,378),(162,328)]),
]
ownership=Image.new("L",source.size);parts={}
for name,pivot,parent,z,poly in pieces:
 mask=Image.new("L",source.size);ImageDraw.Draw(mask).polygon(poly,fill=255)
 mask=ImageChops.subtract(mask,ownership);ownership=ImageChops.lighter(ownership,mask)
 a=ImageChops.multiply(source.getchannel("A"),mask);crop=a.getbbox()
 sprite=source.copy();sprite.putalpha(a);sprite.crop(crop).save(out/(name+".png"))
 parts[name]={"pivot":pivot,"offset":[crop[0]-pivot[0],crop[1]-pivot[1]],"parent":parent,"z":z}
core=source.copy();core.putalpha(ImageChops.subtract(source.getchannel("A"),ImageChops.multiply(source.getchannel("A"),ownership)));core.save(out/"core.png")
parts["core"]={"pivot":[215,250],"offset":[-215,-250],"parent":"","z":2}
(out/"profile.json").write_text(json.dumps({"name":"Syrra","origin":[w/2,275],"height":550,"parts":parts},indent=2)+"\n")
# Validate that the segmented rest pose accounts for every source-visible
# pixel exactly. Hidden RGB under transparent pixels is intentionally ignored.
rest=Image.new("RGBA",source.size)
for name,d in sorted(parts.items(),key=lambda item:item[1]["z"]):
    rest.alpha_composite(Image.open(out/(name+".png")).convert("RGBA"),
                         tuple(a+b for a,b in zip(d["pivot"],d["offset"])))
assert ImageChops.difference(source.getchannel("A"),rest.getchannel("A")).getbbox() is None
visible=source.getchannel("A").point(lambda a: 255 if a else 0)
for band in ImageChops.difference(source.convert("RGB"),rest.convert("RGB")).split():
    assert ImageChops.multiply(band,visible).getbbox() is None
print("Syrra rest source alpha / visible RGB exact.")
