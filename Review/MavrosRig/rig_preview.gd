extends Node2D
const RIG=preload("res://Review/MavrosRig/mavros_rig.gd")
const OLD_TEXTURE=preload("res://Art/Animations/Lepidra/MavrosAttack/Mavros_polished_motion.png")
const OLD_TIMES=[0.0,0.0073333333,0.0146666667,0.022,0.03,0.038,0.046,0.054,0.062,0.07,0.086,0.0946666667,0.1033333333,0.112,0.1233333333,0.1346666667,0.146,0.1573333333,0.1686666667,0.18,0.189,0.198,0.207]
const BASELINE=430.0
const CELL_HEIGHT=460.0
const RELEASE=0.07
const RECOVERY=0.22
const COOLDOWN=0.95
var panels: Array[Dictionary]=[]
var study: bool=false
var frames:=0
var wall_clock:=0.0
var releases:=[0,0]

func _ready()->void:
	RenderingServer.set_default_clear_color(Color("121c27"))
	study=OS.get_cmdline_user_args().has("study")
	var canvas:=CanvasLayer.new()
	add_child(canvas)
	_label(canvas,"NESTSWARM / ARTICULATED MAVROS RIG PROOF",Vector2(24,15),25,Color("f4ce68"))
	_label(canvas,"REVIEW ONLY  •  actual approved source pixels, 19 independent layers, no stat/gameplay change",Vector2(24,51),15,Color("c1d0dc"))
	var titles: Array=["CURRENT 23-ENTRY SPRITE • 30% STUDY","NEW ARTICULATED RIG • 30% STUDY"] if study else ["NEW RIG • NORMAL PACE","NEW RIG • 75% PACE"]
	for i in range(2):
		var left:=24.0+float(i)*560.0
		_panel(Vector2(left,92),Vector2(536,420),Color("1b2a38"))
		_panel(Vector2(left,528),Vector2(536,152),Color("1b2a38"))
		_label(canvas,titles[i],Vector2(left+15,104),18,Color("f4ce68") if i==1 else Color("c1d0dc"))
		_label(canvas,"56px live arena figure scale • same pose clock",Vector2(left+15,540),14,Color("afc5d5"))
		_label(canvas,"FOOT BASELINE",Vector2(left+15,479),11,Color("7791a7"))
		var live: bool=not study or i==1
		var big: Node2D=_make_figure(live,Vector2(left+268,470),282.0)
		var mini: Node2D=_make_figure(live,Vector2(left+268,663),56.0)
		var text:=_label(canvas,"",Vector2(left+15,493),14,Color("c1d0dc"))
		var timing:=_label(canvas,"",Vector2(left+15,660),12,Color("c1d0dc"))
		var pace: float=0.3 if study else 1.0 if i==0 else 0.75
		panels.append({"big":big,"mini":mini,"status":text,"timing":timing,"pace":pace,"clock":0.0,"released":false,"live":live})
	_label(canvas,"Actual attack timing: 0.07s release • 0.22s pose window • 0.95s base cooldown. Timing indicator only; no damage.",Vector2(24,696),14,Color("afc5d5"))
	_label(canvas,"Rig: two-bone hand/foot IK, fixed spear grip, independent limb, wing, coat and head pivots. No art installed.",Vector2(24,724),13,Color("afc5d5"))
	print("RIG_VISUAL_READY study=",study)

func _panel(p:Vector2,size:Vector2,c:Color)->void:
	var rect:=ColorRect.new()
	rect.position=p;rect.size=size;rect.color=c;rect.z_index=-100
	add_child(rect)

func _label(parent:Node,t:String,p:Vector2,font_size:int,c:Color)->Label:
	var l:=Label.new()
	l.text=t;l.position=p
	l.add_theme_font_size_override("font_size",font_size)
	l.add_theme_color_override("font_color",c)
	parent.add_child(l)
	return l

func _make_figure(live:bool,point:Vector2,height:float)->Node2D:
	var factor:=height/390.0
	if live:
		var r=RIG.new()
		r.scale=Vector2.ONE*factor
		r.position=point-Vector2(280.0,BASELINE)*factor
		add_child(r)
		return r
	var s:=Sprite2D.new()
	s.texture=OLD_TEXTURE;s.hframes=6;s.vframes=4
	s.scale=Vector2.ONE*factor
	s.position=point-Vector2(0.0,BASELINE-CELL_HEIGHT*.5)*factor
	add_child(s)
	return s

func _old_frame(t:float)->int:
	var result:=0
	for i in range(OLD_TIMES.size()):
		if t+0.000001>=float(OLD_TIMES[i]): result=i
	return result

func _process(delta:float)->void:
	if panels.is_empty():return
	frames+=1
	if frames<5:return
	wall_clock+=delta
	for i in range(panels.size()):
		var p:=panels[i]
		p.clock+=delta*float(p.pace)
		if float(p.clock)>=COOLDOWN:
			p.clock=fmod(float(p.clock),COOLDOWN);p.released=false
		var t:float=float(p.clock)
		var active:=t<RECOVERY
		var due:bool=not bool(p.released) and t>=RELEASE and active
		if due:
			p.released=true
			releases[i]+=1
			print("RIG_RELEASE panel=",i," pace=",p.pace," logical=",snappedf(t,.0001)," pose=",RELEASE)
		# Present exact release on first sampled frame crossing the existing
		# logical event. Follow-through continues on unmodified logical clock.
		var sample:=RELEASE if due else t
		if p.live:
			p.big.pose(sample,wall_clock*float(p.pace),active)
			p.mini.pose(sample,wall_clock*float(p.pace),active)
			p.status.text=p.big.phase
		else:
			p.big.frame=_old_frame(sample) if active else 0
			p.mini.frame=p.big.frame
			p.status.text="APPROVED SPRITE / FRAME %02d" % (p.big.frame+1)
		p.timing.text="Clock %.3fs  |  %s" % [t,"RELEASE" if due else "ATTACK" if active else "READY"]
	queue_redraw()

func _draw()->void:
	for i in range(panels.size()):
		var left:=24.0+float(i)*560.0
		var a:=Vector2(left+15,470)
		draw_line(a,a+Vector2(506,0),Color("456175"),1.0,true)
		var lane:=Vector2(left+244,666)
		draw_line(lane,lane+Vector2(266,0),Color("476071"),3.0,true)
		draw_line(lane,lane+Vector2(266*RECOVERY/COOLDOWN,0),Color("86a2b8"),3.0,true)
		var r:=lane.x+266*RELEASE/COOLDOWN
		draw_line(Vector2(r,lane.y-5),Vector2(r,lane.y+5),Color("f4ce68"),2.0,true)
		draw_circle(lane+Vector2(266*float(panels[i].clock)/COOLDOWN,0),4.0,Color("f4ce68"))
