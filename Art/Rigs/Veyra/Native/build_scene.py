"""One-time source cutout->editable Bone2D scene. Existing PNGs stay unchanged.
Do not rerun after animator edits native_veyra.tscn without preserving those edits.
"""
import json, math
from pathlib import Path
P=Path(__file__).resolve().parent
DATA=json.loads((P.parent/'rig.json').read_text()); parts=DATA["parts"]; origin=DATA["origin"]
def vec(p): return "Vector2(%s, %s)"%tuple(p)
def sub(a,b): return [a[0]-b[0],a[1]-b[1]]
def path(k):
    par=parts[k]["parent"]
    return "Skeleton2D/"+k if par=="root" else path(par)+"/"+k
def smooth(a,b,t):
    x=max(0,min(1,(t-a)/(b-a)));return x*x*(3-2*x)
pos=sub(parts["body"]["pivot"],origin)
tracks={
    'body:position': lambda t: [pos[0]+22*smooth(0,.07,t)*(1-smooth(.10,.22,t))-7*math.sin(max(0,min(1,t/.07))*math.pi),pos[1]+15*smooth(0,.07,t)*(1-smooth(.10,.22,t))]
}
def h(t):return smooth(0,.07,t)*(1-smooth(.10,.22,t))
def a(t):return math.sin(max(0,min(1,t/.07))*math.pi)
def f(t):return math.sin(max(0,min(1,(t-.07)/(.22-.07)))*math.pi)
tracks.update({
'body:rotation':lambda t:.075*h(t)-.07*a(t),
'upper_arm:rotation':lambda t:.18*a(t)-.55*h(t),
'forearm:rotation':lambda t:.30*a(t)-.80*h(t),
'spear:rotation':lambda t:-.35*a(t)+1.62*h(t),
'elbow_cap:rotation':lambda t:.15*a(t)-.40*h(t),
'shield:rotation':lambda t:-.09*h(t),
'coat:rotation':lambda t:.05*f(t),
'wing_upper:rotation':lambda t:-.03*a(t)+.065*f(t),
'head:rotation':lambda t:-.7*(.075*h(t)-.07*a(t)),
})
def breath(t):return math.sin(t*3.2)
idle={'body:position':lambda t:[pos[0],pos[1]+.6*breath(t)], 'wing_upper:rotation':lambda t:.018*breath(t),'head:rotation':lambda t:.009*breath(t)}
def pulse(t,length):return math.sin(math.pi*max(0,min(1,t/length)))
block={'shield:rotation':lambda t:-.24*pulse(t,.28),'body:rotation':lambda t:-.05*pulse(t,.28)}
hit={'body:rotation':lambda t:-.09*pulse(t,.16),'body:position':lambda t:[pos[0]-6*pulse(t,.16),pos[1]+5*pulse(t,.16)],'shield:rotation':lambda t:-.12*pulse(t,.16),'head:rotation':lambda t:.05*pulse(t,.16)}
# Every clip keys all the editable properties, so switching can't leak old tracks.
defaults={k:vec(pos) if k=='body:position' else "0.0" for k in set(tracks)|set(idle)|set(block)|set(hit)}
for k in sorted(parts):
    defaults.setdefault(k+':rotation','0.0')
# Bake stance rotations at the clip keys for a useful editor-only preview.
# Runtime still solves target feet every frame after clip interpolation.
def add(a,b):return [a[0]+b[0],a[1]+b[1]]
def mul(a,s):return [a[0]*s,a[1]*s]
def length(a):return math.hypot(*a)
def rot(a,r):return [a[0]*math.cos(r)-a[1]*math.sin(r),a[0]*math.sin(r)+a[1]*math.cos(r)]
def angle(a):return math.atan2(a[1],a[0])
def cross(a,b):return a[0]*b[1]-a[1]*b[0]
FOOT={"near":[300,414],"far":[129,407]}
def baked(name,curve,t):
    body=list(curve["body:position"](t) if "body:position" in curve else pos)
    turn=curve["body:rotation"](t) if "body:rotation" in curve else 0.0
    lead=25*smooth(0,.07,t)*(1-smooth(.12,.22,t)) if name=="Attack" else 0.0
    targets={side:add(sub(FOOT[side],origin),[lead if side=="near" else 0.,0.]) for side in FOOT}
    hips={side:sub(parts[side+"_upper"]["pivot"],parts["body"]["pivot"]) for side in FOOT}
    bends={side:sub(parts[side+"_lower"]["pivot"],parts[side+"_upper"]["pivot"]) for side in FOOT}
    ends={side:sub(FOOT[side],parts[side+"_lower"]["pivot"]) for side in FOOT}
    for iteration in range(12):
        changed=False
        for side in FOOT:
            center=sub(targets[side],rot(hips[side],turn));delta=sub(body,center);dist=length(delta)
            reach=length(bends[side])+length(ends[side])-.01
            if dist>reach:
                body=add(center,mul(delta,reach/dist));changed=True
        if not changed:break
    result={"body:position":body}
    for side in FOOT:
        total=sub(rot(sub(targets[side],body),-turn),hips[side])
        bend,end=bends[side],ends[side];a,b=length(bend),length(end);dist=length(total)
        r=max(abs(a-b)+.001,min(a+b-.001,dist))
        cos=max(-1.,min(1.,(a*a+r*r-b*b)/(2*a*r)))
        sign=1 if cross(add(bend,end),bend)>0 else -1
        unit=mul(total,1/dist) if dist else [1.,0.]
        knee=mul(rot(unit,math.acos(cos)*sign),a)
        upper=angle(knee)-angle(bend);second=sub(mul(unit,r),knee)
        lower=angle(second)-angle(end)-upper
        result[side+"_upper:rotation"]=upper;result[side+"_lower:rotation"]=lower
    return result
def anim(name,duration,curve,times):
    lines=[f'[sub_resource type="Animation" id="Animation_{name}"]',f'resource_name = "{name}"',f'length = {duration}']
    for i,k in enumerate(sorted(defaults)):
        key,prop=k.split(':');vals=[]
        for t in times:
            b=baked(name,curve,t)
            v=b[k] if k in b else curve[k](t) if k in curve else None
            vals.append(vec(v) if isinstance(v,list) else f'{v:.8f}' if v is not None else defaults[k])
        lines += [f'tracks/{i}/type = "value"',f'tracks/{i}/imported = false',f'tracks/{i}/enabled = true',f'tracks/{i}/path = NodePath("{path(key)}:{prop}")',f'tracks/{i}/interp = 1',f'tracks/{i}/loop_wrap = true',f'tracks/{i}/keys = {{','"times": PackedFloat32Array('+', '.join(str(x) for x in times)+'),','"transitions": PackedFloat32Array('+', '.join('1' for _ in times)+'),','"update": 0,','"values": ['+', '.join(vals)+']','}','']
    return lines
T_attack=[0,.012,.024,.035,.047,.059,.069,.07,.085,.10,.12,.14,.16,.18,.20,.22]
T_idle=[0,.245,.491,.736,.982,1.227,1.473,1.718,1.9634954]
lines=['[gd_scene format=3]', '[ext_resource type="Script" path="res://Art/Rigs/Veyra/Native/native_rig.gd" id="1"]']
for i,k in enumerate(parts,2):lines.append(f'[ext_resource type="Texture2D" path="res://Art/Rigs/Veyra/{k}.png" id="{i}"]')
for name,duration,curve,times in [('Attack',.22,tracks,T_attack),('Idle',1.9634954,idle,T_idle),('Block',.28,block,[0,.035,.07,.14,.21,.245,.28]),('Hit',.16,hit,[0,.02,.04,.08,.12,.16])]:
    lines+=anim(name,duration,curve,times)
lines += ['[sub_resource type="AnimationLibrary" id="Library"]','_data = {"Attack": SubResource("Animation_Attack"), "Idle": SubResource("Animation_Idle"), "Block": SubResource("Animation_Block"), "Hit": SubResource("Animation_Hit")}','',
'[sub_resource type="AnimationNodeAnimation" id="Clip"]','resource_local_to_scene = true','animation = &"Idle"','',
'[sub_resource type="AnimationNodeTimeSeek" id="Seek"]','resource_local_to_scene = true','',
'[sub_resource type="AnimationNodeBlendTree" id="Tree"]','resource_local_to_scene = true','nodes/Clip/node = SubResource("Clip")','nodes/Clip/position = Vector2(0, 90)','nodes/Seek/node = SubResource("Seek")','nodes/Seek/position = Vector2(190, 90)','nodes/output/position = Vector2(370, 90)','node_connections = [&"output", 0, &"Seek", &"Seek", 0, &"Clip"]','',
'[node name="VeyraNative" type="Node2D"]','script = ExtResource("1")','',
'[node name="Skeleton2D" type="Skeleton2D" parent="."]','']
depth={k:len(parts)-i for i,k in enumerate(parts)}
def bone_display(k):
    targets={"spear":[436,141],"near_lower":FOOT["near"],"far_lower":FOOT["far"]}
    child=next((c for c in parts if parts[c]["parent"]==k),None)
    if k=="body":child="near_upper"
    tip=parts[child]["pivot"] if child else targets.get(k,add(parts[k]["pivot"],[24,0]))
    delta=sub(tip,parts[k]["pivot"])
    return max(8.,length(delta)),angle(delta)
def emit(k):
    par=parts[k]["parent"]
    base=origin if par=="root" else parts[par]["pivot"]
    rel=sub(parts[k]["pivot"],base);parent="Skeleton2D" if par=="root" else path(par)
    lines.extend([f'[node name="{k}" type="Bone2D" parent="{parent}"]',f'position = {vec(rel)}',f'z_index = {depth[k]-(0 if par=="root" else depth[par])}',
      f'rest = Transform2D(1, 0, 0, 1, {rel[0]}, {rel[1]})','auto_calculate_length_and_angle = false', f'length = {bone_display(k)[0]:.4f}', f'bone_angle = {bone_display(k)[1]:.8f}','',
      f'[node name="OriginalCutout" type="Sprite2D" parent="{path(k)}"]',f'position = {vec(parts[k]["offset"])}',f'texture = ExtResource("{list(parts).index(k)+2}")','centered = false',''])
    for c in parts:
        if parts[c]["parent"]==k:emit(c)
for k in parts:
    if parts[k]["parent"]=="root":emit(k)
lines+=['[node name="AnimationPlayer" type="AnimationPlayer" parent="."]','libraries = {&"": SubResource("Library")}','callback_mode_process = 2','',
'[node name="AnimationTree" type="AnimationTree" parent="."]','tree_root = SubResource("Tree")','anim_player = NodePath("../AnimationPlayer")','callback_mode_process = 2','active = false','']
(P/'native_veyra.tscn').write_text('\n'.join(lines))
