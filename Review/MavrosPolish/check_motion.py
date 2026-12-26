"""Validate pose timing, authored end continuity, and review-only timeline."""
from pathlib import Path
import json,math
from PIL import Image
import numpy as np
P=Path(__file__).parent
data=json.loads((P/'Mavros_polished_timeline.json').read_text())
frames=data['frames'];t=[f['time'] for f in frames]
assert len(t)==23 and all(a<b for a,b in zip(t,t[1:]))
assert t[0]==0.0 and t[9]==0.07 and t[10]==0.086 and t[-1]==0.207
assert data['release']==0.07 and data['recovery']==0.22
assert frames[9]['key_pose']=='release' and frames[10]['kind']=='hold'
a=Image.open(P/'Mavros_polished_motion.png').convert('RGBA')
w,h=data['size'];cols=data['cols']
cells=[np.array(a.crop((i%cols*w,i//cols*h,(i%cols+1)*w,(i//cols+1)*h))) for i in range(len(t))]
assert np.array_equal(cells[0],cells[-1]),'ready pose discontinuity'
assert np.array_equal(cells[9],cells[10]),'release hold changed art'
assert all(np.count_nonzero(c[:,:,3]>=128)>25000 for c in cells),'missing pose or catastrophic silhouette'
from collections import Counter
for pace in (1.0,.75):
 dt=pace/60.0
 playback=[i*dt for i in range(math.ceil(.22/dt)) if i*dt<.22]
 old=[0.0,.018,.044,.07,.104,.14,.174,.205]
 original=len(set(max(i for i,v in enumerate(old) if v<=time+1e-9) for time in playback))
 polished=len(set(max(i for i,v in enumerate(t) if v<=time+1e-9) for time in playback))
 print(f'60Hz at {pace:.0%} pace: previous {original} sampled entries; polished {polished} sampled timeline entries. Frame hold counts as its own timeline entry, not a unique new drawing.')
print('PASS:',Counter(f['kind'] for f in frames))
