extends RefCounted
const C=preload("res://catalog.gd")
const WIDTH=10
var slots:={}
var rows:int

func dimensions(id,rotated):
	var cells=C.ITEMS[id][3]
	var extent=Vector2i(cells/2,2) if cells>=4 else Vector2i(cells,1)
	return Vector2i(extent.y,extent.x) if rotated else extent

func fits(id,rect):
	if rect.position.x<0 or rect.position.y<0 or rect.end.x>WIDTH or rect.end.y>rows: return false
	for key in slots:
		if key!=id and slots[key].intersects(rect): return false
	return true

func place(id,pos,rotated):
	var rect=Rect2i(pos,dimensions(id,rotated))
	if not fits(id,rect): return false
	slots[id]=rect
	return true

func arrange(data,capacity,sort=false):
	slots.clear()
	rows=ceili(capacity/float(WIDTH))
	var keys=data.stock.keys()
	keys.sort_custom(func(a,b): return C.ITEMS[a][3]>C.ITEMS[b][3])
	if not sort:
		for id in keys:
			var old=data.get("grid",{}).get(id)
			if old is Rect2i: place(id,old.position,old.size.y>old.size.x)
	for id in keys:
		if slots.has(id): continue
		var cell=0
		while not place(id,Vector2i(cell%WIDTH,cell/WIDTH),false):
			cell+=1
			if cell>=rows*WIDTH: rows+=2
	data.grid=slots
