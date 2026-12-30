#!/usr/bin/env python3
"""Stage a lightweight Safari preview; NEVER modifies the source checkout.
Usage: python WebReview/stage_mobile_preview.py --source . --destination /tmp/unique-stage
Requires Pillow; import/export the staged copy with official matching Godot templates.
"""
import argparse
import json
import shutil
from pathlib import Path
from PIL import Image
parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument('--source',type=Path,required=True)
parser.add_argument('--destination',type=Path,required=True)
args=parser.parse_args()
src=args.source.resolve();root=args.destination.resolve()
if root.exists() or src==root or src in root.parents: raise SystemExit('Use a new destination outside the source tree.')
shutil.copytree(src,root,ignore=shutil.ignore_patterns('.git','.godot'))
before=after=pix_before=pix_after=count=0
for p in sorted(root.rglob('*')):
 if not p.is_file() or p.suffix.lower() not in {'.png','.jpg','.jpeg','.webp'}:continue
 rel=p.relative_to(root).as_posix()
 if rel.startswith(('Art/Characters/','Art/Portraits/')) or rel.endswith('Data/Veyra.png.png'):limit=640
 elif rel.startswith('Art/Animations/') and not rel.startswith('Art/Animations/Lepidra/MavrosAttack/'):limit=768
 elif rel.startswith(('Art/Menu/','Art/Arenas/','Art/Replacement/')):limit=1024
 else:continue
 with Image.open(p) as i:
  w,h=i.size
  if max(w,h)<=limit:continue
  factor=limit/max(w,h);nw=max(1,round(w*factor));nh=max(1,round(h*factor))
  if rel.startswith('Art/Animations/'):
   nw=max(4,(nw//4)*4);nh=max(2,(nh//2)*2)
  before+=p.stat().st_size;pix_before+=w*h
  saveargs={'quality':90} if p.suffix.lower() in {'.jpg','.jpeg','.webp'} else {}
  resized=i.resize((nw,nh),Image.Resampling.LANCZOS)
  resized.save(p,**saveargs)
  after+=p.stat().st_size;pix_after+=nw*nh;count+=1
  print(rel,(w,h),'->',(nw,nh),flush=True)
f=root/'project.godot';s=f.read_text();s=s.replace('[display]\n','[display]\n\nwindow/dpi/allow_hidpi.web=false\n',1);f.write_text(s)
print(f'Optimized {count} images: source bytes {before} -> {after}, decoded texels {pix_before} -> {pix_after}',flush=True)

# Match the original Godot walk atlas scan exactly: four first-row frames,
# every second pixel, alpha threshold 0.80. Godot Color's channels are
# float32, so 204/255 rounds slightly above 0.80; compare actual imported
# metrics with tests/mobile_walk_height_smoke.gd before packaging.
values={}
for p in sorted((root/'Art/Animations').glob('*/*.png')):
    with Image.open(p) as image:
        rgba=image.convert('RGBA')
        w,h=rgba.size; cw=max(1,w//4); ch=max(1,h//2)
        pixels=rgba.load(); heights=[]
        for frame in range(4):
            rows=[y for y in range(0,ch,2) if any(pixels[x,y][3]>=204 for x in range(frame*cw,min((frame+1)*cw,w),2))]
            if rows: heights.append(rows[-1]-rows[0]+1)
        values['res://'+p.relative_to(root).as_posix()]=[w,h,max(1,max(heights,default=ch))]
(root/'scripts/mobile_walk_height.gd').write_text('extends RefCounted\n# Generated in staged copy only, from exact post-resize alpha bounds.\nconst VALUES: Dictionary = '+json.dumps(values,indent=2)+'\n')
print(f'Computed {len(values)} offline walk atlas bounds',flush=True)
