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

func glass(pos:Vector3):
	var pane := MeshInstance3D.new()
	pane.mesh = BoxMesh.new()
	pane.mesh.size = Vector3(1.8,1.2,.025)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(.43,.64,.72,.28)
	mat.roughness = .18
	pane.material_override = mat
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pane)
	pane.position = pos
	collider(pos,pane.mesh.size)

func collider(pos:Vector3,size:Vector3):
	var body := StaticBody3D.new()
	add_child(body)
	body.position = pos
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)

var sun := DirectionalLight3D.new()

func _ready():
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var atmosphere := ProceduralSkyMaterial.new()
	atmosphere.sky_top_color = Color("336394")
	atmosphere.sky_horizon_color = Color("eee7d7")
	atmosphere.ground_horizon_color = Color("d3c6aa")
	atmosphere.sky_curve = .37
	env.sky.sky_material = atmosphere
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c3d2e0")
	env.ambient_light_energy = .51
	env.fog_enabled = true
	env.fog_light_color = Color("bbc6c9")
	env.fog_density = .004
	env.fog_sky_affect = .18
	get_viewport().world_3d.environment = env
	add_child(sun)
	sun.rotation_degrees = Vector3(-32,-52,0)
	sun.light_color = Color("ffe0b7")
	sun.light_energy = .72
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 32
	sun.shadow_normal_bias = 1.2
	preload("res://scenery.gd").new(self).build()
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
