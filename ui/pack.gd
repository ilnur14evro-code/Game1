extends VBoxContainer

const Pockets=preload("res://systems/pockets.gd")
var index:=0
const Board=preload("res://ui/item_grid.gd")
var quantity=preload("res://ui/quantity.gd").new()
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

func build(host,tab:=0):
	index=tab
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
	var tabs=HBoxContainer.new()
	middle.add_child(tabs)
	for i in Pockets.KEYS.size():
		var tab_button=scene.button(Pockets.NAMES[i],scene.inventory.bind(i),i==index)
		tab_button.custom_minimum_size.x=65
		tab_button.add_theme_font_size_override("font_size",16)
		tab_button.disabled=Pockets.limit(scene.game,i)==0
		tabs.add_child(tab_button)
	var capacity=scene.game.capacity()
	setup(bag,self,"bag",4 if capacity<=16 else (6 if capacity==30 else 5),capacity,344)
	var limit=Pockets.limit(scene.game,index)
	var source=Pockets.KEYS[index]
	var used=scene.game.cells(Pockets.contents(scene.game.raid,source))
	scene.line("%s   •   %d / %d"%[Pockets.NAMES[index],used,limit],18,scene.GOLD,middle)
	setup(safe,middle,source,2 if index==0 else limit,limit,140 if index==0 else 76)
	scene.line(Pockets.HINTS[index],16,scene.MINT,middle)
	scene.line("ВЫБРАНО",18,scene.GOLD,middle)
	info.add_theme_font_size_override("font_size",19)
	middle.add_child(info)
	middle.add_child(quantity)
	quantity.build(scene)
	quantity.changed.connect(update_amount)
	use_button=scene.button("Применить",use,true)
	transfer_button=scene.button("Защитить",transfer)
	split_button=scene.button("Разделить",func(): active.split_stack(quantity.amount))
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
	var contents=Pockets.contents(raid,source)
	board.grid.arrange(raid[field],capacity,false,contents)
	board.attach(parent,contents,height)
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
	quantity.reset(count)
	use_button.disabled=(protected and index!=1) or not id or id[0]!="U" or (id=="U05" and raid.hp>=100) or (id=="U04" and not raid.injury)
	drop_button.disabled=protected or not id
	rotate_button.disabled=not id or board.grid.slots[key].size.x==board.grid.slots[key].size.y
	info.text="Рюкзак пуст"
	if id: info.text="%s\n%d шт.   •   %.2f кг"%[scene.item_name(id),count,count*scene.C.ITEMS[id][2]]

func update_amount(amount):
	var key=active.selected
	var id=Board.Grid.item(key)
	var protected=active==safe
	var destination=["В защиту","В аптечку","В папку"][index]
	transfer_button.text=("В рюкзак" if protected else destination)+"  ×%d"%amount
	transfer_button.disabled=not Pockets.can_move(scene.game,index,not protected,id,key,amount)
	split_button.disabled=amount>=active.grid.profile.stacks.get(key,0)
	split_button.text="Отделить ×%d"%amount

func transfer():
	if not is_inside_tree() or transfer_button.disabled: return
	scene.transfer(Board.Grid.item(active.selected),active==bag,index,active.selected,quantity.amount)

func use():
	scene.use_item(Board.Grid.item(active.selected),index,active.selected,active==safe and index==1)

func drop():
	scene.drop_item(Board.Grid.item(active.selected),index,active.selected)
