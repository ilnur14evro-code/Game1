extends "res://ui/item_grid.gd"
var quantity=preload("res://ui/quantity.gd").new()
var split_button:Button
var rotate:Button
var take:Button
var sell:Button
func build(host):
	scene=host
	var game=scene.game
	grid.arrange(game.data,game.storage())
	var row=scene.row()
	var side=VBoxContainer.new()
	side.custom_minimum_size=Vector2(380,416)
	side.add_theme_constant_override("separation",6)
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
	side.add_child(quantity)
	quantity.build(scene)
	quantity.changed.connect(func(amount): split_button.text="Отделить ×%d"%amount)
	var actions=HBoxContainer.new()
	side.add_child(actions)
	take=scene.button("Взять",func(): scene.equip(Grid.item(selected),0,selected),true)
	actions.add_child(take)
	rotate=scene.button("Повернуть",turn)
	actions.add_child(rotate)
	sell=scene.button("Продать",func(): scene.deal(Grid.item(selected),false,0,selected))
	var trade=HBoxContainer.new()
	side.add_child(trade)
	split_button=scene.button("Разделить",func(): split_stack(quantity.amount))
	trade.add_child(split_button)
	trade.add_child(sell)
	attach(row,game.data.stock,416)
	select(grid.slots.keys()[0] if grid.slots else "")
	var nav=scene.row()
	nav.add_child(scene.button("Назад",scene.home))
	nav.add_child(scene.button("Комплект",scene.kit))
	nav.add_child(scene.button("Ремонт  %d ₽"%game.repair_price(),scene.repair))
	nav.add_child(scene.button("Сортировка",sort_items))

func select(key):
	selected=key
	var id=Grid.item(key)
	var count=scene.game.data.stacks.get(key,0)
	quantity.reset(count-1)
	split_button.disabled=count<2
	take.disabled=not id or not id[0] in ["U","A","B","W","M"]
	rotate.disabled=not id or grid.slots[key].size.x==grid.slots[key].size.y
	sell.disabled=not id or scene.C.ITEMS[id][1]<=0
	if id:
		var item=scene.C.ITEMS[id]
		info.text="%s   ×%d\n%.2f кг"%[item[0],count,item[2]*count]
		sell.text="Продать  %d ₽"%int(item[1]*(.5+.03*scene.game.skill(7)))
	else: info.text="Склад пуст"
	queue_redraw()

func sort_items():
	if pointer!=-1: return
	grid.arrange(scene.game.data,scene.game.storage(),true)
	custom_minimum_size.y=CELL*grid.rows
	scroll.scroll_vertical=0
	scene.persist()
	queue_redraw()
