"""Review only: clean additional joints and use the exact approved turned torso."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter
import numpy as np,json
from scipy.ndimage import distance_transform_edt,gaussian_filter
HERE=Path(__file__).parent; ROOT=HERE.parent.parent; OUT=HERE/'refined_layers'
OUT.mkdir(exist_ok=True)
sheet=Image.open(ROOT/'Art/Animations/Lepidra/MavrosAttack/Mavros_polished_motion.png').convert('RGBA')
def frame(i):
 x=i%6*560;y=i//6*460
 return sheet.crop((x,y,x+560,y+460))
ready=frame(0);turned=frame(13)
defs={
 'leg_back_upper':(ready,[(259,235),(274,239),(282,256),(282,274),(271,289),(264,301),(255,319),(243,319),(241,311),(247,292),(253,278),(255,263),(254,251)],(267,245),(253,309)),
 'shoulder_near':(ready,[(253,122),(264,120),(271,124),(276,134),(270,143),(262,148),(252,143),(247,137)],(264,132),None),
 'knee_front':(ready,[(304,291),(312,291),(322,294),(328,305),(322,314),(310,314),(302,307)],(316,304),None),
 'knee_back':(ready,[(244,299),(255,299),(264,306),(264,316),(255,322),(244,319),(238,311)],(253,309),None),
 # Genuine rear three-quarter torso art from already approved frame 13.
 # Head/limb/weapon remain separate and are not replaced with the flat frame.
 'torso_turn':(turned,[(253,147),(276,148),(288,152),(304,156),(316,165),(317,174),(310,186),(300,197),(298,211),(294,222),(282,229),(263,227),(249,218),(247,204),(248,184),(249,166)],(276,221),None),
}
meta={}
for name,(src,points,pivot,distal) in defs.items():
 m=Image.new('L',src.size);ImageDraw.Draw(m).polygon(points,fill=255);m=m.filter(ImageFilter.GaussianBlur(.85))
 n=np.array(src);a=np.array(m).astype(np.float32)/255
 n[:,:,3]=(n[:,:,3].astype(np.float32)*a).astype(np.uint8)
 layer=Image.fromarray(n)
 # Shoulder/knee guards are feathered around the actual original armor.
 # A small exact-pixel cap overlaps the underlying segment seam.
 if name in {'shoulder_near','knee_front','knee_back'}:
  layer.putalpha(layer.getchannel('A').filter(ImageFilter.GaussianBlur(.45)))
 bbox=layer.getbbox();layer.crop(bbox).save(OUT/f'{name}.png')
 meta[name]={'file':f'{name}.png','path':f'res://Review/MavrosRigV2/refined_layers/{name}.png','pivot':list(pivot),'offset':[bbox[0]-pivot[0],bbox[1]-pivot[1]],'size':[bbox[2]-bbox[0],bbox[3]-bbox[1]],'distal':distal}
(HERE/'refined_layers.json').write_text(json.dumps(meta,indent=2)+'\n')
print('refined layers',len(meta))
