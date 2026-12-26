"""Deterministic frame extraction only. Original generated review art remains untouched.

Find each distinct opaque silhouette in the 4x2 sheet, keep its original pixel colors
and nearby alpha edge, preserve relative x position in the source cell, and align the
feet to a common baseline. No generative fill, rescaling, or creative image edits.
Output is a review-only 4x2 aligned atlas plus exact extraction metadata.
"""
from pathlib import Path
from PIL import Image
from scipy import ndimage
import numpy as np
import json

root = Path(__file__).parent
metadata = {}
CELL_W = 560
CELL_H = 460
BASELINE = 430
for name in ['Veyra','Mavros','Brontis']:
    p = root / f'{name}_candidate_atlas.png'
    source = np.array(Image.open(p).convert('RGBA'))
    alpha = source[:,:,3]
    lab, n = ndimage.label(alpha >= 128)
    counts = np.bincount(lab.ravel()); counts[0] = 0
    big = np.argsort(counts)[-8:][::-1]
    assert len(big) == 8 and min(counts[big]) > 25000
    # Sort by row then column, independent of overlapping x bounding rectangles.
    components = []
    for id in big:
        y,x = np.where(lab == id)
        components.append((id, float(np.median(x)), float(np.median(y)), (int(x.min()),int(y.min()),int(x.max()+1),int(y.max()+1))))
    upper = sorted(sorted(components,key=lambda q:q[2])[:4],key=lambda q:q[1])
    lower = sorted(sorted(components,key=lambda q:q[2])[4:],key=lambda q:q[1])
    ordered = upper + lower
    # Preserve antialias within 3 px of opaque pixels, assigning fringe to the
    # nearest silhouette. Removes adjacent-pose fragments without touching colors.
    selected = np.isin(lab,big)
    distance, coords = ndimage.distance_transform_edt(~selected,return_indices=True)
    nearest = lab[coords[0],coords[1]]
    atlas = Image.new('RGBA',(4*CELL_W,2*CELL_H),(0,0,0,0))
    records=[]
    for i,(id,cx,cy,bbox) in enumerate(ordered):
        mask=(nearest==id)&(distance<=3.0)&(alpha>0)
        y,x=np.where(mask)
        bounds=(int(x.min()),int(y.min()),int(x.max()+1),int(y.max()+1))
        x0,y0,x1,y1=bounds
        sprite=source[y0:y1,x0:x1].copy()
        sprite[~mask[y0:y1,x0:x1],3]=0
        sprite[~mask[y0:y1,x0:x1],:3]=0
        col,row=i%4,i//4
        # Source cell center, not sprite bbox center; no per-frame zoom/centering.
        original_col_x=col*source.shape[1]/4.0
        dx=int(round(x0-original_col_x+(CELL_W-source.shape[1]/4.0)/2.0))
        dy=BASELINE-(y1-y0)
        assert 0<=dx and dx+(x1-x0)<=CELL_W and 0<=dy,(name,i,dx,dy,bounds)
        atlas.paste(Image.fromarray(sprite,'RGBA'),(col*CELL_W+dx,row*CELL_H+dy))
        records.append({'pose':i+1,'source_bounds':bounds,'destination':(dx,dy),'opaque_pixels':int(counts[id])})
    atlas.save(root/f'{name}_review_aligned.png',optimize=True)
    metadata[name]={'source':p.name,'output':f'{name}_review_aligned.png','cell':[CELL_W,CELL_H],'baseline':BASELINE,'poses':records}
(root/'frame_extraction.json').write_text(json.dumps(metadata,indent=2)+'\n')
print('Extracted 24 discrete silhouettes, preserving source colors and fixed pose scale/feet baseline.')
