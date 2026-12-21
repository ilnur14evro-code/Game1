extends RefCounted

const C=preload("res://catalog.gd")
var width:=10
var slots:={}
var rows:int
var profile:Dictionary

static func item(key:String) -> String:
	return key.get_slice("#",0)

# Stock owns the items. Stacks only partition its totals for display.
static func reconcile(data:Dictionary,stock:Dictionary):
	var remaining=stock.duplicate()
	var stacks:Dictionary=data.get("stacks",{})
	var first={}
	for key in stacks.keys():
		var id=item(key)
		var count=mini(remaining.get(id,0),stacks[key])
		if count<=0:
			stacks.erase(key)
			continue
		stacks[key]=count
		remaining[id]-=count
		if not first.has(id): first[id]=key
	for id in remaining:
		if remaining[id]<=0: continue
		var key=first.get(id,id)
		stacks[key]=stacks.get(key,0)+remaining[id]
	data.stacks=stacks
	if data.has("grid"):
		for key in data.grid.keys():
			if not stacks.has(key): data.grid.erase(key)

static func consume(data:Dictionary,key:String,amount:=1):
	if key.is_empty(): return
	data.stacks[key]-=amount
	if data.stacks[key]==0:
		data.stacks.erase(key)
		data.grid.erase(key)

func dimensions(key,rotated):
	var cells=C.ITEMS[item(key)][3]
	var extent=Vector2i(cells/2,2) if cells>=4 else Vector2i(cells,1)
	return Vector2i(extent.y,extent.x) if rotated else extent

func fits(key,rect):
	if rect.position.x<0 or rect.position.y<0 or rect.end.x>width or rect.end.y>rows: return false
	for other in slots:
		if other!=key and slots[other].intersects(rect): return false
	return true

func place(key,pos,rotated):
	var rect=Rect2i(pos,dimensions(key,rotated))
	if not fits(key,rect): return false
	slots[key]=rect
	return true

func first_free(key):
	for cell in rows*width:
		if place(key,Vector2i(cell%width,cell/width),false): return true
	return false

func arrange(data,capacity,sort=false,contents=null):
	profile=data
	reconcile(data,data.stock if contents==null else contents)
	slots={}
	rows=ceili(capacity/float(width))
	var keys=data.stacks.keys()
	keys.sort_custom(func(a,b): return C.ITEMS[item(a)][3]>C.ITEMS[item(b)][3])
	if not sort:
		for key in keys:
			var old=data.get("grid",{}).get(key)
			if old is Rect2i: place(key,old.position,old.size.y>old.size.x)
	for key in keys:
		if slots.has(key): continue
		# Extraction can put stock over capacity. Keep surplus reachable.
		while not first_free(key): rows+=2
	data.grid=slots

func split(key:String,amount:int) -> String:
	if amount<=0 or amount>=profile.stacks.get(key,0): return ""
	var serial=profile.get("next_stack",1)
	var next=item(key)+"#"+str(serial)
	if slots.has(next) or not first_free(next): return ""
	profile.next_stack=serial+1
	profile.stacks[key]-=amount
	profile.stacks[next]=amount
	return next

func merge_target(key:String,rect:Rect2i) -> String:
	for other in slots:
		if other!=key and item(other)==item(key) and slots[other].position==rect.position:
			return other
	return ""

func move(key:String,rect:Rect2i) -> String:
	if not slots.has(key) or slots[key].size!=rect.size: return ""
	var target=merge_target(key,rect)
	if target:
		profile.stacks[target]+=profile.stacks[key]
		profile.stacks.erase(key)
		slots.erase(key)
		return target
	if not fits(key,rect): return ""
	slots[key]=rect
	return key
