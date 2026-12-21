extends PanelContainer

const Layouts=preload("res://ui/layouts.gd")
const NAMES={"fire":"Огонь","aim":"Прицел","reload":"Перезарядка","jump":"Прыжок",
	"crouch":"Стойка","run":"Бег","bag":"Рюкзак","heal":"Лечение","action":"Действие",
	"pause":"Пауза","secondary":"Левый огонь","stick":"Джойстик"}
var scene
var header=Label.new()
var settings={}
var profile_buttons={}
var copy_button:Button
var secondary:Button
var save:Button
var move_panel:Button
var bottom=false
var copying=false
var target=0

func action(row,title,callback,primary=false):
	var b=scene.button(title,callback,primary)
	b.custom_minimum_size=Vector2(52,46)
	b.add_theme_font_size_override("font_size",17)
	row.add_child(b)
	return b

func build(host):
	scene=host
	var bg=scene.style(Color("141618f4"))
	bg.content_margin_top=10
	bg.content_margin_bottom=10
	add_theme_stylebox_override("panel",bg)
	var rows=VBoxContainer.new()
	add_child(rows)
	rows.add_theme_constant_override("separation",7)
	var profiles=HBoxContainer.new()
	rows.add_child(profiles)
	for i in range(2,5):
		profile_buttons[i]=action(profiles,str(i)+" пальца",choose.bind(i))
	copy_button=action(profiles,"Копировать",copy_mode)
	move_panel=action(profiles,"Панель ↓",flip)
	header.add_theme_font_size_override("font_size",18)
	header.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(header)
	var controls=HBoxContainer.new()
	rows.add_child(controls)
	for name in ["Размер","Касание","Видимость"]:
		var group=VBoxContainer.new()
		group.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		controls.add_child(group)
		var title=Label.new()
		title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		group.add_child(title)
		settings[name]=title
		var stepper=HBoxContainer.new()
		group.add_child(stepper)
		for direction in [-1,1]:
			action(stepper,"−" if direction<0 else "+",adjust.bind(name,direction))
	var resets=HBoxContainer.new()
	rows.add_child(resets)
	secondary=action(resets,"Левый огонь",toggle_fire)
	action(resets,"Сброс элемента",reset_one)
	action(resets,"Сброс профиля",scene.reset_layout)
	var footer=HBoxContainer.new()
	rows.add_child(footer)
	action(footer,"Отмена",scene.end_layout.bind(false))
	save=action(footer,"Сохранить",scene.end_layout.bind(true),true)
	custom_minimum_size.x=634
	resized.connect(reposition)
	get_viewport().size_changed.connect(reposition)

func reposition():
	var area=scene.safe_bounds()
	position.x=area.get_center().x-size.x*.5
	position.y=area.end.y-size.y-12 if bottom else area.position.y+12

func flip():
	bottom=not bottom
	move_panel.text="Панель ↑" if bottom else "Панель ↓"
	reposition()

func copy_mode():
	copying=not copying
	target=0
	refresh()

func choose(index):
	if index==scene.options.profile:
		copying=false
		target=0
		refresh()
		return
	if copying and target!=index:
		target=index
		refresh()
		return
	var duplicate_profile=copying
	copying=false
	target=0
	scene.change_profile(index,duplicate_profile)

func adjust(setting,direction):
	match setting:
		"Размер": scene.resize_control(.1*direction)
		"Касание": scene.adjust_touch(.1*direction)
		"Видимость":
			var key=scene.selected_control
			var opacity=scene.options.opacity
			opacity[key]=clampf(opacity.get(key,1.0)+direction*.1,.2,1.0)
			scene.update_selection()

func toggle_fire():
	scene.options.secondary=not scene.options.secondary
	if not scene.options.secondary and scene.selected_control=="secondary":
		scene.selected_control="fire"
	scene.update_selection()

func reset_one():
	Layouts.reset_element(scene,scene.selected_control)
	scene.update_selection()

func refresh():
	var options=scene.options
	var key=scene.selected_control
	var conflicts=scene.overlay.conflicts
	for i in profile_buttons:
		profile_buttons[i].modulate=scene.GOLD if options.profile==i else Color.WHITE
	copy_button.text="Отмена копии" if copying else "Копировать"
	secondary.text="Левый огонь  "+("Вкл" if options.secondary else "Выкл")
	save.disabled=not conflicts.is_empty() or copying
	header.modulate=scene.GOLD
	header.text=NAMES[key]+"   /   Перетащите элемент"
	if conflicts:
		var first=conflicts.keys()[0]
		header.text="Пересечение  •  "+NAMES[first]+" и "+NAMES[conflicts[first]]
		header.modulate=Color("ff897a")
	if copying:
		header.text="Выберите профиль для копии"
		if target: header.text="Нажмите «%d пальца» ещё раз, чтобы заменить профиль"%target
	settings["Размер"].text="Размер  %d%%"%roundi(options.sizes.get(key,1.0)*100)
	settings["Касание"].text="Касание  %d%%"%roundi(options.touch.get(key,1.0)*100)
	settings["Видимость"].text="Видимость  %d%%"%roundi(options.opacity.get(key,1.0)*100)
	reposition()
