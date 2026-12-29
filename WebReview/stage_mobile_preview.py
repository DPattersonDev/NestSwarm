#!/usr/bin/env python3
"""Stage a lightweight Safari preview; NEVER modifies the source checkout.
Usage: python WebReview/stage_mobile_preview.py --source . --destination /tmp/unique-stage
Requires Pillow; import/export the staged copy with official matching Godot templates.
"""
import argparse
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
