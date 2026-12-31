"""Rebuild Droven rigid cutouts from the original user-owned portrait.
Run in project root. Ownership masks keep entire blade intact and never warp its vertices.
"""
from PIL import Image,ImageDraw,ImageChops
from pathlib import Path
import json
source=Image.open("Art/Characters/Anttalope/Droven.png").convert("RGBA")
source.thumbnail((560,560),Image.Resampling.LANCZOS)
w,h=source.size
out=Path("Art/Rigs/Droven");out.mkdir(parents=True,exist_ok=True)
pieces=[
 # Two complete arm/gauntlet silhouettes; no vertices are stretched.
 ("left_gauntlet",(177,140),"core",4,[(0,110),(105,103),(107,79),(179,25),(192,24),(208,76),(216,112),(205,159),(185,195),(180,205),(181,238),(171,271),(149,267),(122,299),(112,346),(136,383),(143,439),(0,444)]),
 ("right_gauntlet",(334,153),"core",5,[(315,64),(379,92),(393,160),(418,174),(430,222),(467,256),(467,459),(395,464),(392,431),(399,393),(390,351),(380,305),(361,276),(339,246),(335,207),(318,185)]),
 ("head",(280,87),"core",6,[(185,0),(325,0),(325,71),(307,104),(284,111),(250,98),(233,79),(206,65)]),
 ("back_lower",(173,375),"back_upper",1,[(140,345),(205,338),(220,383),(190,444),(176,493),(188,560),(85,560),(88,519),(112,472),(115,423)]),
 ("front_lower",(340,378),"front_upper",3,[(302,338),(372,338),(383,382),(362,434),(381,478),(439,505),(448,548),(292,548),(294,479),(310,427),(298,381)]),
 ("back_upper",(220,280),"core",1,[(178,263),(234,264),(244,307),(211,345),(199,385),(161,381),(150,345)]),
 ("front_upper",(312,278),"core",3,[(282,256),(326,263),(350,307),(366,355),(347,392),(305,379),(295,342)]),
]
ownership=Image.new("L",source.size);parts={}
for name,pivot,parent,z,poly in pieces:
 mask=Image.new("L",source.size);ImageDraw.Draw(mask).polygon(poly,fill=255)
 mask=ImageChops.subtract(mask,ownership);ownership=ImageChops.lighter(ownership,mask)
 a=ImageChops.multiply(source.getchannel("A"),mask);crop=a.getbbox()
 sprite=source.copy();sprite.putalpha(a);sprite.crop(crop).save(out/(name+".png"))
 parts[name]={"pivot":pivot,"offset":[crop[0]-pivot[0],crop[1]-pivot[1]],"parent":parent,"z":z}
core=source.copy();core.putalpha(ImageChops.subtract(source.getchannel("A"),ImageChops.multiply(source.getchannel("A"),ownership)));core.save(out/"core.png")
parts["core"]={"pivot":[260,255],"offset":[-260,-255],"parent":"","z":2}
(out/"profile.json").write_text(json.dumps({"name":"Droven","origin":[w/2,279],"height":558,"parts":parts},indent=2)+"\n")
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
print("Droven rest source alpha / visible RGB exact.")
