extends Node2D
## Authored mesh bones over the original atlas crop, continuous texture coordinates.
## Attack/release and locomotion are purely presentational.
const TEX=preload("res://Art/Rigs/Solvyr/pose.png")
var mesh: Polygon2D
var rest := PackedVector2Array()
var triangles: Array[PackedInt32Array] = []
const CENTER := Vector2(220,220)
const SCALE := 70.0 / 420
func _ready() -> void:
	mesh=Polygon2D.new()
	mesh.texture=TEX
	var step:=10
	var n:=46
	for y in range(n):
		for x in range(n):
			rest.append(Vector2(mini(x*step,443),mini(y*step,443)))
	for y in range(n-1):
		for x in range(n-1):
			var i:=y*n+x
			triangles.append(PackedInt32Array([i,i+1,i+n+1,i+n]))
	mesh.uv=rest
	mesh.polygon=rest
	mesh.polygons=triangles
	add_child(mesh)
	configure_for_battle()
	pose(0.0,0.0,false)

func configure_for_battle() -> void:
	mesh.scale=Vector2.ONE*SCALE
	mesh.position=-CENTER*SCALE

func influence(p:Vector2, center:Vector2, radius:Vector2)->float:
	var d:=((p-center)/radius).length()
	return 1.0-smoothstep(0.45,1.0,d)

func rot_part(p:Vector2, joint:Vector2, angle:float, w:float)->Vector2:
	return ((p-joint).rotated(angle)+joint-p)*w

func pose(t:float,idle_clock:float,active:bool)->void:
	# Release at .07; recovery complete at .22.
	var wind:=sin(PI*clampf(t/.07,0.,1.)) if active and t<.07 else 0.
	var release:=1.0-smoothstep(.07,.22,t) if active and t>=.07 else 0.
	_deform(idle_clock,wind,release,0.,0.)

func locomotion_pose(run_clock:float,speed:float,weight:float,idle_clock:float)->void:
	_deform(idle_clock,0.,0.,run_clock*TAU*2.4,clampf(weight,0.,1.)*clampf(speed/80.,0.,1.2))

func _deform(clock:float,wind:float,release:float,phase:float,walk:float)->void:
	var out:=PackedVector2Array()
	var breathe:=sin(clock*3.) 
	for p in rest:
		var d:=Vector2.ZERO
		# Bow and near hand move together; string-hand anticipation draws back.
		var bow:=influence(p,Vector2(305,145),Vector2(75,154))
		d+=rot_part(p,Vector2(318,146),-.08*wind+.10*release,bow)
		d+=Vector2(4.*release, -3.*wind)*bow
		d+=Vector2(-12.*wind+10.*release,2.*wind)*influence(p,Vector2(178,123),Vector2(74,34))
		# Wing follows body with its own delayed sweep, not a sprite yaw.
		d+=rot_part(p,Vector2(178,155),.07*breathe-.10*wind+.14*release,influence(p,Vector2(98,106),Vector2(110,117)))
		d+=Vector2(-4.*breathe,2.*breathe)*influence(p,Vector2(96,266),Vector2(103,107))
		d+=Vector2(0.,-1.8*breathe-4.*walk*absf(sin(phase)))*influence(p,Vector2(212,180),Vector2(65,122))
		# Separate legs with opposing bend, attack stance keeps toe vertices fixed.
		d+=Vector2(11.*sin(phase)*walk,-9.*maxf(0.,sin(phase))*walk)*influence(p,Vector2(196,355),Vector2(31,75))
		d+=Vector2(-11.*sin(phase)*walk,-9.*maxf(0.,-sin(phase))*walk)*influence(p,Vector2(224,385),Vector2(34,63))
		out.append(p+d)
	mesh.polygon=out
