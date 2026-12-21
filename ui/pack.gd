extends VBoxContainer

const Board=preload("res://ui/item_grid.gd")
var bag=Board.new()
var safe=Board.new()
var active
var scene
var info=Label.new()
var transfer_button:Button
var use_button:Button
var drop_button:Button
var split_button:Button
var rotate_button:Button

func build(host):
	scene=host
	var row=scene.row()
	row.add_child(self)
	custom_minimum_size.x=398
	add_theme_constant_override("separation",10)
	var middle=VBoxContainer.new()
	middle.custom_minimum_size.x=316
	row.add_child(middle)
	var actions=VBoxContainer.new()
	actions.custom_minimum_size.x=265
	actions.add_theme_constant_override("separation",10)
	row.add_child(actions)
	scene.line("РЮКЗАК",18,scene.GOLD,self)
	scene.line("ЗАЩИЩЁННЫЙ КОНТЕЙНЕР",18,scene.GOLD,middle)
	var capacity=scene.game.capacity()
	setup(bag,self,"bag",4 if capacity<=16 else 5,capacity,344)
	setup(safe,middle,"safe",4,4,80)
	scene.line("Перетащите сюда вещь,\nчтобы сохранить при гибели.",18,scene.MINT,middle)
	scene.line("ВЫБРАНО",18,scene.GOLD,middle)
	info.add_theme_font_size_override("font_size",19)
	middle.add_child(info)
	use_button=scene.button("Применить",use,true)
	transfer_button=scene.button("Защитить",transfer)
	split_button=scene.button("Разделить",func(): active.split_stack())
	rotate_button=scene.button("Повернуть",func(): active.turn())
	drop_button=scene.button("Оставить",drop)
	for button in [use_button,transfer_button,split_button,rotate_button,drop_button]:
		actions.add_child(button)
	scene.column.add_child(scene.button("Продолжить вылазку",scene.resume,true))
	var first=bag if bag.grid.slots or not safe.grid.slots else safe
	first.select(first.grid.slots.keys()[0] if first.grid.slots else "")

func setup(board,parent,source,width,capacity,height):
	var raid=scene.game.raid
	var field=source+"_layout"
	if not raid.has(field): raid[field]={}
	board.scene=scene
	board.info=info
	board.grid.width=width
	board.grid.arrange(raid[field],capacity,false,raid[source])
	board.attach(parent,raid[source],height)
	board.selection.connect(select.bind(board))
	board.hover_drop.connect(hover.bind(board))
	board.outside_drop.connect(drop_on_board.bind(board))

func hover(pos,source):
	var target=safe if source==bag else bag
	target.highlighted=not transfer_button.disabled and target.scroll.get_global_rect().has_point(pos)
	target.queue_redraw()

func drop_on_board(pos,source):
	if not is_inside_tree() or source!=active or transfer_button.disabled: return
	var target=safe if source==bag else bag
	if target.scroll.get_global_rect().has_point(pos): transfer()

func select(key,board):
	active=board
	var other=safe if board==bag else bag
	other.cancel_drag()
	other.selected=""
	var id=Board.Grid.item(key)
	var count=board.grid.profile.stacks.get(key,0)
	var protected=board==safe
	var raid=scene.game.raid
	transfer_button.text="В рюкзак  ×1" if protected else "В защиту  ×1"
	transfer_button.disabled=not id or (not protected and not id[0] in ["U","C","D"])
	if id and not transfer_button.disabled:
		var free=scene.game.capacity()-scene.game.cells(raid.bag) if protected else 4-scene.game.cells(raid.safe)
		transfer_button.disabled=free<scene.C.ITEMS[id][3]
	use_button.disabled=protected or not id or id[0]!="U" or (id=="U05" and raid.hp>=100) or (id=="U04" and not raid.injury)
	drop_button.disabled=protected or not id
	split_button.disabled=count<2
	rotate_button.disabled=not id or board.grid.slots[key].size.x==board.grid.slots[key].size.y
	info.text="Рюкзак пуст"
	if id: info.text="%s\n%d шт.   •   %.2f кг"%[scene.item_name(id),count,count*scene.C.ITEMS[id][2]]

func transfer():
	scene.transfer(Board.Grid.item(active.selected),active==bag,0,active.selected)

func use():
	scene.use_item(Board.Grid.item(active.selected),0,active.selected)

func drop():
	scene.drop_item(Board.Grid.item(active.selected),0,active.selected)
