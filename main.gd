extends "res://village.gd"

const Equipment = preload("res://equipment.gd")
const Campaign = preload("res://campaign.gd")
const GOLD = Color("ffc669")
const MINT = Color("8ae6c6")
var game = Campaign.new()
var screen := "profiles"
var menu := CanvasLayer.new()
var column: VBoxContainer
var action: Button
var heal: Button
var shoot: Button
var pause_button: Button
var prompt: Label
var cross: Label
var actors := []
var boxes := []
var near := -1
var timer := 0.0
var note := ""
var flash := 0.0
var autosave := 0.0
var gun: Node3D


func _ready():
	super()
	add_child(menu)
	menu.layer = 5
	get_tree().auto_accept_quit = false
	get_tree().quit_on_go_back = false
	eye.far = 180
	hud.add_theme_color_override("font_outline_color", Color.BLACK)
	hud.add_theme_constant_override("outline_size",6)
	var prefs := ConfigFile.new()
	if prefs.load("user://display.cfg") == OK:
		sun.shadow_enabled = prefs.get_value("video","shadows",true)
	edit.add_theme_stylebox_override("normal",style(Color("203537dc")))
	edit.add_theme_stylebox_override("hover",style(Color("395856")))
	hud.add_theme_stylebox_override("normal",style(Color("101d21af")))
	hud.add_theme_constant_override("outline_size",2)
	pause_button = field_button("Пауза",Vector2(-201,18),pause_game)
	shoot = field_button("Огонь",Vector2(-226,-140),fire)
	shoot.add_theme_stylebox_override("normal",style(Color("bd722d")))
	heal = field_button("Гель",Vector2(-426,-104),use_gel)
	heal.add_theme_stylebox_override("disabled",style(Color("17252ac9")))
	heal.add_theme_color_override("font_disabled_color",Color("b1b8b4"))
	action = field_button("Обыскать",Vector2(-226,-228),search)
	prompt = Label.new()
	ui.add_child(prompt)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_font_size_override("font_size",22)
	prompt.add_theme_constant_override("outline_size",6)
	prompt.set_anchors_preset(Control.PRESET_CENTER_TOP)
	prompt.position = Vector2(get_viewport().get_visible_rect().size.x*0.5-380,92)
	prompt.size = Vector2(760,72)
	cross = Label.new()
	ui.add_child(cross)
	cross.text = "+"
	cross.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cross.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cross.add_theme_font_size_override("font_size",32)
	cross.add_theme_constant_override("outline_size",4)
	cross.set_anchors_preset(Control.PRESET_CENTER)
	cross.position = get_viewport().get_visible_rect().size*0.5-Vector2(24,48)
	cross.size = Vector2(48,96)
	build_landmarks()
	profiles()

func style(color:Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(8)
	s.content_margin_left = 18
	s.content_margin_right = 18
	return s

func button(title:String, callback:Callable, primary:=false) -> Button:
	var b := Button.new()
	b.text = title
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(160,54)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size",21)
	b.add_theme_stylebox_override("normal",style(Color("ffc669") if primary else Color("263f43")))
	b.add_theme_stylebox_override("hover",style(Color("ffdc99") if primary else Color("365658")))
	b.add_theme_stylebox_override("pressed",style(Color("507878")))
	if primary:
		b.add_theme_color_override("font_color",Color("132323"))
		b.add_theme_color_override("font_hover_color",Color("132323"))
	b.pressed.connect(callback)
	return b

func field_button(title:String,offset:Vector2,call:Callable) -> Button:
	var b := button(title,call)
	ui.add_child(b)
	b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT if offset.y < 0 else Control.PRESET_TOP_RIGHT)
	b.position = offset + get_viewport().get_visible_rect().size * Vector2(1,1 if offset.y < 0 else 0)
	b.size = Vector2(182,74)
	return b

func line(title:String,size:=22,color:=Color.WHITE,parent=null):
	var l := Label.new()
	l.text = title
	l.add_theme_font_size_override("font_size",size)
	l.modulate = color
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	(parent if parent else column).add_child(l)

func row() -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation",12)
	column.add_child(r)
	return r

func page(id:String,title:String):
	screen = id
	reset_input()
	ui.hide()
	menu.show()
	for child in menu.get_children():
		menu.remove_child(child)
		child.queue_free()
	var shade := ColorRect.new()
	shade.color = Color("07191cc9")
	menu.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center_box := CenterContainer.new()
	shade.add_child(center_box)
	center_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	var bg := style(Color("102427f9"))
	bg.content_margin_top = 25
	bg.content_margin_bottom = 25
	bg.content_margin_left = 36
	bg.content_margin_right = 36
	panel.add_theme_stylebox_override("panel",bg)
	center_box.add_child(panel)
	column = VBoxContainer.new()
	column.custom_minimum_size.x = 900
	column.add_theme_constant_override("separation",14)
	panel.add_child(column)
	line("GAME1    /    ДЕРЕВНЯ                                      ОФЛАЙН     •     0.2.1",18,MINT)
	line(title,38)

func profiles():
	page("profiles","Выберите профиль")
	for i in range(1,4):
		var preview = Campaign.new()
		var ok = preview.load_slot(i)
		var status := "Новый персонаж"
		if not ok: status = "Ошибка сохранения"
		elif not preview.raid.is_empty(): status = "Вылазка приостановлена"
		elif preview.data.revision: status = "Убежище    •    %d ₽    •    %d XP" % [preview.data.cash,preview.data.xp]
		var b := button("Профиль %d      /      %s" % [i,status],select.bind(i))
		b.disabled = not ok
		column.add_child(b)
	line("Прогресс сохраняется на этом устройстве",19,MINT)
	column.add_child(button("Закрыть игру",get_tree().quit))

func select(i:int):
	if not game.load_slot(i): return
	if game.raid.is_empty(): home()
	else:
		restore()
		paused()

func persist() -> bool:
	if game.save(): return true
	page("error","Не удалось сохранить игру")
	line("Освободите место и повторите запись.")
	column.add_child(button("Повторить",retry))
	return false

func retry():
	if persist():
		if game.raid.is_empty(): home()
		else: paused()

func home():
	var d = game.data
	page("home","Убежище   /   Профиль %d" % game.slot)
	line("%d ₽      •      %d XP      •      Выходы  %d      •      Потери  %d" % [d.cash,d.xp,d.wins,d.losses],24,GOLD)
	line(d.summary if d.summary else "Загляните к Доктору за первым поручением.",21,MINT)
	line(objective())
	var r := row()
	r.add_child(button("Доктор  •  Задания",doctor))
	r.add_child(button("Склад и торговля",store))
	line("В дорогу    /    Карабин с запасом патронов бесплатно    •    Гель ×%d" % d.packed,20)
	column.add_child(button("Начать вылазку    →    Деревня",begin,true))
	r = row()
	r.add_child(button("Профили",profiles))
	r.add_child(button("Сброс прогресса",resets))

func objective() -> String:
	var d = game.data
	if d.quest >= 5: return "Все пять поручений Деревни выполнены"
	if d.report: return "Отчёт готов  •  Вернитесь к Доктору"
	if not d.accepted: return "Свободный поиск  •  Собирайте припасы у жёлтых меток"
	if not game.raid.is_empty() and game.ready_for_report(1):
		return "Цель отмечена  •  " + ("Идите к дальнему выходу" if d.quest == 4 else "Эвакуируйтесь")
	return Campaign.TASKS[d.quest]

func doctor():
	page("doctor","Доктор   /   Деревня")
	var d = game.data
	var q:int = d.quest
	if q < 5:
		line("%02d    %s" % [q+1,Campaign.QUESTS[q]],28,GOLD)
		line(Campaign.TASKS[q])
		line("Награда    +%d ₽     +%d XP     +0,04 репутации" % [Campaign.REWARD[q],Campaign.XP[q]],21,MINT)
		var b := button("Сдать задание" if d.accepted else "Принять задание",quest,true)
		b.disabled = d.accepted and not (d.report or (q == 3 and d.stock[0] > 0))
		column.add_child(b)
	else: line("Спасибо за помощь. Деревня снова снабжена медикаментами.")
	line("Репутация   %.2f     •     Выполнено   %d / 5" % [q*0.04,q])
	column.add_child(button("В убежище",home))

func quest():
	game.quest_action()
	if persist(): home()

func store():
	var d = game.data
	page("store","Склад    /    %d ₽" % d.cash)
	for i in 4:
		var r := row()
		line("%s   ×%d" % [Campaign.ITEMS[i],d.stock[i]],21,Color.WHITE,r)
		if i < 2:
			var b := button("Купить  %d ₽" % Campaign.PRICE[i],trade.bind(i,true))
			b.disabled = d.cash < Campaign.PRICE[i]
			r.add_child(b)
		if i < 3:
			var b := button("Продать  %d ₽" % (Campaign.PRICE[i]/2),trade.bind(i,false))
			b.disabled = d.stock[i] == 0
			r.add_child(b)
	var pack := button("Вернуть гель на склад" if d.packed else "Взять гель в вылазку   •   +20 здоровья",pack_gel,true)
	pack.disabled = not d.packed and not d.stock[1]
	column.add_child(pack)
	column.add_child(button("В убежище",home))

func pack_gel():
	var d = game.data
	d.stock[1] += 1 if d.packed else -1
	d.packed = 1-d.packed
	if persist(): store()

func trade(i:int,buy:bool):
	game.trade(i,buy)
	if persist(): store()

func resets():
	page("reset","Сброс профиля %d" % game.slot)
	for i in 3:
		column.add_child(button(["Персонаж и задания","Убежище и склад","Весь профиль"][i],confirm.bind(i)))
	column.add_child(button("Отмена",home))

func confirm(i:int):
	page("confirm","Подтвердите сброс")
	line(["Будут сброшены задания, опыт и статистика.","Будут заменены деньги, склад и снаряжение.","Будет заменён весь текущий профиль."][i])
	column.add_child(button("Отмена",home,true))
	column.add_child(button("Подтверждаю сброс",wipe.bind(i)))

func wipe(i:int):
	var defaults = game.dict_default()
	if i != 1:
		for k in ["quest","accepted","report","xp","wins","losses"]: game.data[k] = defaults[k]
	if i != 0:
		for k in ["cash","stock","packed"]: game.data[k] = defaults[k]
	game.data.summary = ""
	if persist(): home()

func model(parent:Node3D,pos:Vector3,dimensions:Vector3,color:String) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = dimensions
	mesh.mesh = shape
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	mesh.material_override = mat
	parent.add_child(mesh)
	mesh.position = pos
	return mesh

func sign_at(pos:Vector3,title:String,color:Color) -> Label3D:
	var l := Label3D.new()
	add_child(l)
	l.text = title
	l.modulate = color
	l.position = pos
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 56
	l.outline_size = 14
	l.pixel_size = 0.0045
	l.visibility_range_end = 17
	return l

func build_landmarks():
	for i in 3:
		var p = Campaign.POINTS[i]
		var crate := Node3D.new()
		add_child(crate)
		crate.position = p
		Equipment.new(crate).chest()
		boxes.append(crate)
		sign_at(p+Vector3.UP*2.7,Campaign.SITES[i],GOLD)
		var e = Campaign.EXITS[i]
		model(self,e+Vector3.UP*0.055,Vector3(4,0.02,4),"4c997c")
		for x in [-2,2]:
			model(self,e+Vector3(x,1.5,0),Vector3(0.13,3,0.13),"75e5ad")
		sign_at(e+Vector3.UP*3.3,Campaign.GATES[i],MINT)
	# Clinic cross and orchard
	model(self,Vector3(-5.8,2.4,2),Vector3(0.1,1.2,0.35),"e34436")
	model(self,Vector3(-5.8,2.4,2),Vector3(0.1,0.35,1.2),"e34436")
	gun = Node3D.new()
	eye.add_child(gun)
	Equipment.new(gun).rifle()
	gun.position = Vector3(.195,-.315,-.195)
	gun.rotation.y = .155

func spawn_actor(i:int):
	var a := CharacterBody3D.new()
	add_child(a)
	a.position = game.raid.enemies[i].pos
	a.set_meta("index",i)
	var col := CollisionShape3D.new()
	col.shape = CapsuleShape3D.new()
	a.add_child(col)
	Equipment.new(a).guard(i==2)
	var tag = sign_at(Vector3.ZERO,"",Color("ff946b"))
	tag.reparent(a,false)
	tag.position = Vector3.UP*1.18
	tag.pixel_size = .0028
	tag.visibility_range_begin = 2.8
	tag.visibility_range_end = 12
	tag.name = "Tag"
	actors.append(a)
	update_actor(i)

func update_actor(i:int):
	var a = actors[i]
	var hp = game.raid.enemies[i].hp
	a.visible = hp > 0
	a.collision_layer = 1 if hp > 0 else 0
	a.collision_mask = a.collision_layer
	a.get_node("Tag").text = ("Староста" if i==2 else "Дозорный") + "  %d" % hp

func begin():
	if game.start() and persist():
		restore()
		resume()

func restore():
	var r = game.raid
	player.position = r.pos
	player.rotation.y = r.yaw
	player.velocity = Vector3.ZERO
	eye.rotation.x = r.pitch
	for a in actors:
		remove_child(a)
		a.queue_free()
	actors.clear()
	for i in r.enemies.size(): spawn_actor(i)
	for i in 3: boxes[i].visible = not r.taken[i]
	timer = 0
	flash = 0
	autosave = 0
	near = -1
	action.hide()

func resume():
	screen = "raid"
	menu.hide()
	ui.show()
	reset_input()
	edit.position = Vector2(get_viewport().get_visible_rect().size.x-407,22)

func snapshot():
	var r = game.raid
	r.pos = player.position
	r.yaw = player.rotation.y
	r.pitch = eye.rotation.x
	return persist()

func pause_game():
	if screen != "raid": return
	if editing: toggle_edit()
	if snapshot(): paused()

func paused():
	page("pause","Пауза    /    Деревня")
	line(objective(),23,GOLD)
	line("Рюкзак    •    " + contents())
	line("Слева движение, справа обзор. На ПК — WASD, перетаскивание и F.",19)
	line("Жёлтые ящики — добыча. Зелёная площадка — выход за 5 секунд.",19,MINT)
	var options := row()
	options.add_child(button("Продолжить",resume,true))
	options.add_child(button("Тени   •   " + ("Вкл" if sun.shadow_enabled else "Выкл"),toggle_shadows))
	column.add_child(button("Сохранить и выйти к профилям",profiles))
	column.add_child(button("Прервать вылазку",abandon))

func toggle_shadows():
	sun.shadow_enabled = not sun.shadow_enabled
	var prefs := ConfigFile.new()
	prefs.set_value("video","shadows",sun.shadow_enabled)
	prefs.save("user://display.cfg")
	paused()

func contents() -> String:
	var list := PackedStringArray()
	for i in 4:
		if game.raid.bag[i]: list.append("%s ×%d" % [Campaign.ITEMS[i],game.raid.bag[i]])
	return ", ".join(list) if list.size() else "Пусто"

func abandon():
	page("abandon","Прервать вылазку?")
	line("Будет потерян рюкзак и прогресс этой вылазки.")
	line(contents(),20,GOLD)
	column.add_child(button("Назад",paused,true))
	column.add_child(button("Признать гибель",finish.bind(false)))

func finish(success:bool):
	if game.finish(success) and persist(): home()

func _notification(what):
	if not is_node_ready(): return
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		pause_game()
	if what in [NOTIFICATION_WM_GO_BACK_REQUEST,NOTIFICATION_WM_CLOSE_REQUEST]:
		if screen == "raid": pause_game()
		elif screen != "error": get_tree().quit()

func _input(e):
	if screen != "raid": return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE: pause_game()
			KEY_F: fire()
			KEY_E: search()
			KEY_H: use_gel()
		return
	if editing:
		super(e)
		return
	if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT and not OS.has_feature("mobile"):
		player.rotate_y(-e.relative.x*0.004)
		eye.rotation.x = clampf(eye.rotation.x-e.relative.y*0.004,-1.45,1.45)
	if e is InputEventScreenTouch and e.pressed:
		for b in [pause_button,shoot,action,heal]:
			if b.visible and b.get_global_rect().has_point(e.position): return
	super(e)

func toast(message:String):
	note = message
	timer = 1.8

func search():
	if screen != "raid" or near < 0: return
	var r = game.raid
	if game.data.accepted and game.data.quest == 4 and near == 2 and not r.visited[0]:
		toast("Сначала отметьтесь у медпункта")
		return
	game.search(near)
	boxes[near].hide()
	var items = r.loot[near]
	toast("%s   +   %s" % [Campaign.ITEMS[items[0]],Campaign.ITEMS[items[1]]])
	near = -1
	action.hide()
	snapshot()

func use_gel():
	if screen != "raid": return
	var r = game.raid
	if r.hp < 100 and r.bag[1] > 0:
		r.bag[1] -= 1
		r.hp = mini(100,r.hp+20)
		snapshot()

func hit(from:Vector3,to:Vector3,body:CharacterBody3D):
	var query := PhysicsRayQueryParameters3D.create(from,to,1,[body.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query).get("collider")

func fire():
	if screen != "raid" or editing: return
	var r = game.raid
	if r.cool > 0 or r.reload > 0: return
	r.cool = 0.19
	r.shots -= 1
	if not r.shots: r.reload = 1.6
	var target = hit(eye.global_position,eye.global_position-eye.global_basis.z*65,player)
	if target and target.has_meta("index"):
		var i = target.get_meta("index")
		var enemy = r.enemies[i]
		if enemy.hp <= 0: return
		enemy.hp -= 30
		update_actor(i)
		toast("Попадание   −30" if enemy.hp > 0 else "Угроза устранена")
		if enemy.hp <= 0 and i == 2:
			r.bag[3] += 1
			toast("Получена пломба Старосты")
			snapshot()

func advance_ai(dt:float):
	var r = game.raid
	for i in actors.size():
		var a = actors[i]
		var enemy = r.enemies[i]
		if enemy.hp <= 0: continue
		var distance = a.position.distance_to(player.position)
		var seen:bool = distance <= 14 and hit(a.position+Vector3.UP*0.4,player.position,a) == player
		a.get_node("Tag").visible = seen
		var stride := sin(r.elapsed*9.0)*.39 if seen and distance>3 else 0.0
		a.get_node("LeftLeg").rotation.x = stride
		a.get_node("RightLeg").rotation.x = -stride
		if not seen: continue
		a.look_at(Vector3(player.position.x,a.position.y,player.position.z))
		if distance > 3:
			a.velocity = -a.basis.z*1.9
			a.move_and_slide()
			enemy.pos = a.position
		enemy.cool -= dt
		if enemy.cool <= 0:
			enemy.cool = 2.2
			r.hp -= 20 if i == 2 else 10
			flash = 0.4

func _physics_process(dt):
	if screen != "raid": return
	if editing:
		hud.text = "Перетащите круг слева"
		return
	super(dt)
	var r = game.raid
	r.elapsed += dt
	timer -= dt
	flash -= dt
	r.cool = maxf(r.cool-dt,0)
	var reload_phase := sin(maxf(r.reload,0)*PI/1.6)
	gun.rotation.x = r.cool*.39-reload_phase*.32
	gun.rotation.z = -.48*reload_phase
	gun.position.y = -.315 + sin(r.elapsed*10)*minf(player.velocity.length(),5)*.0015
	if r.reload > 0:
		r.reload -= dt
		if r.reload <= 0: r.shots = 12
	advance_ai(dt)
	if r.hp <= 0:
		finish(false)
		return
	near = -1
	var gate := -1
	var hint:String = objective()
	if game.data.accepted and not game.data.report:
		var q = game.data.quest
		var targets = [[0],[1,2],[2],[],[0,2]][q]
		for target in targets:
			if not r.visited[target]:
				hint = direction(Campaign.POINTS[target],Campaign.SITES[target])
				break
		if game.ready_for_report(1):
			var dest := 1 if q==4 or player.position.z < -13 else 0
			hint = direction(Campaign.EXITS[dest],Campaign.GATES[dest])
	var foot := Vector3(player.position.x,0,player.position.z)
	for i in 3:
		if not r.taken[i] and foot.distance_to(Campaign.POINTS[i]) < 3.2: near = i
		var delta = foot-Campaign.EXITS[i]
		if absf(delta.x)<=2 and absf(delta.z)<=2:
			if i==2 and not r.visited[2]: hint = "Калитка закрыта  •  Проверьте правление"
			else: gate = i
	if gate != r.exit:
		r.exit = gate
		r.seconds = 0.0
	if gate >= 0:
		r.seconds += dt
		hint = "Эвакуация   %.1f с   •   Оставайтесь в зоне" % (5.0-r.seconds)
		if r.seconds >= 5:
			finish(true)
			return
	action.visible = near >= 0
	if near >= 0: action.text = Campaign.SITES[near]
	shoot.text = "Перезарядка" if r.reload>0 else "Огонь   %d" % r.shots
	heal.text = "Гель   ×%d" % r.bag[1]
	heal.disabled = r.bag[1]==0 or r.hp>=100
	hud.text = "Деревня   /   HP %d    •    %d FPS" % [r.hp,Engine.get_frames_per_second()]
	hud.modulate = Color.SALMON if flash>0 or r.hp<35 else Color.WHITE
	prompt.text = hint+"\n"+(note if timer>0 else "Юг  %d м      •      Дальний выход  %d м" % [foot.distance_to(Campaign.EXITS[0]),foot.distance_to(Campaign.EXITS[1])])
	autosave += dt
	if autosave >= 10:
		autosave = 0
		snapshot()

func direction(pos:Vector3,title:String) -> String:
	var local := player.to_local(pos)
	var angle := atan2(local.x,-local.z)
	var bearing := "прямо"
	if absf(angle)>2.6: bearing = "позади"
	elif absf(angle)>0.25: bearing = "справа" if angle>0 else "слева"
	return "%s   •   %s   •   %d м" % [title,bearing,roundi(Vector2(local.x,local.z).length())]
