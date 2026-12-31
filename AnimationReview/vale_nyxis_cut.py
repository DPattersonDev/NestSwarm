"""Rebuild Nyxis rigid cutouts from the original user-owned portrait.
Run in project root. Ownership masks keep entire rifle intact and never warp its vertices.
"""
from PIL import Image,ImageDraw,ImageChops
from pathlib import Path
import json
source=Image.open("Art/Characters/Anttalope/Nyxis.png").convert("RGBA")
source.thumbnail((560,560),Image.Resampling.LANCZOS)
w,h=source.size
out=Path("Art/Rigs/Nyxis");out.mkdir(parents=True,exist_ok=True)
pieces=[
 ("rifle",(156,156),"core",4,[(23,115),(75,97),(106,103),(129,124),(170,140),(199,165),(231,181),(261,198),(278,226),(291,254),(319,278),(353,290),(372,375),(345,369),(315,324),(291,300),(272,275),(253,250),(218,231),(187,207),(163,189),(132,184),(103,179),(80,205),(57,224),(48,198),(26,159)]),
 ("head",(186,92),"core",5,[(131,0),(232,0),(231,90),(207,108),(176,102),(157,86),(145,67)]),
 ("front_lower",(225,354),"front_upper",3,[(202,330),(240,327),(260,361),(259,404),(275,443),(295,480),(325,537),(251,541),(228,541),(228,516),(225,489),(211,445),(184,427),(189,408),(190,364)]),
 ("front_upper",(194,258),"core",3,[(173,232),(211,229),(238,261),(243,302),(249,343),(224,363),(200,346),(186,308),(178,279)]),
 ("back_lower",(119,361),"back_upper",1,[(105,333),(145,334),(151,371),(145,440),(132,450),(119,452),(117,481),(119,526),(109,558),(82,558),(79,521),(88,469),(92,427),(93,410),(98,385)]),
 ("back_upper",(143,253),"core",1,[(121,230),(168,233),(180,264),(162,305),(144,350),(117,368),(101,347),(108,299)]),
]
ownership=Image.new("L",source.size);parts={}
for name,pivot,parent,z,poly in pieces:
 mask=Image.new("L",source.size);ImageDraw.Draw(mask).polygon(poly,fill=255)
 mask=ImageChops.subtract(mask,ownership);ownership=ImageChops.lighter(ownership,mask)
 a=ImageChops.multiply(source.getchannel("A"),mask);crop=a.getbbox()
 sprite=source.copy();sprite.putalpha(a);sprite.crop(crop).save(out/(name+".png"))
 parts[name]={"pivot":pivot,"offset":[crop[0]-pivot[0],crop[1]-pivot[1]],"parent":parent,"z":z}
core=source.copy();core.putalpha(ImageChops.subtract(source.getchannel("A"),ImageChops.multiply(source.getchannel("A"),ownership)));core.save(out/"core.png")
parts["core"]={"pivot":[167,246],"offset":[-167,-246],"parent":"","z":2}
(out/"profile.json").write_text(json.dumps({"name":"Nyxis","origin":[w/2,275],"height":550,"parts":parts},indent=2)+"\n")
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
print("Nyxis rest source alpha / visible RGB exact.")
