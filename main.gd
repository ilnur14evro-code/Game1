extends "res://village.gd"

const Layouts=preload("res://ui/layouts.gd")
const ItemArt=preload("res://ui/item_art.gd")
const Equipment = preload("res://equipment.gd")
const Campaign = preload("res://campaign.gd")
const GOLD = Color("e9b263")
const MINT = Color("c4c6bf")
var game = Campaign.new()
var screen := "profiles"
var menu := CanvasLayer.new()
var column: VBoxContainer
var prompt: Label
var actors := []
var boxes := []
var near := -1
var timer := 0.0
var note := ""
var flash := 0.0
var autosave := 0.0
var gun: Node3D
var cover=preload("res://systems/combat/cover.gd").new()
var weapon_view=preload("res://systems/camera/weapon_view.gd").new()


const C=preload("res://catalog.gd")
var overlay=preload("res://hud.gd").new()
var options={"quality":1,"cap":60,"gyro":0,"shadows":true,"sensitivity":1.0,"aim_sensitivity":.55,"fov":75.0,"sway":1.0,"scale":1.0,"alpha":.88,"layout":{},"sizes":{},"opacity":{},"touch":{},"secondary":true,"floating":false,"dead_zone":9.0,"auto_run":false,"run_threshold":.93,"run_lock":false,"profiles":{},"profile":2,"fps":false,"volume":.6}
var fingers:={}
var held:=false
var loaded:="VIL"
var lamp:=SpotLight3D.new()
var sound:=AudioStreamPlayer.new()
var cache_batch:MultiMeshInstance3D
var station:=-1
var shop_id:=1


var before_layout:={}
var selected_control="fire"
var before_anchor:=Vector2.ZERO

var last_motion:=0.0
var gait:=0.0
var fatigue_stop:=false
var moving:=false
var editor_bar=preload("res://ui/hud_editor.gd").new()

func _ready():
	super()
	add_child(menu)
	menu.layer=5
	get_tree().quit_on_go_back=false
	get_tree().auto_accept_quit=false
	hud.hide()
	edit.hide()
	edit.pressed.disconnect(toggle_edit)
	overlay.scene=self
	overlay.game=game
	ui.add_child(overlay)
	prompt=Label.new()
	ui.add_child(prompt)
	prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_font_size_override("font_size",19)
	prompt.add_theme_constant_override("outline_size",4)
	prompt.set_anchors_preset(Control.PRESET_CENTER_TOP)
	prompt.position=Vector2(get_viewport().get_visible_rect().size.x*.5-316,63)
	prompt.size=Vector2(632,64)
	ui.add_child(editor_bar)
	editor_bar.build(self)
	editor_bar.hide()
	eye.add_child(lamp)
	lamp.spot_range=23
	lamp.light_energy=2.3
	lamp.visible=false
	add_child(sound)
	sound.stream=load("res://art/shot.wav")
	var cfg:=ConfigFile.new()
	if cfg.load("user://controls.cfg")==OK:
		for k in options: options[k]=cfg.get_value("settings",k,options[k])
	apply_settings()
	build_landmarks()
	profiles()

func style(color:Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(2)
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
	b.add_theme_stylebox_override("normal",style(Color("e9b263") if primary else Color("35383b")))
	b.add_theme_stylebox_override("hover",style(Color("ffdc99") if primary else Color("4a4b49")))
	b.add_theme_stylebox_override("pressed",style(Color("736045")))
	if primary:
		b.add_theme_color_override("font_color",Color("132323"))
		b.add_theme_color_override("font_hover_color",Color("132323"))
	b.pressed.connect(callback)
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
	fingers.clear()
	held=false
	screen = id
	reset_input()
	ui.hide()
	menu.show()
	for child in menu.get_children():
		menu.remove_child(child)
		child.queue_free()
	var shade := ColorRect.new()
	shade.color = Color("111316c9")
	menu.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center_box := CenterContainer.new()
	shade.add_child(center_box)
	center_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	var bg := style(Color("191b1df9"))
	bg.content_margin_top = 25
	bg.content_margin_bottom = 25
	bg.content_margin_left = 36
	bg.content_margin_right = 36
	panel.add_theme_stylebox_override("panel",bg)
	center_box.add_child(panel)
	column = VBoxContainer.new()
	column.custom_minimum_size.x = 984
	column.add_theme_constant_override("separation",10)
	panel.add_child(column)
	line("ДОЛИНА   /   0.5.6" if id in ["profiles","settings"] else "",18,MINT)
	line(title,32)

func profiles():
	screen="profiles"
	reset_input()
	ui.hide()
	menu.show()
	for child in menu.get_children():
		menu.remove_child(child)
		child.queue_free()
	var landing=preload("res://ui/landing.gd").new()
	menu.add_child(landing)
	landing.build(self)

func select(i:int):
	if not game.load_slot(i): return
	if game.raid.is_empty(): hall()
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
	var d=game.data
	page("home","Убежище    /    %s ₽    •    Уровень %d"%[d.cash,game.level])
	line("%d XP     /     Выходы %d     /     Потери %d     /     Победы в бою %d     /     Области %d из 10"%[d.xp,d.wins,d.losses,d.kills,d.visited.size()],20,MINT)
	line(d.summary if d.summary else "Начните с поручения Доктора. Снаряжение можно сменить на складе.",20)
	line(objective(),20,GOLD)
	var r=row()
	r.add_child(button("Задания",traders.bind(false)))
	r.add_child(button("Торговля",traders.bind(true)))
	r.add_child(button("Склад",store))
	r=row()
	r.add_child(button("Пройти в зал",hall))
	r.add_child(button("Строительство",building))
	r.add_child(button("Производство",workshop))
	r.add_child(button("Навыки",skills))
	line("%s    /    %s    /    Износ оружия %d%%    /    Взято вещей %d"%[weapon_name(),item_name(d.worn.A),100-d.condition,game.cells(d.packed)],20)
	r=row()
	r.add_child(button("Карта региона",maps))
	r.add_child(button("Вылазка   →   "+C.MAPS[d.map][0],begin,true))
	r=row()
	r.add_child(button("Профили",profiles))
	r.add_child(button("Настройки",settings))
	r.add_child(button("Сброс",resets))

func item_name(id:String) -> String:
	return C.ITEMS[id][0] if id else "Без защиты"

func weapon_name() -> String:
	return item_name("W%02d"%(game.weapon+1))

func objective() -> String:
	var d=game.data
	if not d.accepted: return "Свободный поиск   •   Выберите задание в убежище"
	if d.report: return "Отчёт готов   •   "+C.TRADERS[d.trader]
	var q=game.mission
	return C.TRADERS[d.trader]+"   /   "+q[0]+"   •   "+C.MAPS[q[2]][0]

func maps():
	var field:bool=not game.raid.is_empty()
	page("maps","Каменогорский район   /   "+C.MAPS[game.zone][0])
	if field:
		line("Для перехода дойдите до дорожного знака в северной части карты.",19)
		line("До развилки   %d м   •   Вещи остаются в рюкзаке"%game.raid.pos.distance_to(junction()),20,MINT)
		for dest in C.MAPS[game.zone][2]:
			var b=button("Перейти   →   "+C.MAPS[dest][0],transition.bind(dest))
			b.disabled=game.raid.pos.distance_to(junction())>4
			column.add_child(b)
		column.add_child(button("Продолжить",resume,true))
		return
	var r
	for i in 10:
		if i%2==0: r=row()
		var key=C.MAPS.keys()[i]
		var prefix="◆   " if game.data.accepted and game.mission[2]==key else ""
		r.add_child(button(prefix+C.MAPS[key][0],choose.bind(key),key==game.zone))
	line("Можно начать в любом районе. Ромб отмечает активное поручение.",19,MINT)
	column.add_child(button("Назад",home))

func choose(key:String):
	game.data.map=key
	if persist(): home()

func junction() -> Vector3:
	return Vector3(0,1,-39)

func transition(dest:String):
	if screen=="maps" and player.position.distance_to(junction())<=4 and game.travel(dest) and persist():
		restore()
		resume()

func traders(shopping:=false):
	page("contacts","Торговля" if shopping else "Поручения   /   Одно активное задание")
	var r
	for i in 8:
		if i%2==0: r=row()
		var title=C.TRADERS[i]+"   •   "+("Ранг %d"%game.rank(i) if shopping else "%d / 20"%game.data.progress[i])
		var b=button(title,contact.bind(i,shopping),i==game.data.trader)
		b.disabled=not shopping and game.data.accepted and i!=game.data.trader
		r.add_child(b)
	column.add_child(button("Назад",home))

func contact(i:int,shopping:bool):
	if shopping:
		shop_id=i
		market()
	else:
		game.data.trader=i
		doctor()

func doctor():
	var d=game.data
	var t=d.trader
	var q=game.mission
	page("doctor",C.TRADERS[t]+"    /    %d из 20"%d.progress[t])
	if not q.is_empty():
		line(q[0]+"   •   "+C.MAPS[q[2]][0],25,GOLD)
		var description:String=q[3]
		for id in C.ITEMS:
			description=description.replace("IT-"+id,item_name(id))
		line(description,17)
		line("Уровень %d    /    +%d ₽    +%d XP    +0,04 доверия"%[q[1],q[4],q[5]],20,MINT)
		var b=button("Сдать задание" if d.accepted else "Принять задание",quest,true)
		b.disabled=game.level<q[1] or (d.accepted and not (d.report or (game.step==3 and game.contains(d.stock,q[6]))))
		column.add_child(b)
		if d.accepted and not d.report: column.add_child(button("Отменить поручение",cancel_job))
	else: line("Цепочка завершена")
	line("Репутация   %.2f"%(d.progress[t]*.04),20)
	column.add_child(button("В убежище",home))

func cancel_job():
	game.data.accepted=false
	if persist(): home()

func quest():
	if game.quest_action() and persist(): home()

func pager(n:int,total:int,callback:Callable,back:Callable):
	var r=row()
	if n>0: r.add_child(button("←",callback.bind(n-1)))
	r.add_child(button("Назад",back))
	if n+1<total: r.add_child(button("→",callback.bind(n+1)))

func market(n:=0):
	var t=shop_id
	var d=game.data
	var products=C.SHOPS[t].keys()
	page("shop",C.TRADERS[t]+"   /   %d ₽   •   Ранг %d"%[d.cash,game.rank(t)])
	line("Оборот %d ₽     /     Репутация %.2f     /     Уровень %d"%[d.turn[t],d.progress[t]*.04,game.level],19,MINT)
	for id in products.slice(n*5,n*5+5):
		var r=row()
		ItemArt.show_in(r,id)
		var price=C.ITEMS[id][1]
		var rank=C.SHOPS[t][id]
		var desc=item_name(id)
		if id[0]=="W":
			var w=int(id.substr(1))-1
			desc+="  •  Урон %d   /   %.2f с"%[Campaign.DAMAGE[w],Campaign.INTERVAL[w]]
		line(desc,19,Color.WHITE,r)
		var b=button("Купить  %d ₽"%price if game.rank(t)>=rank else "Ранг %d"%rank,deal.bind(id,true,n))
		b.disabled=game.rank(t)<rank or d.cash<price or game.cells(d.stock)+C.ITEMS[id][3]>game.storage()
		r.add_child(b)
	line("Продажа со склада   •   Покупатель — "+C.TRADERS[t],18)
	column.add_child(button("Продать вещи",store))
	pager(n,ceili(products.size()/5.0),market,traders.bind(true))

func deal(id:String,buy:bool,n:int,key:=""):
	if game.trade(id,buy,shop_id,key) and persist():
		if buy: market(n)
		else: store(n)

func store(n:=0):
	var d=game.data
	page("store","Склад    /    %d из %d ячеек     •     %d ₽"%[game.cells(d.stock),game.storage(),d.cash])
	preload("res://ui/warehouse.gd").new().build(self)

func equip(id:String,n:int,key:=""):
	if game.equip(id,key):
		if persist(): store(n)
	else:
		page("locked","Не удалось взять предмет")
		line("Проверьте вместимость, совместимость модулей и состояние экипировки.")
		column.add_child(button("На склад",store.bind(n)))

func kit():
	var d=game.data
	page("kit","Комплект    /    %d из %d"%[game.cells(d.packed),game.capacity()])
	for k in d.worn:
		if d.worn[k]:
			var slot=row()
			ItemArt.show_in(slot,d.worn[k])
			line(item_name(d.worn[k]),19,Color.WHITE,slot)
	line(describe(d.packed).left(90),18,MINT)
	column.add_child(button("Вернуть расходники",unpack))
	column.add_child(button("На склад",store))

func unpack():
	game.merge(game.data.stock,game.data.packed)
	game.data.packed.clear()
	if persist(): store()

func repair():
	game.repair()
	if persist(): store()

func building(n:=0):
	page("building","Развитие убежища   /   %d ₽"%game.data.cash)
	for i in range(n*4,n*4+4):
		var r=row()
		var tier=game.data.rooms[i]
		var dep=C.ROOMS[i][1]
		var locked=dep>0 and not game.data.rooms[dep-1]
		line(C.ROOMS[i][0]+"   %d / 3"%tier,19,Color.WHITE,r)
		var cost=[20000,60000,120000,0][tier]
		var b=button("Нужно: "+C.ROOMS[dep-1][0] if locked else ("Улучшить  %d ₽"%cost if tier<3 else "Готово"),upgrade.bind(i,n))
		b.disabled=locked or tier>=3 or cost>game.data.cash
		r.add_child(b)
		line(C.ROOMS[i][2],16,MINT)
	pager(n,4,building,home)

func upgrade(i:int,n:int):
	if game.improve(i) and persist(): building(n)

func describe(inv:Dictionary) -> String:
	var parts:=PackedStringArray()
	for id in inv: parts.append("%s ×%d"%[item_name(id),inv[id]])
	return ", ".join(parts) if parts.size() else "Пусто"

func workshop(n:=0):
	page("craft","Производство    /    %d ₽"%game.data.cash)
	for i in range(n*3,n*3+3):
		var rc=C.CRAFT[i]
		line("%s %d   /   %s"%[C.ROOMS[rc[0]][0],rc[1],describe(rc[2])],19,MINT)
		var fee=ceili(rc[3]*(1-.1*game.skill(8)))
		var b=button("%s   •   %d ₽"%[describe(rc[4]),fee],make_item.bind(i,n))
		b.disabled=game.data.rooms[rc[0]]<rc[1] or not game.contains(game.data.stock,rc[2]) or game.data.cash<fee or game.cells(game.data.stock)-game.cells(rc[2])+game.cells(rc[4])>game.storage()
		column.add_child(b)
	pager(n,2,workshop,home)

func make_item(i:int,n:int):
	if game.craft(i) and persist(): workshop(n)

func skills():
	page("skills","Практика    /    Уровень %d"%game.level)
	var names=["Выносливость","Переноска","Укладка","Навигация","Лечение","Ремонт","Бой","Торговля","Производство","Документы"]
	for i in 5:
		var r=row()
		for j in [i,i+5]: line("%s    %.1f / 50"%[names[j],game.skill(j)*50],21,MINT,r)
	column.add_child(button("Назад",home))
func resets():
	page("reset","Сброс профиля %d" % game.slot)
	for i in 3:
		column.add_child(button(["Персонаж и задания","Убежище и склад","Весь профиль"][i],confirm.bind(i)))
	column.add_child(button("Отмена",home))

func confirm(i:int):
	page("confirm","Подтвердите сброс")
	line(["Сбросятся опыт, снаряжение и задания. Деньги и склад сохранятся.","Склад, деньги и помещения обнулятся. Комплект сохранится.","Будет заменён весь текущий профиль."][i])
	column.add_child(button("Отмена",home,true))
	line("Склад: %d яч.    /    Комплект: %s    /    %d ₽"%[game.cells(game.data.stock),weapon_name(),game.data.cash],19,MINT)
	column.add_child(button("Подтверждаю сброс",wipe.bind(i)))

func wipe(i:int):
	if not game.raid.is_empty(): return
	var defaults = game.dict_default()
	var d=game.data
	var backup=FileAccess.open("user://slot-%d-before-reset-%d.save"%[game.slot,d.revision],FileAccess.WRITE)
	if not backup: return
	var payload=var_to_str(d)
	backup.store_line(payload.sha256_text())
	backup.store_string(payload)
	backup.flush()
	if backup.get_error()!=OK: return
	backup.close()
	d.history.append([Time.get_unix_time_from_system(),i,d.wins,d.losses])
	if i==2:
		d.claimed.clear()
		d.visited.clear()
	if i!=1:
		d.worn={"W":"","A":"","B":"","M":"","O":""} if i==0 else defaults.worn
		d.packed.clear()
		d.armor=100.0
		d.condition=100.0
	if i!=0:
		d.erase("stacks")
		d.erase("grid")
	if i==1:
		d.stock.clear()
		d.cash=0
		d.rooms=defaults.rooms
	if i != 1:
		for k in ["progress","accepted","report","turn","skills","xp","wins","losses","kills"]: game.data[k] = defaults[k]
	if i == 2:
		for k in ["cash","stock","packed","rooms","worn","armor","condition"]: game.data[k] = defaults[k]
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
	district.add_child(l)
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
	boxes.clear()
	for i in 3:
		var p=game.point(i)
		var crate:=Node3D.new()
		district.add_child(crate)
		crate.position=p
		Equipment.new(crate).chest()
		boxes.append(crate)
	for i in gate_count():
		var e=Campaign.EXITS[i]
		for side in [-1,1]:
			model(district,e+Vector3(side*2,1.15,0),Vector3(.1,2.3,.1),"554834")
			model(district,e+Vector3(side*2,2,0),Vector3(.16,.42,.16),"6bca94")
			for axis in [-1,1]:
				model(district,e+Vector3(side*1.65,.12,axis*2),Vector3(.7,.02,.1),"57b78c")
				model(district,e+Vector3(side*2,.12,axis*1.65),Vector3(.1,.02,.7),"57b78c")
		sign_at(e+Vector3.UP*2.6,Campaign.GATES[i]+("  8 000 ₽" if i==3 else ""),MINT)
	model(district,junction()+Vector3(1.7,.3,0),Vector3(.12,2.6,.12),"6b6355")
	model(district,junction()+Vector3(1.7,1.2,0),Vector3(2,.62,.1),"384e59")
	sign_at(junction()+Vector3(1.7,1.2,.09),"ПЕРЕХОД",Color.WHITE)
	if game.zone=="VIL":
		model(district,Vector3(-5.8,2.4,2),Vector3(.1,1.2,.35),"a53424")
		model(district,Vector3(-5.8,2.4,2),Vector3(.1,.35,1.2),"a53424")

func gate_count() -> int:
	return 4 if game.zone in ["CTY","RAI","MIL"] else 3

func build_weapon():
	if gun: gun.queue_free()
	gun=Node3D.new()
	eye.add_child(gun)
	Equipment.new(gun).rifle(game.weapon,game.data.worn.O!="")
	weapon_view.configure(self)
	cover.configure(self)

func spawn_actor(i:int):
	var a := CharacterBody3D.new()
	add_child(a)
	a.position = game.raid.enemies[i].pos
	a.set_meta("index",i)
	var col := CollisionShape3D.new()
	col.shape = CapsuleShape3D.new()
	a.add_child(col)
	a.rotation.y=game.raid.enemies[i].yaw
	var body=preload("res://systems/patrol.gd").new()
	body.name="UpperBody"
	a.add_child(body)
	actors.append(a)
	update_actor(i)

func update_actor(i:int):
	var a = actors[i]
	var hp = game.raid.enemies[i].hp
	a.visible = hp > 0
	a.collision_layer = 1 if hp > 0 else 0
	a.collision_mask = a.collision_layer

func begin():
	if game.start() and persist():
		restore()
		resume()

func restore():
	if loaded!=game.zone:
		loaded=game.zone
		load_district(loaded)
		build_landmarks()
	build_weapon()
	crouch=false
	sprint=false
	aiming=false
	fatigue_stop=false
	eye.position.y=.65
	eye.fov=options.fov
	player.get_child(0).shape.height=2.0
	player.get_child(0).position.y=0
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
	if is_instance_valid(cache_batch): cache_batch.queue_free()
	cache_batch=preload("res://cache_batch.gd").new()
	district.add_child(cache_batch)
	cache_batch.build(r.caches)
	for i in 3: boxes[i].visible = not r.loot[i].is_empty()
	timer = 0
	flash = 0
	autosave = 0
	near = -1

func resume():
	screen="raid"
	menu.hide()
	ui.show()
	reset_input()
	fingers.clear()
	held=false
	overlay.queue_redraw()

func snapshot():
	var r=game.raid
	r.pos=player.position
	r.yaw=player.rotation.y
	r.pitch=eye.rotation.x
	game.sync_zone()
	return persist()

func pause_game():
	if screen=="hall": home()
	if screen!="raid": return
	if editing: end_layout(false)
	if snapshot(): paused()

func paused():
	page("pause","Пауза   /   "+C.MAPS[game.zone][0])
	line(objective(),20,GOLD)
	line("Огонь с двух сторон • Прицел справа • Стрелки вверх — бег и прыжок",19)
	line("Переходы у дорожных указателей. Для выхода оставайтесь в зоне 5 секунд.",19,MINT)
	var r=row()
	r.add_child(button("Продолжить",resume,true))
	r.add_child(button("Настройки",settings))
	r.add_child(button("Редактор HUD",edit_layout))
	r=row()

	r.add_child(button("Рюкзак",inventory))
	column.add_child(button("Сохранить и выйти к профилям",profiles))
	column.add_child(button("Прервать вылазку",abandon))

func apply_settings():
	sun.shadow_enabled=options.shadows
	var q=options.quality
	sun.directional_shadow_max_distance=[18,30,40,55][q]
	eye.far=[90,140,190,230][q]
	get_viewport().scaling_3d_scale=[.55,.7,.85,1.0][q]
	get_viewport().msaa_3d=Viewport.MSAA_2X if q>=2 else Viewport.MSAA_DISABLED
	Engine.max_fps=options.cap
	sensitivity=options.sensitivity
	overlay.radius_scale=options.scale
	overlay.modulate.a=options.alpha
	overlay.controls=options.layout
	sync_stick()
	floating=options.floating
	dead_zone=options.dead_zone
	sound.volume_db=linear_to_db(maxf(options.volume,.0001))

func save_settings():
	var cfg:=ConfigFile.new()
	cfg.set_value("hud","stick",anchor)
	for k in options: cfg.set_value("settings",k,options[k])
	cfg.save("user://controls.cfg")

func settings():
	page("settings","Управление и графика")
	var r=row()
	for i in 4:
		r.add_child(button(["Экономия","Средняя","Высокая","Ультра"][i],set_option.bind("quality",i),options.quality==i))
	r=row()
	r.add_child(button("Тени  "+("Вкл" if options.shadows else "Выкл"),set_option.bind("shadows",not options.shadows)))
	r.add_child(button("%d FPS"%options.cap,set_option.bind("cap",{30:60,60:90,90:120,120:30}[options.cap])))
	r.add_child(button("Счётчик  "+("Вкл" if options.fps else "Выкл"),set_option.bind("fps",not options.fps)))
	r.add_child(button("Гиро  "+["Выкл","Прицел","Вкл"][options.gyro],set_option.bind("gyro",(options.gyro+1)%3)))
	for s in [["sensitivity","Чувствительность",.25,3.0],["scale","Размер кнопок",.75,1.12],["alpha","Прозрачность HUD",.35,1.0],["volume","Громкость",0,1.0]]:
		r=row()
		line(s[1],20,MINT,r)
		var slider:=HSlider.new()
		slider.min_value=s[2]
		slider.max_value=s[3]
		slider.step=.01
		slider.value=options[s[0]]
		slider.custom_minimum_size=Vector2(520,50)
		slider.value_changed.connect(adjust.bind(s[0]))
		r.add_child(slider)
	r=row()
	r.add_child(button("Плавающий джойстик" if options.floating else "Фиксированный джойстик",set_option.bind("floating",not options.floating)))
	r.add_child(button("Мёртвая зона   %d"%options.dead_zone,set_option.bind("dead_zone",fmod(options.dead_zone+6,24))))
	r.add_child(button("Бег   /   Настроить",runner.settings.bind(self)))
	r.add_child(button("Камера",camera_settings))
	column.add_child(button("Готово",close_settings,true))

func camera_settings():
	page("camera","Камера")
	for spec in [["fov","Поле зрения",60.0,95.0,1.0],["aim_sensitivity","Чувствительность в прицеле",.2,1.0,.01],["sway","Покачивание оружия",0.0,1.0,.01]]:
		var r=row()
		line(spec[1],20,MINT,r)
		var slider=HSlider.new()
		slider.min_value=spec[2]
		slider.max_value=spec[3]
		slider.step=spec[4]
		slider.value=options[spec[0]]
		slider.custom_minimum_size=Vector2(490,55)
		slider.value_changed.connect(adjust.bind(spec[0]))
		r.add_child(slider)
	column.add_child(button("К настройкам",settings,true))

func adjust(value:float,key:String):
	options[key]=value
	if key=="fov": eye.fov=value
	apply_settings()
	save_settings()

func set_option(k:String,v):
	options[k]=v
	if k=="quality": options.shadows=v!=0
	apply_settings()
	save_settings()
	settings()

func close_settings():
	save_settings()
	if game.raid.is_empty(): home()
	else: paused()

func edit_layout():
	before_layout=options.duplicate(true)
	before_anchor=anchor
	editing=true
	editor_bar.copying=false
	editor_bar.target=0
	prompt.hide()
	editor_bar.show()
	resume()
	update_selection()
	pads.queue_redraw()

func change_profile(index:=0,copy:=false):
	if Layouts.conflicts(self): return
	if not index: index=2+(options.profile-1)%3
	Layouts.switch(self,index,copy)

func resize_control(delta):
	options.sizes[selected_control]=clampf(options.sizes.get(selected_control,1.0)+delta,.5,2)
	update_selection()

func adjust_touch(delta):
	options.touch[selected_control]=clampf(options.touch.get(selected_control,1.0)+delta,.7,1.6)
	update_selection()

func sync_stick():
	stick_hit_scale=options.touch.get("stick",1.0)
	stick_scale=options.sizes.get("stick",1.0)
	stick_alpha=options.opacity.get("stick",1.0)
	pads.queue_redraw()

func update_selection():
	sync_stick()
	overlay.conflicts=Layouts.conflicts(self)
	if selected_control=="secondary" and not options.secondary: selected_control="fire"
	editor_bar.refresh()
	overlay.queue_redraw()

func reset_layout():
	options.touch.clear()
	options.secondary=true
	options.sizes.clear()
	options.opacity.clear()
	options.layout=Layouts.preset(options.profile)
	overlay.controls=options.layout
	anchor=Vector2(.135,.76)
	update_selection()
	pads.queue_redraw()
	overlay.queue_redraw()

func end_layout(save:bool):
	if save and Layouts.conflicts(self): return
	if not save:
		options=before_layout
		anchor=before_anchor
		apply_settings()
	else: save_settings()
	editing=false
	prompt.show()
	editor_bar.hide()
	reset_input()
	resume()

func inventory(n:=0):
	var r=game.raid
	page("inventory","Рюкзак  %d / %d    •    %.1f кг    •    Защита  %d / 4"%[game.pack_cells(),game.capacity(),game.mass(),game.cells(r.safe)])
	line("Сытость %d    Вода %d    Тепло %d    Усталость %d    Травмы %d"%[r.food,r.water,r.warmth,r.fatigue,r.injury],19,MINT)
	preload("res://ui/pack.gd").new().build(self,n)

func transfer(id:String,inward:bool,n:int,key:="",amount:=1):
	if Campaign.Pockets.move(game,n,inward,id,key,amount) and snapshot(): inventory(n)

func drop_item(id:String,n:int,key:=""):
	if key and not valid_bag_key(id,key): return
	if not game.raid.bag.has(id): return
	game.add(game.raid.bag,id,-1)
	if key: Campaign.Grid.consume(game.raid.bag_layout,key)
	game.raid.drops.append([player.position,id])
	if snapshot(): inventory(n)

func valid_bag_key(id,key):
	return Campaign.Grid.item(key)==id and game.raid.get("bag_layout",{}).get("stacks",{}).has(key)

func use_item(id:String,n:=-1,key:="",medical:=false):
	var r=game.raid
	var source=r.pockets.med if medical else r.bag
	var layout=r.get("med_layout" if medical else "bag_layout",{})
	if key and (Campaign.Grid.item(key)!=id or not layout.get("stacks",{}).has(key)): return
	if not source.has(id): return
	match id:
		"U01","U02","U03": r.reserve+=[12,24,48][int(id.substr(1))-1]
		"U04":
			if r.injury==0: return
			r.injury-=1
		"U05":
			if r.hp>=100: return
			r.hp=minf(100,r.hp+20)
			game.practice(4,10)
		"U06": r.splint=240.0
		"U07": r.water=minf(100,r.water+35)
		"U08": r.food=minf(100,r.food+35)
		"U09":
			r.warmth=minf(100,r.warmth+15)
			r.water=minf(100,r.water+10)
		"U10": r.heat=10
		"U11": r.lamp=1080.0
		"U12": r.heat=maxi(5,r.heat)
		_: return
	game.add(source,id,-1)
	Campaign.Grid.consume(layout,key)
	if snapshot() and n>=0: inventory(n)

func contents() -> String:
	var lost=game.raid.bag.duplicate()
	for pocket in game.raid.pockets.values(): game.merge(lost,pocket)
	return describe(lost).left(80)

func abandon():
	page("abandon","Прервать вылазку?")
	line("Будет потерян рюкзак и прогресс этой вылазки.")
	line(contents(),20,GOLD)
	column.add_child(button("Назад",paused,true))
	column.add_child(button("Признать гибель",finish.bind(false)))

func finish(success:bool):
	if game.finish(success) and persist():
		page("result","Итоги вылазки")
		line(game.data.summary,24,GOLD)
		line("Успешные выходы   %d     /     Потери   %d"%[game.data.wins,game.data.losses])
		column.add_child(button("В убежище",home,true))

func _notification(what):
	if not is_node_ready(): return
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		pause_game()
	if what in [NOTIFICATION_WM_GO_BACK_REQUEST,NOTIFICATION_WM_CLOSE_REQUEST]:
		if screen in ["raid","hall"]: pause_game()
		elif screen != "error": get_tree().quit()

func _input(e):
	if not screen in ["raid","hall"]: return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE: pause_game()
		elif not editing:
			var keys={KEY_F:"fire",KEY_E:"action",KEY_H:"heal",KEY_TAB:"bag",KEY_C:"crouch",KEY_SPACE:"jump",KEY_SHIFT:"run",KEY_R:"reload",KEY_Q:"aim"}
			if keys.has(e.keycode): command(keys[e.keycode])
		return
	var pointer=-1
	var pressed=false
	var released=false
	var pos:=Vector2.ZERO
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		pointer=e.index
		pos=e.position
		if e is InputEventScreenTouch:
			pressed=e.pressed
			released=not pressed
	elif e is InputEventMouseButton or e is InputEventMouseMotion:
		if OS.has_feature("mobile") or e.device==-1: return
		pointer=1000
		pos=e.position
		if e is InputEventMouseButton:
			pressed=e.pressed
			released=not pressed
	else: return
	if pressed:
		if editing and editor_bar.get_global_rect().has_point(pos): return
		if pointer in fingers or pointer==left or pointer==right: return
		var k=overlay.pick(pos)
		if editing and pos.distance_to(center())<=stick_radius() and (not k or pos.distance_to(center())<pos.distance_to(overlay.location(k))):
			k=""
			selected_control="stick"
			update_selection()
		if k:
			fingers[pointer]=k
			if editing:
				selected_control=k
				update_selection()
			else: command(k)
			return
	if fingers.has(pointer):
		var key=fingers[pointer]
		if released:
			fingers.erase(pointer)
			held="fire" in fingers.values() or "secondary" in fingers.values()
		elif editing:
			var gap=Vector2.ONE*(maxf(overlay.radius(key),overlay.touch_radius(key))+6)
			if not editor_bar.get_global_rect().grow(gap.x).has_point(pos):
				options.layout[key]=pos.clamp(gap,overlay.size-gap)/overlay.size
				update_selection()
		elif key in ["fire","secondary"] and e is InputEventScreenDrag: look(e.relative)
		return
	if pointer==1000:
		if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			if editing:
				if selected_control!="stick": return
				anchor=pos/overlay.size
				anchor=center()/overlay.size
				update_selection()
			else: look(e.relative)
		return
	if e is InputEventScreenTouch and not e.pressed: runner.touch(self,e)
	super(e)
	if e is InputEventScreenDrag or (e is InputEventScreenTouch and e.pressed): runner.touch(self,e)
	if editing: update_selection()

func look(delta:Vector2):
	player.rotate_y(-delta.x*.00349*sensitivity*look_scale)
	eye.rotation.x=clampf(eye.rotation.x-delta.y*.00297*sensitivity*look_scale,-1.45,1.45)

func command(k:String):
	if screen=="hall":
		if k=="pause": home()
		elif k=="action": counter()
		return
	var r=game.raid
	if k in ["aim","run","crouch","fire","secondary","reload"]:
		var stop=runner.locked and k=="run"
		runner.cancel()
		pads.queue_redraw()
		if stop:
			sprint=false
			return
	match k:
		"pause": pause_game()
		"bag":
			if snapshot(): inventory()
		"action": search()
		"fire","secondary":
			held="fire" in fingers.values() or "secondary" in fingers.values()
			fire()
		"heal": use_item("U05",-1,"",r.pockets.med.has("U05"))
		"aim":
			aiming=not aiming
			sprint=false
		"reload":
			if r.reserve>0 and r.shots<game.magazine and r.reload<=0: r.reload=1.6
		"run":
			aiming=false
			if crouch: stance()
			if not crouch: sprint=not sprint
		"crouch": stance()
		"jump":
			if player.is_on_floor() and r.stamina>=12 and game.mass()<45 and not crouch:
				player.velocity.y=7.1
				r.stamina-=12
				r.rest=1.2

func stance():
	if crouch and hit(player.position,player.position+Vector3.UP*1.04,player): return
	crouch=not crouch
	sprint=false
	player.get_child(0).shape.height=1.3 if crouch else 2.0
	player.get_child(0).position.y=-.35 if crouch else 0.0

func toast(message:String):
	note=message
	timer=2

func search():
	if screen!="raid" or near<0: return
	var r=game.raid
	if near==3:
		if snapshot(): maps()
		return
	if near>=1000:
		var index=near-1000
		toast(game.loot_cache(index))
		if r.caches[index].taken: cache_batch.hide_cache(index)
	elif near>=4:
		var drop=r.drops[near-4]
		if game.pack_cells()+C.ITEMS[drop[1]][3]>game.capacity():
			toast("Рюкзак заполнен")
			return
		game.add(r.bag,drop[1])
		r.drops.remove_at(near-4)
		toast(item_name(drop[1]))
	else:
		var found=game.search(near)
		boxes[near].visible=not r.loot[near].is_empty()
		if not r.visited[near]: toast("Сначала проверьте "+game.sites[0])
		elif found.is_empty(): toast("Не хватает места в рюкзаке")
		else: toast(describe(found).left(55))
	near=-1
	snapshot()

func hit(from:Vector3,to:Vector3,body:CharacterBody3D):
	var query:=PhysicsRayQueryParameters3D.create(from,to,1,[body.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query).get("collider")

func fire():
	if screen!="raid" or editing: return
	var r=game.raid
	if r.cool>0 or r.reload>0: return
	if game.data.condition<=0:
		toast("Оружие требует ремонта")
		return
	if r.shots==0:
		if r.reserve==0: toast("Нет патронов")
		else: command("reload")
		return
	if cover.obstructed(self):
		if note!="Оружие упирается в укрытие" or timer<=0: toast("Оружие упирается в укрытие")
		return
	var index=game.weapon
	r.cool=Campaign.INTERVAL[index]*(1.3 if game.data.condition<30 else 1.0)*(1-.1*game.skill(6))
	r.shots-=1
	if not r.shots: command("reload")
	game.data.condition=maxf(0,game.data.condition-(.34 if game.data.worn.M=="M06" else .4))
	sound.pitch_scale=[1.0,1.32,.8][index/3]
	sound.play()
	for guard in r.enemies:
		if guard.hp>0 and guard.pos.distance_to(player.position)<17 and not guard.seen:
			guard.target=player.position+Vector3(randf_range(-4,4),0,randf_range(-4,4))
			guard.memory=12.0
	var from=eye.global_position
	var family:int = index / 3
	var reach:float=[155.0,95.0,205.0][family]
	var muzzle:Vector3=gun.to_global(weapon_view.muzzle)
	var result=cover.trace(self,muzzle,reach)
	district.effects.play(muzzle,result,options.quality>0,options.volume)
	eye.rotation.x=minf(1.45,eye.rotation.x+(.005 if aiming else .012))
	if result.is_empty() or not result.collider.has_meta("index"): return
	var i=result.collider.get_meta("index")
	var enemy=r.enemies[i]
	if enemy.hp<=0: return
	var h=result.position.y-enemy.pos.y
	var distance:float=from.distance_to(result.position)
	var falloff:=lerpf(1.0,.62,smoothstep(reach*.36,reach,distance))
	enemy.hp-=Campaign.DAMAGE[index]*falloff*(1.25 if h>.55 else (.65 if h<-.35 else 1.0))
	var actor:CharacterBody3D=actors[i]
	actor.set_meta("reaction",.2)
	update_actor(i)
	if enemy.hp<=0:
		r.kills+=1
		game.practice(6,10)
		r.xp+=450 if enemy.boss else 120
		r.reserve+=6
		if enemy.boss:
			game.add(r.bag,game.boss[2])
			toast(item_name(game.boss[2]))
		else: toast("Дозорный устранён   +6 патронов")
		snapshot()

func advance_ai(dt:float):
	var r=game.raid
	var active:=[]
	for i in actors.size():
		var e=r.enemies[i]
		if e.hp>0 and e.pos.distance_to(player.position)<26: active.append(i)
	active.sort_custom(func(i,j): return r.enemies[i].pos.distance_squared_to(player.position)<r.enemies[j].pos.distance_squared_to(player.position))
	for i in actors.size():
		var a=actors[i]
		var enemy=r.enemies[i]
		if enemy.hp<=0: continue
		var budget=[4,6,8,8][options.quality]
		if not i in active or active.find(i)>=budget:
			a.get_node("UpperBody").stride(0)
			continue
		var distance=a.position.distance_to(player.position)
		enemy.sense-=dt
		if enemy.sense<=0:
			enemy.sense=.2 if distance<15 else .5
			var fwd=-a.basis.z
			var visible_angle=fwd.dot(a.position.direction_to(player.position))>-.15 or distance<4 or enemy.memory>0
			enemy.seen=distance<=(19 if enemy.boss else (10 if crouch else 14)) and visible_angle and hit(a.position+Vector3.UP*.4,player.position,a)==player
		if enemy.seen:
			enemy.attention+=dt
			enemy.target=player.position
			enemy.memory=12.0
		else:
			enemy.attention=0.0
			enemy.memory=maxf(0,enemy.memory-dt)
		var contact:bool=enemy.attention>=[.9,.6,.45][enemy.tier]
		a.get_node("UpperBody").stride(0)
		var reaction:float=a.get_meta("reaction",0.0)
		var upper=a.get_node("UpperBody")
		upper.rotation.x=sin(r.elapsed*2.6)*.025-reaction*.58
		a.set_meta("reaction",maxf(0,reaction-dt))
		if not enemy.memory:
			var patrol_direction=Vector3(sin(i*2.7),0,cos(i*2.7))
			var patrol=enemy.get("patrol",enemy.pos)
			enemy.patrol=patrol
			var waypoint:Vector3=patrol+patrol_direction*(3 if sin(r.elapsed*.21+i)>0 else -3)
			enemy.target=waypoint
		var target=Vector3(enemy.target.x,a.position.y,enemy.target.z)
		if a.position.distance_to(target)<.1: continue
		a.look_at(target)
		enemy.yaw=a.rotation.y
		var retreat:bool=enemy.hp<enemy.max*.25 and not enemy.boss
		var walk:bool=retreat or a.position.distance_to(target)>(3.0 if contact else 1.0)
		if walk:
			var heading:Vector3=-a.basis.z*(-1 if retreat else 1)
			if a.test_move(a.transform,heading*.65):
				var side:=1 if i%2==0 else -1
				heading=heading.rotated(Vector3.UP,side*1.15)
				if a.test_move(a.transform,heading*.65): heading=heading.rotated(Vector3.UP,-side*2.3)
			a.velocity=heading*(2.5 if enemy.boss else (1.9 if enemy.memory else .85))
			a.velocity.y=-3.0
			a.move_and_slide()
			upper.stride(Vector2(a.get_real_velocity().x,a.get_real_velocity().z).length())
			enemy.pos=a.position
		enemy.cool-=dt
		if contact and enemy.cool<=0 and hit(a.position+Vector3.UP*.4,player.position,a)==player:
			enemy.cool=2.2
			a.set_meta("reaction",.13)
			var armor=game.data.worn.A
			var protection=Campaign.ARMOR[int(armor.substr(1))-1]*game.data.armor*.01 if armor else 0.0
			var loss=(32 if enemy.boss else 10+2*enemy.tier)*(1-protection)
			r.hp-=loss
			if armor: game.data.armor=maxf(0,game.data.armor-4)
			if loss>=30:
				r.injury+=1
				toast("Травма   •   Нужна перевязка")
			overlay.damage=.35

func physiology(dt:float):
	var r=game.raid
	var kg=game.mass()
	if r.stamina>=20: fatigue_stop=false
	if (runner.locked or runner.armed) and (kg>=45 or fatigue_stop or r.stamina<=0 or crouch or aiming):
		runner.cancel()
		pads.queue_redraw()
	var requested=sprint or runner.locked or runner.automatic(options,stick)
	var running=requested and not aiming and not fatigue_stop and not crouch and kg<45 and Vector2(player.velocity.x,player.velocity.z).length()>1
	r.rest-=dt
	if running:
		r.stamina=maxf(0,r.stamina-dt*14*(1-.1*game.skill(0)))
		r.rest=1.2
		if r.stamina==0:
			fatigue_stop=true
			runner.cancel()
			pads.queue_redraw()
			sprint=false
			game.practice(0,5)
	elif r.rest<=0:
		var gain=11*(.9 if r.food<20 else 1.0)*(.8 if r.water<20 else 1.0)*(.85 if r.fatigue>65 else 1.0)*(.9 if r.warmth<30 else 1.0)
		r.stamina=minf(100,r.stamina+dt*gain)
	r.food=maxf(0,r.food-.9*dt/60)
	r.water=maxf(0,r.water-1.3*dt/60*(2 if running else 1))
	r.fatigue=minf(100,r.fatigue+dt*(2.0 if running else .8)/60)
	r.warmth+=dt*(35+r.heat+game.data.rooms[14]*2-r.warmth)/90
	r.splint=maxf(0,r.splint-dt)
	r.lamp=maxf(0,r.lamp-dt)
	lamp.visible=r.lamp>0
	pace=2.4 if crouch or aiming else (7.5 if running else 5.0)
	pace*=clampf(1-(kg-20-game.skill(1)*2)*.012,.5,1.0)
	if r.injury and r.splint<=0: pace*=.7
	eye.position.y=move_toward(eye.position.y,.045 if crouch else .65,dt*4)
	if options.gyro==2 or (options.gyro==1 and aiming):
		var gyro=Input.get_gyroscope()
		look(Vector2(-gyro.y,-gyro.x)*dt*250)

func _physics_process(dt):
	if screen=="hall":
		super(dt)
		hall_tick()
		return
	if screen!="raid" or editing: return
	var r=game.raid
	physiology(dt)
	super(dt)
	r.elapsed+=dt
	timer-=dt
	overlay.damage=maxf(0,overlay.damage-dt)
	overlay.marker=maxf(0,overlay.marker-dt)
	r.cool=maxf(r.cool-dt,0)
	if held: fire()
	if screen!="raid": return
	if r.reload>0:
		r.reload-=dt
		if r.reload<=0:
			var count=mini(game.magazine-r.shots,r.reserve)
			r.shots+=count
			r.reserve-=count
	var phase=sin(maxf(r.reload,0)*PI/1.6)
	var recoil=clampf(r.cool-Campaign.INTERVAL[game.weapon]+.15,0,.15)
	cover.update(self,dt)
	weapon_view.update(self,dt,phase,recoil)
	advance_ai(dt)
	if r.hp<=0:
		finish(false)
		return
	near=-1
	var gate:=-1
	var hint=""
	var foot=Vector3(player.position.x,0,player.position.z)
	for i in 3:
		if boxes[i].visible and foot.distance_to(game.point(i))<3.2 and not hit(eye.global_position,game.point(i)+Vector3.UP*.65,player):
			near=i
			hint="Обыскать   /   "+game.sites[i]
	if player.position.distance_to(junction())<3.1:
		near=3
		hint="Развилка   /   Выбрать переход"
	for i in r.drops.size():
		if player.position.distance_to(r.drops[i][0])<2 and not hit(eye.global_position,r.drops[i][0],player):
			near=4+i
			hint="Поднять   /   "+item_name(r.drops[i][1])
			break
	if near<0:
		for i in r.caches.size():
			var cache=r.caches[i]
			if not cache.taken and foot.distance_to(cache.pos)<1.9 and not hit(eye.global_position,cache.pos+Vector3.UP*.3,player):
				near=1000+i
				hint=Campaign.SOURCES[cache.kind]
				break
	for i in gate_count():
		var offset=foot-Campaign.EXITS[i]
		if absf(offset.x)<=2 and absf(offset.z)<=2:
			if i==2 and not r.visited[2]: hint="Закрыто   /   Проверьте "+game.sites[2]
			elif i==3 and game.data.cash<8000: hint="Не хватает денег   /   8 000 ₽"
			else: gate=i
	if gate!=r.exit:
		r.exit=gate
		r.seconds=0.0
	if gate>=0:
		r.seconds+=dt
		hint="Эвакуация%s   •   %.1f с"%[ " за 8 000 ₽" if gate==3 else "",5-r.seconds]
		if r.seconds>=5:
			finish(true)
			return
	prompt.text=hint+("\n"+note if timer>0 else "")
	overlay.queue_redraw()
	autosave+=dt
	if autosave>=10:
		autosave=0
		snapshot()

func direction(pos:Vector3,title:String) -> String:
	var local := player.to_local(pos)
	var angle := atan2(local.x,-local.z)
	var bearing := "прямо"
	if absf(angle)>2.6: bearing = "позади"
	elif absf(angle)>0.25: bearing = "справа" if angle>0 else "слева"
	return "%s   •   %s   •   %d м" % [title,bearing,roundi(Vector2(local.x,local.z).length())]

func hall():
	if not game.raid.is_empty(): return
	if loaded!="HOME" or district.get_meta("tiers",[])!=game.data.rooms:
		remove_child(district)
		district.queue_free()
		district=preload("res://district.gd").new()
		add_child(district)
		loaded="HOME"
		district.set_meta("tiers",game.data.rooms.duplicate())
		for a in actors: a.queue_free()
		actors.clear()
		if gun: gun.queue_free()
		gun=null
		var hall_builder=preload("res://scenery.gd").new(district)
		hall_builder.shelter(game.data.rooms)
		for entry in [["electrical_cabinet",Vector3(-12,0,-8)],["steel_locker",Vector3(-10,0,-8)],["workshop_shelf",Vector3(-8,0,-8)]]:
			var furnishing=load("res://assets/models/industrial/"+entry[0]+".glb").instantiate()
			district.add_child(furnishing)
			furnishing.position=entry[1]
		for i in 8:
			var x=(i-3.5)*3.65
			var npc=Node3D.new()
			district.add_child(npc)
			npc.position=Vector3(x,1,-9)
			npc.rotation.y=PI
			npc.add_child(preload("res://systems/patrol.gd").new())
			sign_at(Vector3(x,2.65,-8.87),C.TRADERS[i],GOLD)
		for i in 16:
			var side=1 if i%2 else -1
			sign_at(Vector3(side*(9 if i%4<2 else 15),2.65,-3+floori(i/4.0)*3.45),C.ROOMS[i][0],MINT)
		for x in [-10,0,10]:
			var light=OmniLight3D.new()
			district.add_child(light)
			light.position=Vector3(x,3.4,-3)
			light.light_color=Color("ffcc83")
			light.omni_range=14
			light.light_energy=1.6+game.data.rooms[2]*.4
		player.position=Vector3(4,1.1,8)
		player.rotation.y=0
		eye.rotation.x=0
		eye.position.y=.65
		eye.fov=options.fov
		look_scale=1
		pace=4
		lamp.visible=false
		player.get_child(0).shape.height=2
		player.get_child(0).position.y=0
	resume()
	screen="hall"
	station=-1

func hall_tick():
	station=-1
	var text="Торговцы впереди    /    Склад слева    /    Мастерская справа"
	for i in 8:
		if player.position.distance_to(Vector3((i-3.5)*3.65,1,-7.75))<=2:
			text=C.TRADERS[i]
			station=i
	for i in 16:
		var side=1 if i%2 else -1
		if player.position.distance_to(Vector3(side*(9 if i%4<2 else 15),1,-3+floori(i/4.0)*3.45))<2.2:
			text=C.ROOMS[i][0]
			station=8+i
	prompt.text=text
	near=station
	overlay.queue_redraw()

func counter():
	if station<0: return
	if station==8: store()
	elif station==16: workshop()
	elif station>=8: building((station-8)/4)
	else:
		page("counter",C.TRADERS[station])
		column.add_child(button("Торговать",contact.bind(station,true)))
		if not game.data.accepted or game.data.trader==station: column.add_child(button("Поручение",contact.bind(station,false)))
		column.add_child(button("В зал",hall))
