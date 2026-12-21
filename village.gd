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
var floating=false
var stick_origin=Vector2.ZERO
var dead_zone=9.0
var stick_hit_scale=1.0
var stick_scale=1.0
var stick_alpha=1.0
var stick := Vector2.ZERO

var district:Node3D
var sensitivity:=1.0
var aiming:=false
var sprint:=false
var runner=preload("res://systems/movement/run_control.gd").new()
var crouch:=false
var pace:=5.0
var look_scale:=1.0

func load_district(zone:String):
	if district:
		remove_child(district)
		district.queue_free()
	district=preload("res://district.gd").new()
	add_child(district)
	var builder=preload("res://scenery.gd").new(district)
	if zone=="VIL": builder.build()
	else: builder.region(zone)
	var env=get_viewport().world_3d.environment
	env.fog_density=.014 if zone in ["FOR","DAM"] else .006
	env.fog_light_color=Color("929fa8") if zone in ["DAM","PAS"] else Color("b3ad9f")
	sun.rotation_degrees=Vector3(-26,-52,0) if zone!="MIL" else Vector3(-19,33,0)

var sun := DirectionalLight3D.new()

func _ready():
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var atmosphere:=PanoramaSkyMaterial.new()
	atmosphere.panorama=load("res://art/horizon.jpg")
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
	load_district("VIL")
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

func safe_bounds() -> Rect2:
	var bounds=get_viewport().get_visible_rect()
	if OS.has_feature("android"):
		var safe=Rect2(DisplayServer.get_display_safe_area())
		if safe.has_area():
			var local=get_viewport().get_screen_transform().affine_inverse()*safe
			var clipped=bounds.intersection(local)
			if clipped.has_area(): return clipped
	return bounds

func stick_radius() -> float:
	return maxf(45,108*stick_scale*stick_hit_scale)

func center() -> Vector2:
	var s := get_viewport().get_visible_rect().size
	if floating and left!=-1 and not editing: return stick_origin
	var margin=stick_scale*97
	return (anchor*s).clamp(Vector2(margin,margin),Vector2(s.x*.5-margin,s.y-margin))

func draw_pads():
	var c := center()
	pads.modulate.a=stick_alpha
	pads.draw_set_transform(c,0,Vector2.ONE*stick_scale)
	c=Vector2.ZERO
	pads.draw_circle(c,91,Color(0,0,0,0.22))
	pads.draw_arc(c,91,0,TAU,64,Color.GOLD if editing else Color(1,1,1,0.55),3,true)
	pads.draw_circle(c+(Vector2.UP if runner.locked else stick)*63,34,Color(1,1,1,0.68))
	for i in range(4):
		var d := Vector2.UP.rotated(i*PI/2)
		pads.draw_line(c+d*74,c+d*83,Color.WHITE,3)

	if runner.armed or runner.locked:
		var label="Отпустить" if runner.armed else "Бег • Стоп"
		pads.draw_rect(Rect2(-65,-22,130,44),Color("181b1eed"))
		pads.draw_string(ThemeDB.fallback_font,Vector2(-65,7),label,HORIZONTAL_ALIGNMENT_CENTER,130,20,Color("ffc267"))

func reset_input():
	runner.cancel()
	sprint=false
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
			if edit.visible and edit.get_global_rect().has_point(e.position):
				return
			if left==-1 and floating and not editing and e.position.x<get_viewport().get_visible_rect().size.x*.5:
				stick_origin=e.position
				left=e.index
			elif left == -1 and e.position.distance_to(center()) <= stick_radius():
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
			player.rotate_y(-e.relative.x*.00349*sensitivity*look_scale)
			eye.rotation.x = clampf(eye.rotation.x-e.relative.y*.00297*sensitivity*look_scale,-1.45,1.45)
			return
	else:
		return
	if e.index == left:
		if editing:
			anchor = e.position/get_viewport().get_visible_rect().size
			anchor = center()/get_viewport().get_visible_rect().size
		else:
			var d:Vector2 = (e.position-center())/stick_scale
			stick = d.normalized()*clampf((d.length()-dead_zone)/(79-dead_zone),0,1)
	pads.queue_redraw()

func _physics_process(dt):
	var keys := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	keys += Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	if keys!=Vector2.ZERO and runner.locked:
		runner.cancel()
		pads.queue_redraw()
	var motion := Vector2.UP if runner.locked else (stick+keys).limit_length()
	var v := player.basis * Vector3(motion.x,0,motion.y)*pace
	player.velocity = Vector3(v.x,player.velocity.y-20*dt,v.z)
	player.move_and_slide()
	hud.text = "Перетащи круг слева" if editing else "Деревня   |   %d FPS" % Engine.get_frames_per_second()
