extends Node3D
var player := CharacterBody3D.new()
var eye := Camera3D.new()
var hud := Label.new()
var left := -1
var right := -1
var aim := Vector2.ZERO
var pads := Control.new()
var stick := Vector2.ZERO

func block(pos: Vector3, size: Vector3, color: String):
	var body := StaticBody3D.new()
	add_child(body)
	body.position = pos
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	mesh.material_override = mat
	body.add_child(mesh)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)

func _ready():
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("a6c1cb")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.48
	get_viewport().world_3d.environment = env
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-48,-35,0)
	sun.shadow_enabled = true
	block(Vector3(0,-0.5,0),Vector3(250,1,250),"868557")
	block(Vector3(0,0,0),Vector3(7,0.04,250),"a59275")
	for side in [-1,1]:
		block(Vector3(side*124,1,0),Vector3(1,2,250),"62594b")
		block(Vector3(0,1,side*124),Vector3(250,2,1),"62594b")
		for i in range(-3,4):
			var p := Vector3(side*9,0,i*16)
			block(p+Vector3(side*3,1.5,0),Vector3(0.3,3,8),"ac805e")
			for s in [-1,1]:
				block(p+Vector3(0,1.5,s*4),Vector3(6,3,0.3),"bb9872")
				block(p+Vector3(-side*3,1.5,s*2.5),Vector3(0.3,3,3),"c4a27c")
			block(p+Vector3(0,3.2,0),Vector3(7,0.4,9),"454e52")
			block(p+Vector3(1.6,4.2,2),Vector3(0.65,2,0.65),"804939")
			for end in [-1,1]:
				block(p+Vector3(0,1.65,end*4.18),Vector3(2,1.35,0.09),"493c32")
				for pane in [-1,1]:
					block(p+Vector3(pane*0.46,1.65,end*4.24),Vector3(0.8,1.12,0.05),"65808b")
		for i in range(35):
			var p := Vector3(side*(18+i*17%82),0,i*6-102)
			block(p+Vector3.UP*2,Vector3(0.6,4,0.6),"634934")
			block(p+Vector3.UP*5,Vector3(3,4,3),"475f46")
	add_child(player)
	player.position = Vector3(0,1.1,10)
	var col := CollisionShape3D.new()
	col.shape = CapsuleShape3D.new()
	player.add_child(col)
	player.add_child(eye)
	eye.position.y = 0.65
	var ui := CanvasLayer.new()
	add_child(ui)
	ui.add_child(hud)
	hud.position = Vector2(48,24)
	hud.add_theme_font_size_override("font_size",24)

	ui.add_child(pads)
	pads.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pads.draw.connect(draw_pads)
	get_viewport().size_changed.connect(reset_input)

func center(n:int) -> Vector2:
	var s := get_viewport().get_visible_rect().size
	return Vector2(180 if n == 0 else s.x-180,s.y-165)

func draw_pads():
	for n in range(2):
		var c := center(n)
		var d := stick if n == 0 else aim
		pads.draw_circle(c,100,Color(0,0,0,0.23))
		pads.draw_arc(c,100,0,TAU,64,Color(1,1,1,0.75),3,true)
		pads.draw_circle(c+d*67,33,Color(1,1,1,0.78))

func reset_input():
	left = -1
	right = -1
	stick = Vector2.ZERO
	aim = Vector2.ZERO
	pads.queue_redraw()

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		reset_input()

func axis(delta_pos:Vector2) -> Vector2:
	return delta_pos.normalized()*clampf((delta_pos.length()-10)/72.0,0,1)

func _input(e):
	if e is InputEventScreenTouch:
		if e.pressed:
			if left == -1 and e.position.distance_to(center(0)) < 135:
				left = e.index
				stick = axis(e.position-center(0))
			elif right == -1 and e.position.distance_to(center(1)) < 135:
				right = e.index
				aim = axis(e.position-center(1))
		elif e.index == left:
			left = -1
			stick = Vector2.ZERO
		elif e.index == right:
			right = -1
			aim = Vector2.ZERO
	elif e is InputEventScreenDrag:
		if e.index == left:
			stick = axis(e.position-center(0))
		elif e.index == right:
			aim = axis(e.position-center(1))
	else:
		return
	pads.queue_redraw()

func _physics_process(dt):
	player.rotate_y(-aim.x*aim.length()*2.8*dt)
	eye.rotation.x = clampf(eye.rotation.x-aim.y*aim.length()*1.9*dt,-1.45,1.45)
	var v := player.basis * Vector3(stick.x,0,stick.y)*5
	player.velocity = Vector3(v.x,player.velocity.y-20*dt,v.z)
	player.move_and_slide()
	hud.text = "Деревня   |   %d FPS" % Engine.get_frames_per_second()
