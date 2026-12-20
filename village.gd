extends Node3D
var ui: CanvasLayer
var player := CharacterBody3D.new()
var eye := Camera3D.new()
var hud := Label.new()
var left := -1
var right := -1
var editing := false
var anchor := Vector2(0.135,0.76)
var edit := Button.new()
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
	if color == "65808b":
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.55,0.78,0.88,0.19)
		mat.roughness = 0.14
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
				var w := p+Vector3(0,0,s*4)
				for k in [-1,1]:
					block(w+Vector3(k*2,1.5,0),Vector3(2,3,0.3),"bb9872")
					block(w+Vector3(k*0.95,1.6,0),Vector3(0.1,1.4,0.32),"493c32")
					block(w+Vector3(0,1.6+k*0.65,0),Vector3(1.8,0.1,0.32),"493c32")
				block(w+Vector3.UP*0.45,Vector3(2,0.9,0.3),"bb9872")
				block(w+Vector3.UP*2.65,Vector3(2,0.7,0.3),"bb9872")
				block(w+Vector3.UP*1.6,Vector3(1.8,1.2,0.025),"65808b")
				block(w+Vector3.UP*1.6,Vector3(0.07,1.2,0.15),"493c32")
				block(p+Vector3(-side*3,1.5,s*2.5),Vector3(0.3,3,3),"c4a27c")
			block(p+Vector3(0,3.2,0),Vector3(7,0.4,9),"454e52")
			block(p+Vector3(1.6,4.2,2),Vector3(0.65,2,0.65),"804939")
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
	ui = CanvasLayer.new()
	add_child(ui)
	ui.add_child(hud)
	hud.position = Vector2(48,24)
	hud.add_theme_font_size_override("font_size",24)

	ui.add_child(pads)
	pads.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pads.draw.connect(draw_pads)
	get_viewport().size_changed.connect(reset_input)

	var cfg := ConfigFile.new()
	if cfg.load("user://controls.cfg") == OK:
		anchor = cfg.get_value("hud","stick",anchor)
	ui.add_child(edit)
	edit.text = "Джойстик"
	edit.size = Vector2(190,64)
	edit.add_theme_font_size_override("font_size",22)
	edit.pressed.connect(toggle_edit)
	reset_input()

func toggle_edit():
	editing = not editing
	edit.text = "Сохранить" if editing else "Джойстик"
	reset_input()
	if not editing:
		var cfg := ConfigFile.new()
		cfg.set_value("hud","stick",anchor)
		cfg.save("user://controls.cfg")

func center() -> Vector2:
	var s := get_viewport().get_visible_rect().size
	return (anchor*s).clamp(Vector2(115,170),Vector2(s.x*0.5-105,s.y-115))

func draw_pads():
	var c := center()
	pads.draw_circle(c,91,Color(0,0,0,0.22))
	pads.draw_arc(c,91,0,TAU,64,Color.GOLD if editing else Color(1,1,1,0.55),3,true)
	pads.draw_circle(c+stick*63,34,Color(1,1,1,0.68))
	for i in range(4):
		var d := Vector2.UP.rotated(i*PI/2)
		pads.draw_line(c+d*74,c+d*83,Color.WHITE,3)

func reset_input():
	left = -1
	right = -1
	stick = Vector2.ZERO
	edit.position = Vector2(get_viewport().get_visible_rect().size.x-407,22)
	pads.queue_redraw()

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		reset_input()

func _input(e):
	if e is InputEventScreenTouch:
		if e.pressed:
			if edit.get_global_rect().has_point(e.position):
				return
			if left == -1 and e.position.distance_to(center()) < 128:
				left = e.index
			elif not editing and right == -1 and e.position.x >= get_viewport().get_visible_rect().size.x*0.5:
				right = e.index
		elif e.index == left:
			left = -1
			stick = Vector2.ZERO
		elif e.index == right:
			right = -1
	elif e is InputEventScreenDrag:
		if e.index == right:
			player.rotate_y(-e.relative.x*0.004)
			eye.rotation.x = clampf(eye.rotation.x-e.relative.y*0.004,-1.45,1.45)
			return
	else:
		return
	if e.index == left:
		if editing:
			anchor = e.position/get_viewport().get_visible_rect().size
			anchor = center()/get_viewport().get_visible_rect().size
		else:
			var d:Vector2 = e.position-center()
			stick = d.normalized()*clampf((d.length()-9)/70,0,1)
	pads.queue_redraw()

func _physics_process(dt):
	var keys := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	keys += Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	var motion := (stick+keys).limit_length()
	var v := player.basis * Vector3(motion.x,0,motion.y)*5
	player.velocity = Vector3(v.x,player.velocity.y-20*dt,v.z)
	player.move_and_slide()
	hud.text = "Перетащи круг слева" if editing else "Деревня   |   %d FPS" % Engine.get_frames_per_second()
