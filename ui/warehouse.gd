extends Control
const Grid=preload("res://systems/grid.gd")
const CELL=68
var grid=Grid.new()
var scene
var selected=""
var icons={}
var info:Label
var rotate:Button
var take:Button
var sell:Button
var pointer=-1
var start:Vector2
var candidate:Rect2i
var dragging=false

func build(host):
	scene=host
	var game=scene.game
	grid.arrange(game.data,game.storage())
	var row=scene.row()
	var side=VBoxContainer.new()
	side.custom_minimum_size=Vector2(380,416)
	side.add_theme_constant_override("separation",10)
	row.add_child(side)
	scene.line("НА ПЕРСОНАЖЕ",18,scene.GOLD,side)
	for k in ["W","A","B"]:
		var id=game.data.worn[k]
		if not id: continue
		var slot=scene.button(scene.item_name(id),scene.kit)
		slot.icon=scene.ItemArt.texture(id)
		slot.expand_icon=true
		slot.alignment=HORIZONTAL_ALIGNMENT_LEFT
		side.add_child(slot)
	scene.line("ВЫБРАНО",18,scene.GOLD,side)
	info=Label.new()
	info.add_theme_font_size_override("font_size",19)
	side.add_child(info)
	var actions=HBoxContainer.new()
	side.add_child(actions)
	take=scene.button("Взять",func(): scene.equip(selected,0),true)
	actions.add_child(take)
	rotate=scene.button("Повернуть",turn)
	actions.add_child(rotate)
	sell=scene.button("Продать",func(): scene.deal(selected,false,0))
	side.add_child(sell)
	var scroll=ScrollContainer.new()
	scroll.custom_minimum_size=Vector2(Grid.WIDTH*CELL+20,416)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(scroll)
	scroll.add_child(self)
	custom_minimum_size=Vector2(CELL*Grid.WIDTH,CELL*grid.rows)
	for id in grid.slots: icons[id]=scene.ItemArt.texture(id)
	select(grid.slots.keys()[0] if grid.slots else "")
	var nav=scene.row()
	nav.add_child(scene.button("Назад",scene.home))
	nav.add_child(scene.button("Комплект",scene.kit))
	nav.add_child(scene.button("Ремонт  %d ₽"%game.repair_price(),scene.repair))
	nav.add_child(scene.button("Сортировка",sort_items))

func select(id):
	selected=id
	take.disabled=not id or not id[0] in ["U","A","B","W","M"]
	rotate.disabled=not id or grid.slots[id].size.x==grid.slots[id].size.y
	sell.disabled=not id or scene.C.ITEMS[id][1]<=0
	if id:
		var item=scene.C.ITEMS[id]
		info.text="%s   ×%d\n%.2f кг"%[item[0],scene.game.data.stock[id],item[2]*scene.game.data.stock[id]]
		sell.text="Продать одну   •   %d ₽"%int(item[1]*(.5+.03*scene.game.skill(7)))
	else: info.text="Склад пуст"
	queue_redraw()

func sort_items():
	grid.arrange(scene.game.data,scene.game.storage(),true)
	scene.persist()
	queue_redraw()

func turn():
	var rect=grid.slots[selected]
	if grid.place(selected,rect.position,rect.size.x>rect.size.y): scene.persist()
	else: info.text="Освободите соседние ячейки"
	queue_redraw()

func _gui_input(event):
	var mouse=event is InputEventMouseButton or event is InputEventMouseMotion
	if not mouse and not (event is InputEventScreenTouch or event is InputEventScreenDrag): return
	if mouse and (OS.has_feature("mobile") or event.device==-1): return
	if event is InputEventMouseButton and event.button_index!=MOUSE_BUTTON_LEFT: return
	var index=1000 if mouse else event.index
	var p=event.position
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		if event.pressed and pointer==-1:
			for id in grid.slots:
				if Rect2(grid.slots[id]).has_point(p/CELL):
					select(id)
					pointer=index
					start=p
					get_parent().scroll_deadzone=10000
					break
		elif not event.pressed and pointer==index:
			if dragging and not event.canceled and grid.fits(selected,candidate):
				grid.slots[selected]=candidate
				scene.persist()
			pointer=-1
			dragging=false
			get_parent().scroll_deadzone=0
			queue_redraw()
	elif pointer==index and p.distance_to(start)>9:
		dragging=true
		candidate=grid.slots[selected]
		candidate.position+=Vector2i(((p-start)/CELL).round())
		queue_redraw()
	if pointer==index: accept_event()

func _draw():
	for y in grid.rows:
		for x in Grid.WIDTH:
			draw_rect(Rect2(x*CELL,y*CELL,CELL-2,CELL-2),Color("26292b"))
	for id in grid.slots:
		var slot=grid.slots[id]
		var rect=Rect2(Vector2(slot.position)*CELL,Vector2(slot.size)*CELL).grow(-2)
		var active=id==selected
		draw_rect(rect,Color("524330") if active else Color("393e42"))
		draw_rect(rect,scene.GOLD if active else Color("606567"),false,1.5)
		var width=minf(rect.size.x,rect.size.y)-14
		draw_set_transform(rect.get_center(),PI/2 if slot.size.y>slot.size.x else 0.0)
		if id[0]=="W":
			draw_texture_rect(icons[id],Rect2(-96,-48,192,96),false)
		else:
			draw_texture_rect(icons[id],Rect2(-Vector2.ONE*width*.5,Vector2.ONE*width),false,Color("e1dbcd"))
		draw_set_transform(Vector2.ZERO)
		var count=scene.game.data.stock[id]
		if count>1:
			draw_rect(Rect2(rect.end-Vector2(34,21),Vector2(34,21)),Color("141617"))
			draw_string(ThemeDB.fallback_font,rect.end-Vector2(32,5),"×%d"%count,HORIZONTAL_ALIGNMENT_RIGHT,29,15)
	if dragging:
		var shade=Color("82da9388") if grid.fits(selected,candidate) else Color("de594488")
		draw_rect(Rect2(Vector2(candidate.position)*CELL,Vector2(candidate.size)*CELL),shade)
