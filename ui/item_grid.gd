extends Control
const Grid=preload("res://systems/grid.gd")
const CELL=68
var grid=Grid.new()
var scene
var selected=""
var icons={}
var info:Label
var scroll:ScrollContainer
var pointer=-1
var start:Vector2
var candidate:Rect2i
var dragging=false

signal selection(key:String)
signal outside_drop(position:Vector2)
signal hover_drop(position:Vector2)
var highlighted=false

func select(key):
	selected=key
	selection.emit(key)
	queue_redraw()

func attach(parent,stock,height):
	scroll=ScrollContainer.new()
	scroll.custom_minimum_size=Vector2(grid.width*CELL+20,height)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)
	scroll.add_child(self)
	custom_minimum_size=Vector2(CELL*grid.width,CELL*grid.rows)
	for id in stock: icons[id]=scene.ItemArt.texture(id)

func split_stack():
	if pointer!=-1 or not is_inside_tree(): return
	var amount=int(grid.profile.stacks.get(selected,0)/2)
	var next=grid.split(selected,amount)
	if not next:
		info.text="Освободите место для стопки"
		return
	if scene.persist():
		select(next)
		var rect=grid.slots[next]
		if rect.position.y*CELL<scroll.scroll_vertical:
			scroll.scroll_vertical=rect.position.y*CELL
		elif rect.end.y*CELL>scroll.scroll_vertical+scroll.size.y:
			scroll.scroll_vertical=ceili(rect.end.y*CELL-scroll.size.y)

func cancel_drag():
	if dragging: hover_drop.emit(Vector2(-1,-1))
	pointer=-1
	dragging=false
	scroll.scroll_deadzone=0
	queue_redraw()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(scroll):
		cancel_drag()

func turn():
	if pointer!=-1: return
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
			if dragging and not event.canceled and scroll.get_global_rect().has_point(global_position+p):
				var target=grid.move(selected,placement(p))
				if target and scene.persist(): select(target)
			elif dragging and not event.canceled:
				outside_drop.emit(global_position+p)
			cancel_drag()
	elif pointer==index and (dragging or p.distance_to(start)>9):
		dragging=true
		candidate=placement(p)
		hover_drop.emit(global_position+p)
		queue_redraw()
	if pointer==index: accept_event()

func placement(p:Vector2) -> Rect2i:
	var rect=grid.slots[selected]
	rect.position+=Vector2i(((p-start)/CELL).round())
	return rect

func _draw():
	for y in grid.rows:
		for x in grid.width:
			draw_rect(Rect2(x*CELL,y*CELL,CELL-2,CELL-2),Color("26292b"))
	for key in grid.slots:
		var id=Grid.item(key)
		var slot=grid.slots[key]
		var rect=Rect2(Vector2(slot.position)*CELL,Vector2(slot.size)*CELL).grow(-2)
		var active=key==selected
		draw_rect(rect,Color("524330") if active else Color("393e42"))
		draw_rect(rect,scene.GOLD if active else Color("606567"),false,1.5)
		var width=minf(rect.size.x,rect.size.y)-14
		draw_set_transform(rect.get_center(),PI/2 if slot.size.y>slot.size.x else 0.0)
		if id[0]=="W":
			draw_texture_rect(icons[id],Rect2(-96,-48,192,96),false)
		else:
			draw_texture_rect(icons[id],Rect2(-Vector2.ONE*width*.5,Vector2.ONE*width),false,Color("e1dbcd"))
		draw_set_transform(Vector2.ZERO)
		var count=grid.profile.stacks[key]
		if count>1:
			draw_rect(Rect2(rect.end-Vector2(34,21),Vector2(34,21)),Color("141617"))
			draw_string(ThemeDB.fallback_font,rect.end-Vector2(32,5),"×%d"%count,HORIZONTAL_ALIGNMENT_RIGHT,29,15)
	if highlighted:
		draw_rect(Rect2(Vector2.ZERO,size),scene.GOLD,false,4)
	if dragging:
		var shade=Color("82da9388") if grid.fits(selected,candidate) else Color("de594488")
		if grid.merge_target(selected,candidate): shade=Color("f6ae45aa")
		draw_rect(Rect2(Vector2(candidate.position)*CELL,Vector2(candidate.size)*CELL),shade)
