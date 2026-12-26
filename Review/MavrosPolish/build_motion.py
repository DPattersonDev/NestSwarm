"""Review-only, deterministic articulation of existing candidate frame pixels.

No new art generation. Landmark mesh warps preserve each source frame's
colors/alpha; an explicitly rigid spear axis and planted-foot registration
reduce wobble. Novel silhouette transitions use the nearer real drawn pose,
never alpha-crossfade duplicate weapons or invent limbs. Not a full skeletal rig.
"""
from pathlib import Path
import json, math
from PIL import Image, ImageDraw, ImageFont
import numpy as np
from scipy.interpolate import RBFInterpolator
from scipy.ndimage import map_coordinates, shift

P=Path(__file__).parent
data=json.loads((P/'landmarks.json').read_text())
source=Image.open(P/data['source']).convert('RGBA')
W,H=data['frame_size']
poses=data['poses']
images=[];points=[];axes=[];grips=[]
for i,p in enumerate(poses):
    frame=np.array(source.crop(((i%4)*W,(i//4)*H,(i%4+1)*W,(i//4+1)*H)),dtype=np.float32)/255.
    xy=np.array(p['points'],dtype=np.float64)
    axis=np.array(p['spear'],dtype=np.float64)
    # Preserve intentional front-foot placement and shared feet baseline, remove per-cell jitter.
    dx=p['front_anchor']-xy[12,0]
    frame[:,:,:3]*=frame[:,:,3,None]
    frame=shift(frame,(0,dx,0),order=1,mode='constant',cval=0,prefilter=False)
    xy[:,0]+=dx;axis[:,0]+=dx
    images.append(frame);points.append(xy);axes.append(axis);grips.append(np.array(p['grips'],dtype=float))
# Reuse first ready art at the end, preventing an extra tiny identity/pose pop.
images[-1]=images[0].copy();points[-1]=points[0].copy();axes[-1]=axes[0].copy();grips[-1]=grips[0].copy()
# Exterior supports prevent a triangle mesh from distorting transparent corners.
boundary=np.array([[0,0],[W/2,0],[W-1,0],[0,H/2],[W-1,H/2],[0,H-1],[W/2,H-1],[W-1,H-1]],float)

def rigid_axis(a,b,t):
    c0=a.mean(0);c1=b.mean(0)
    v0=a[1]-a[0];v1=b[1]-b[0]
    ang0=math.atan2(v0[1],v0[0]);ang1=math.atan2(v1[1],v1[0])
    da=(ang1-ang0+math.pi)%(2*math.pi)-math.pi
    ang=ang0+da*t
    length=np.linalg.norm(v0)*(1-t)+np.linalg.norm(v1)*t
    half=np.array([math.cos(ang),math.sin(ang)])*length/2
    center=c0*(1-t)+c1*t
    return np.array([center-half,center+half])

def controls(body,axis,grip):
    # Preserve character identity during interpolation: four near-rigid head
    # corner anchors keep the face from stretching into the wing or shoulder.
    head=body[0]+np.array([[-23,-22],[23,-22],[-23,22],[23,22]],float)
    # Spear centerline, both grips and the blade width constraints rotate with
    # a shared rigid axis. Avoid treating the weapon as unrelated painted pixels.
    axis_direction=(axis[1]-axis[0])/np.linalg.norm(axis[1]-axis[0])
    normal=np.array([-axis_direction[1],axis_direction[0]])
    shaft=axis[0]+(axis[1]-axis[0])*np.linspace(0,1,7)[:,None]
    hands=axis[0]+(axis[1]-axis[0])*grip[:,None]
    blade_centers=axis[0]+(axis[1]-axis[0])*np.array([0.08,0.92])[:,None]
    blade_edges=np.vstack([blade_centers+normal*10.0,blade_centers-normal*10.0])
    return np.vstack((body,head,shaft,hands,blade_edges,boundary))

def warp(img,src,dst):
    # Smooth thin-plate radial-basis warp prevents triangular tearing across
    # overlapping armor/shaft. Fit displacement rather than raw coordinates.
    # Work in blocks to cap memory; light smoothing avoids near-coincident
    # spear/grip controls causing spikes, while their rigid axis is constrained.
    model=RBFInterpolator(dst,src-dst,kernel='thin_plate_spline',smoothing=45.0)
    result=np.zeros_like(img)
    for y0 in range(0,H,32):
        y1=min(H,y0+32)
        yy,xx=np.mgrid[y0:y1,0:W]
        query=np.column_stack((xx.ravel(),yy.ravel()))
        delta=model(query)
        # Limit deformation to a bounded local change; all true key art retained.
        norm=np.linalg.norm(delta,axis=1)
        delta*=np.minimum(1.0,65.0/np.maximum(norm,1e-5))[:,None]
        at=query+delta
        for chan in range(4):
            result[y0:y1,:,chan]=map_coordinates(img[:,:,chan],[at[:,1],at[:,0]],order=1,mode='constant',cval=0,prefilter=False).reshape(y1-y0,W)
    return result

def restore_rgba(frame):
    result=frame.copy()
    a=result[:,:,3]
    rgb=result[:,:,:3]
    rgb[:]=np.divide(rgb,a[:,:,None],out=np.zeros_like(rgb),where=a[:,:,None]>1e-6)
    return Image.fromarray(np.uint8(np.clip(result,0,1)*255+0.5),'RGBA')

def interp(i,t):
    # Faster plant-to-release; progressively ease follow-through/recovery.
    ease=t*t if i==2 else 1-(1-t)**2 if i in [3,4,5,6] else t*t*(3-2*t)
    body=(1-ease)*points[i]+ease*points[i+1]
    axis=rigid_axis(axes[i],axes[i+1],ease)
    grip=(1-ease)*grips[i]+ease*grips[i+1]
    dst=controls(body,axis,grip)
    # Pick a single, nearer actually drawn pose. Deliberate hard visibility
    # swap for changing shoulder/wing occlusion; no image blending/ghost limbs.
    index=i if t<0.5 else i+1
    src=controls(points[index],axes[index],grips[index])
    return restore_rgba(warp(images[index],src,dst))

times=[0.0,0.022,0.046,0.070,0.112,0.146,0.180,0.207]
frames=[];timeline=[]
for i in range(len(images)-1):
    frames.append(restore_rgba(images[i]));timeline.append({'time':times[i],'key_pose':poses[i]['name'],'kind':'key'})
    end=times[i+1]
    beg=times[i]
    # Logical .07s actual release stays a visibly held, real key pose.
    if i==3:
        frames.append(restore_rgba(images[i]));timeline.append({'time':0.086,'key_pose':'release_hold','kind':'hold'})
        beg=0.086
    for t in (1/3,2/3):
        # Large visibility changes across the weapon's 66-degree return
        # cannot be reliably derived from a flat sprite. Prefer the actual
        # drawn key pose rather than a rubbery AI/mesh-melt intermediate.
        if i == 5 or (i == 1 and t < 0.5):
            frames.append(restore_rgba(images[i if t<0.5 else i+1]))
            kind='occlusion_hold'
        else:
            frames.append(interp(i,t))
            kind='mesh_inbetween'
        timeline.append({'time':beg+(end-beg)*t,'key_pose':poses[i]['name']+'→'+poses[i+1]['name'],'kind':kind})
frames.append(restore_rgba(images[-1]));timeline.append({'time':times[-1],'key_pose':'ready_end','kind':'key'})
# 23 frames, packed into a 6x4 review-only atlas. A blank last cell not played.
cols=6;rows=math.ceil(len(frames)/cols)
atlas=Image.new('RGBA',(W*cols,H*rows),(0,0,0,0))
for i,im in enumerate(frames):
    atlas.paste(im,((i%cols)*W,(i//cols)*H))
atlas.save(P/'Mavros_polished_motion.png',optimize=True)
(P/'Mavros_polished_timeline.json').write_text(json.dumps({'character':'Mavros','size':[W,H],'cols':cols,'rows':rows,'release':0.07,'recovery':0.22,'frames':timeline},indent=2)+'\n')
# Internal montage for quality inspection at a common art scale.
thumb=Image.new('RGB',(6*280,rows*250),'#17232d');draw=ImageDraw.Draw(thumb)
for i,im in enumerate(frames):
    c=im.copy();c.thumbnail((280,230),Image.Resampling.LANCZOS)
    x=(i%cols)*280;y=(i//cols)*250
    thumb.paste(c,(x,y),c)
    draw.text((x+8,y+231),f'{i+1:02d} {timeline[i]["time"]:.3f}s {timeline[i]["kind"]}',fill='white')
thumb.save(P/'mesh_contact_check.png')
print(len(frames),'frames',cols,'x',rows,'release',timeline[9:12])
