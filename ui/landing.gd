extends Control

func build(scene):
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var gradient=Gradient.new()
	gradient.colors=PackedColorArray([Color("111316ff"),Color("15171af5"),Color("14161924")])
	gradient.offsets=PackedFloat32Array([0,.36,1])
	var surface=GradientTexture2D.new()
	surface.gradient=gradient
	var backdrop=TextureRect.new()
	backdrop.texture=surface
	backdrop.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var nav=VBoxContainer.new()
	add_child(nav)
	nav.position=Vector2(70,(size.y-520)/2)
	nav.custom_minimum_size.x=530
	nav.add_theme_constant_override("separation",14)
	scene.line("К А М Е Н О Г О Р С К     /     ЮЖНЫЙ УРАЛ",18,scene.GOLD,nav)
	scene.line("ДОЛИНА",82,Color.WHITE,nav)
	scene.line("Выберите профиль",24,scene.MINT,nav)
	for index in range(1,4):
		var preview=scene.Campaign.new()
		var ok=preview.load_slot(index)
		var status="Новый персонаж"
		if not ok: status="Ошибка сохранения"
		elif not preview.raid.is_empty(): status="Продолжить вылазку"
		elif preview.data.revision: status="Убежище    •    %d ₽"%preview.data.cash
		var b=scene.button("0%d      %s"%[index,status],scene.select.bind(index),index==1 and ok)
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y=68
		b.disabled=not ok
		nav.add_child(b)
	var exit=scene.button("Выйти из игры",get_tree().quit)
	exit.flat=true
	nav.add_child(exit)
	nav.modulate.a=0
	create_tween().tween_property(nav,"modulate:a",1,.2)
