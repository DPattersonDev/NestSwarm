extends Node2D
## Standalone review fixture. Left uses actual untouched main Character scene
## and its own CharacterAnimation. Right is V2 candidate. Velocity is a
## visual input only; collision/damage/AI are disabled for both previews.
const OLD=preload("res://Review/MavrosRigV2/mavros_rig_v2.gd")
const RIG=preload("res://Review/MavrosRigV3/mavros_rig_v3.gd")
const ACTOR=preload("res://character/Character.tscn")
const PROFILE=preload("res://Data/Mavros.tres")
const COOLDOWN=0.95
const RELEASE=0.07
const ATTACK_LENGTH=0.22
const CYCLE=4.75
const FIRST_ATTACK=2.02
var current: Array[Node2D]=[]
var candidate: Array[Node2D]=[]
var clock:=0.0
var run_clock:=0.0
var ground_distance:=0.0
var pace:=1.0
var attack_index:=-1
var attack_released:=false
var frames:=0
var state_label:Label
var current_label:Label
var candidate_label:Label
var time_label:Label
var speed_label:Label
var visual_speed:=0.0
var motion_weight:=0.0
var phase_text:="READY"

func _ready()->void:
	RenderingServer.set_default_clear_color(Color("111b26"))
	var args:=OS.get_cmdline_user_args()
	if args.has("pace75"):pace=.75
	elif args.has("study"):pace=.4
	Engine.time_scale=pace
	var ui:=CanvasLayer.new()
	add_child(ui)
	_label(ui,"NESTSWARM / MAVROS MOTION REFINEMENT V3",Vector2(24,15),25,Color("f4ce68"))
	_label(ui,"REVIEW ONLY • V2 rigid feather layers vs V3 flexible mesh • %d%% pace"%int(pace*100),Vector2(24,49),15,Color("c0d0dc"))
	_panel(Vector2(24,91),Vector2(536,420))
	_panel(Vector2(584,91),Vector2(536,420))
	_panel(Vector2(24,528),Vector2(536,150))
	_panel(Vector2(584,528),Vector2(536,150))
	_label(ui,"V2 • RIGID FEATHER LAYERS",Vector2(39,104),17,Color("c1d0dc"))
	_label(ui,"V3 • FLEXIBLE WING / COAT MESH",Vector2(598,104),17,Color("f4ce68"))
	_label(ui,"56px live arena figure scale",Vector2(39,540),14,Color("afc5d5"))
	_label(ui,"56px live arena figure scale",Vector2(598,540),14,Color("afc5d5"))
	current.append(_old_actor(Vector2(292,470),282.0))
	current.append(_old_actor(Vector2(292,663),56.0))
	candidate.append(_rig_actor(Vector2(852,470),282.0))
	candidate.append(_rig_actor(Vector2(852,663),56.0))
	current_label=_label(ui,"",Vector2(39,484),15,Color("c1d0dc"))
	candidate_label=_label(ui,"",Vector2(598,484),15,Color("f4ce68"))
	time_label=_label(ui,"",Vector2(39,659),12,Color("c1d0dc"))
	speed_label=_label(ui,"",Vector2(598,659),12,Color("c1d0dc"))
	state_label=_label(ui,"",Vector2(24,695),15,Color("f4ce68"))
	_label(ui,"Camera-locked locomotion with ground scroll • actual 84px/s base move input • .07s release / .22s attack / .95s cooldown. No damage.",Vector2(24,724),12,Color("afc5d5"))
	print("REFINED_PREVIEW_READY pace=",pace)

func _unused_main_actor(point:Vector2,height:float)->CharacterBody2D:
	var u:CharacterBody2D=ACTOR.instantiate()
	u.character_data=PROFILE
	u.team_id=1
	u.debug_combat_logs=false
	u.scale=Vector2.ONE*(height/70.0)
	u.position=point-Vector2(0,height*.5)
	add_child(u)
	u.set_physics_process(false)
	return u

func _old_actor(point:Vector2,height:float)->Node2D:
	var r=OLD.new()
	var factor:=height/390.0
	r.scale=Vector2.ONE*factor
	r.position=point-Vector2(280,430)*factor
	add_child(r)
	return r

func _rig_actor(point:Vector2,height:float)->Node2D:
	var r=RIG.new()
	var factor:=height/390.0
	r.scale=Vector2.ONE*factor
	r.position=point-Vector2(280,430)*factor
	add_child(r)
	return r

func _panel(p:Vector2,sz:Vector2)->void:
	var col:=ColorRect.new()
	col.position=p;col.size=sz;col.color=Color("1b2a38");col.z_index=-100
	add_child(col)

func _label(parent:Node,t:String,p:Vector2,sz:int,c:Color)->Label:
	var l:=Label.new()
	l.position=p;l.text=t
	l.add_theme_font_size_override("font_size",sz)
	l.add_theme_color_override("font_color",c)
	parent.add_child(l)
	return l

func _smooth(t:float)->float:
	var x:=clampf(t,0,1)
	return x*x*(3.0-2.0*x)

func _process(delta:float)->void:
	if candidate.is_empty():return
	frames+=1
	if frames<5:return
	clock+=delta
	if clock>=CYCLE:
		clock=fmod(clock,CYCLE);run_clock=0.0;ground_distance=0.0
		attack_index=-1;attack_released=false
	visual_speed=0.0;motion_weight=0.0
	if clock>=.45 and clock<1.86:
		motion_weight=_smooth((clock-.45)/.18) if clock<.63 else 1.0 if clock<1.65 else 1.0-_smooth((clock-1.65)/.21)
		visual_speed=PROFILE.move_speed*motion_weight
		run_clock+=delta
		ground_distance+=visual_speed*delta
		phase_text="ACCELERATE" if clock<.63 else "RUN • STANCE & SWING" if clock<1.65 else "BRAKE TO READY"
	elif clock<FIRST_ATTACK:
		phase_text="READY • IDLE BREATH"
	var new_index:=int(floor((clock-FIRST_ATTACK)/COOLDOWN)) if clock>=FIRST_ATTACK else -1
	var attack_time:=fposmod(clock-FIRST_ATTACK,COOLDOWN) if new_index>=0 else 0.0
	var active:=new_index>=0 and attack_time<ATTACK_LENGTH
	var due:=false
	if new_index>=0 and new_index!=attack_index:
		attack_index=new_index
		attack_released=false

	if active and not attack_released and attack_time>=RELEASE:
		due=true
		attack_released=true

		print("REFINED_RELEASE pace=",pace," logical=",snappedf(attack_time,.0001)," index=",attack_index)
	for r in current+candidate:
		if motion_weight>.001:
			r.locomotion_pose(run_clock,visual_speed,motion_weight,clock)
		else:
			r.pose(RELEASE if due else attack_time,clock,active)
	if new_index>=0:
		phase_text="ATTACK • RELEASE" if due else candidate[0].phase if active else "ATTACK RECOVERY / IDLE"
	current_label.text="V2: "+str(current[0].phase).to_upper()
	candidate_label.text="V3: "+candidate[0].phase
	time_label.text="Same original art and joints"
	speed_label.text="Visual speed %.0f px/s"%visual_speed
	state_label.text="%s  |  logical %.3fs  |  %d%% pace"%[phase_text,clock,int(pace*100)]
	queue_redraw()

func _draw()->void:
	for left in [24.0,584.0]:
		for y in [470.0,663.0]:
			var a:=Vector2(left+15,y)
			draw_line(a,a+Vector2(506,0),Color("426176"),1.0,true)
			# Ground markers move at the world movement input; same camera lock
			# in both panels, so steady planted toe can be judged directly.
			var scale:=282.0/56.0 if y==470.0 else 1.0
			var offset:=fposmod(ground_distance*scale,44.0)
			for i in range(12):
				var x:float=float(left)+20+i*44-offset
				if x>left+16 and x<left+521:
					draw_line(Vector2(x,y),Vector2(x,y+5),Color("6b899d"),1,true)

func _exit_tree()->void:
	Engine.time_scale=1.0
