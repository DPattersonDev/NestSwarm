extends Node2D
var rigs: Array[Node2D] = []
var t := 0.0
func _ready() -> void:
	for i in range(3):
		var label := Label.new()
		label.text = ["NYZARA / CLAW", "VELTRIX / AIM", "BRONTIS / GUARD"][i]
		label.position = Vector2(100+365*i,345)
		add_child(label)
	var caption := Label.new()
	caption.text = "CUTOUT MOTION STUDY / enlarged and battlefield-size / review only"
	caption.position = Vector2(55,55)
	add_child(caption)
	for i in range(3):
		var h: String = ["Nyzara","Veltrix","Brontis"][i]
		for row in range(2):
			var r := Node2D.new()
			r.set_script(load("res://Art/Rigs/"+h+"/rig.gd"))
			r.position = Vector2(195+365*i,320+255*row)
			r.scale = Vector2.ONE*(3.0 if row == 0 else 1.0)
			add_child(r)
			rigs.append(r)
func _process(delta: float) -> void:
	t+=delta
	var q := fposmod(t,3.0)
	for r in rigs:
		if q<1.6:
			r.locomotion_pose(q,80.0,1.0, t)
		else:
			r.pose(fposmod(q-1.6,.6),t,true)
