extends Node3D
var player := CharacterBody3D.new()
var eye := Camera3D.new()
var hud := Label.new()
var left := -1
var right := -1
var origin := Vector2.ZERO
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

func _input(e):
	if e is InputEventScreenTouch:
		if e.pressed:
			if e.position.x < get_viewport().get_visible_rect().size.x/2:
				left = e.index
				origin = e.position
			else:
				right = e.index
		elif e.index == left:
			left = -1
			stick = Vector2.ZERO
		elif e.index == right:
			right = -1
	elif e is InputEventScreenDrag:
		if e.index == left:
			stick = ((e.position-origin)/110.0).limit_length()
		elif e.index == right:
			player.rotate_y(-e.relative.x*0.004)
			eye.rotation.x = clampf(eye.rotation.x-e.relative.y*0.004,-1.45,1.45)

func _physics_process(dt):
	var v := player.basis * Vector3(stick.x,0,stick.y)*5
	player.velocity = Vector3(v.x,player.velocity.y-20*dt,v.z)
	player.move_and_slide()
	hud.text = "Game1   •   Деревня   |   %d FPS   |   Слева: ходьба    Справа: обзор" % Engine.get_frames_per_second()
