extends Node2D
## Review only. Uses prior approved-direction candidate art and derived
## deterministic in-betweens; never loaded by main menu or live combat.
const FX = preload("res://scripts/combat_fx.gd")
const OLD_START := [0.0,0.018,0.044,0.07,0.104,0.14,0.174,0.205]
const RELEASE := 0.07
const ATTACK_END := 0.22
const BASELINE := 430.0
const CELL_H := 460.0
const ART_HEIGHT := 390.0
class ReviewSource extends Node2D:
	var character_data: CharacterData
var previous: Sprite2D
var polished: Sprite2D
var previous_mini: Sprite2D
var polished_mini: Sprite2D
var previous_text: Label
var polished_text: Label
var phase_text: Label
var timeline: Array = []
var fx_sources: Array[ReviewSource] = []
var fx_targets: Array[Node2D] = []
var elapsed := 0.0
var cooldown := 0.95
var pace := 1.0
var released := false
var warmup_frames := 5

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("111923"))
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.has("pace75"):
		pace = 0.75
	elif args.has("study"):
		pace = 0.30
	Engine.time_scale = pace
	var profile: CharacterData = load("res://Data/Mavros.tres")
	cooldown = profile.attack_cooldown
	var file := FileAccess.open("res://Review/MavrosPolish/Mavros_polished_timeline.json",FileAccess.READ)
	var data: Dictionary = JSON.parse_string(file.get_as_text())
	timeline = data["frames"]
	assert(is_equal_approx(float(data["release"]),RELEASE))
	assert(is_equal_approx(float(data["recovery"]),ATTACK_END))
	assert(timeline.size()==23 and is_equal_approx(float(timeline[9]["time"]),RELEASE))
	var ui := CanvasLayer.new()
	add_child(ui)
	label(ui,"NESTSWARM  /  MAVROS ATTACK CONTINUITY STUDY",Vector2(28,15),24,Color("eaba38"))
	label(ui,"%d%% playback pace · actual logical %.2fs release / %.2fs pose recovery / %.2fs base cooldown"%[int(pace*100),RELEASE,ATTACK_END,cooldown],Vector2(28,49),15,Color("c8d4e1"))
	label(ui,"REVIEW ONLY · source candidate art retained · no gameplay hit or stat change",Vector2(28,72),12,Color("a9bbc9"))
	panel(Vector2(29,101),Vector2(534,409),Color("202d39"))
	panel(Vector2(589,101),Vector2(534,409),Color("202d39"))
	label(ui,"PREVIOUS CANDIDATE",Vector2(43,115),18,Color("a7b9c9"))
	label(ui,"8 discrete key poses; no interpolated movement",Vector2(43,144),13,Color("a7b9c9"))
	label(ui,"POLISHED CANDIDATE",Vector2(603,115),18,Color("eaba38"))
	label(ui,"23 entries · 11 articulated in-betweens · held release",Vector2(603,144),13,Color("eaba38"))
	var old_tex: Texture2D = load("res://Review/AttackPrototypes/Mavros_review_aligned.png")
	var polished_tex: Texture2D = load("res://Review/MavrosPolish/Mavros_polished_motion.png")
	assert(old_tex != null and polished_tex != null)
	previous = make_sprite(old_tex,4,2,Vector2(280,455),272.0)
	polished = make_sprite(polished_tex,6,4,Vector2(840,455),272.0)
	# Existing approved sweep cue appears exactly once on each release. The
	# stage is scaled to enlarged art but uses original natural-reach distance.
	create_fx_demo(profile,Vector2(280,325),3.5)
	create_fx_demo(profile,Vector2(840,325),3.5)
	previous_text=label(ui,"READY",Vector2(43,475),14,Color("a7b9c9"))
	polished_text=label(ui,"READY",Vector2(603,475),14,Color("eaba38"))
	panel(Vector2(29,530),Vector2(1094,140),Color("16212b"))
	label(ui,"AT ACTUAL BATTLE SPRITE SIZE  •  70px silhouette",Vector2(43,539),15,Color("a9bbc9"))
	label(ui,"Previous",Vector2(190,570),13,Color("a7b9c9"))
	label(ui,"Polished",Vector2(752,570),13,Color("eaba38"))
	previous_mini = make_sprite(old_tex,4,2,Vector2(302,655),70.0)
	polished_mini = make_sprite(polished_tex,6,4,Vector2(863,655),70.0)
	create_fx_demo(profile,Vector2(302,620),1.0)
	create_fx_demo(profile,Vector2(863,620),1.0)
	phase_text=label(ui,"",Vector2(30,684),14,Color("c8d4e1"))
	label(ui,"One visual release at .07s. Recovery keeps spear/feet anchored; large occlusion changes use real held key poses instead of warped art.",Vector2(30,707),12,Color("a9bbc9"))
	label(ui,"No copied assets or animations. No artwork installed. Next milestone: layered articulation or additional authored recovery keys.",Vector2(30,731),12,Color("a9bbc9"))
	print("MAVROS_POLISH_REVIEW_READY ",pace," cooldown=",cooldown)

func panel(p: Vector2,s: Vector2,col: Color) -> void:
	var rect:=ColorRect.new()
	rect.position=p;rect.size=s;rect.color=col;rect.z_index=-5
	add_child(rect)

func label(parent: Node,text: String,p: Vector2,size: int,col: Color) -> Label:
	var l:=Label.new()
	l.position=p;l.text=text
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",col)
	parent.add_child(l)
	return l

func make_sprite(tex:Texture2D,cols:int,rows:int,baseline_point:Vector2,height:float) -> Sprite2D:
	var s:=Sprite2D.new()
	s.texture=tex;s.hframes=cols;s.vframes=rows
	var factor:float=height/ART_HEIGHT
	s.scale=Vector2.ONE*factor
	s.position=baseline_point-Vector2(0,(BASELINE-CELL_H*.5)*factor)
	add_child(s)
	return s

func create_fx_demo(profile: CharacterData,p:Vector2,magnify:float) -> void:
	var stage:=Node2D.new()
	stage.position=p;stage.scale=Vector2.ONE*magnify
	add_child(stage)
	var src:=ReviewSource.new()
	src.character_data=profile
	stage.add_child(src)
	var dst:=Node2D.new()
	dst.position=Vector2(42.0,-3.0)
	stage.add_child(dst)
	fx_sources.append(src);fx_targets.append(dst)

func old_index(t:float)->int:
	var f:=0
	for i in range(OLD_START.size()):
		if t+0.00001>=OLD_START[i]:f=i
	return f

func new_index(t:float)->int:
	var f:=0
	for i in range(timeline.size()):
		if t+0.00001>=float(timeline[i]["time"]):f=i
	return f

func _process(delta:float)->void:
	if previous==null or polished==null or timeline.is_empty():return
	# Avoid the editor/texture-upload startup hitch advancing the first pose.
	if warmup_frames>0:
		warmup_frames-=1
		return
	elapsed+=delta
	if elapsed>=cooldown:
		elapsed=fmod(elapsed,cooldown)
		released=false
	var active:bool=elapsed<ATTACK_END
	var logical:float=clampf(elapsed,0.0,ATTACK_END)
	var a:int=old_index(logical) if active else 0
	var b:int=new_index(logical) if active else 0
	var cue_due:bool=not released and elapsed>=RELEASE and elapsed<ATTACK_END
	# Force the authored release art on that first render after the real .07
	# logical event, even if a graphical frame hitch skipped an intermediate.
	if cue_due:
		a=3
		b=9
	previous.frame=a;previous_mini.frame=a
	polished.frame=b;polished_mini.frame=b
	if cue_due:
		released=true
		# Same real approved FX function, once only, no Character.damage or timers.
		for i in range(fx_sources.size()):
			FX.melee(fx_sources[i],fx_targets[i])
		print("REVIEW_RELEASE logical=",snappedf(elapsed,.0001)," release_frame=",b+1," preview_panels=",fx_sources.size())
	var kind:String=str(timeline[b]["kind"])
	previous_text.text="%02d / 08  %s"%[a+1,"ATTACK" if active else "READY"]
	polished_text.text="%02d / 23  %s"%[b+1,kind.to_upper().replace("_"," ")] if active else "READY • SAME START/END POSE"
	phase_text.text="ATTACK CLOCK  %.3f s / %.2f s   |   %s"%[elapsed,cooldown,"ANTICIPATION" if elapsed<RELEASE else "FOLLOW THROUGH" if active else "READY / RECOVERY"]
	queue_redraw()

func _draw()->void:
	var p:=Vector2(576,693)
	var lane:=518.0
	draw_line(p,p+Vector2(lane,0),Color("364957"),3,true)
	draw_line(p,p+Vector2(lane*ATTACK_END/cooldown,0),Color("637d93"),3,true)
	var release_x:float=lane*RELEASE/cooldown
	draw_line(p+Vector2(release_x,-6),p+Vector2(release_x,6),Color("eaba38"),2,true)
	draw_circle(p+Vector2(lane*elapsed/cooldown,0),4,Color("eaba38"))

func _exit_tree()->void:
	Engine.time_scale=1.0
