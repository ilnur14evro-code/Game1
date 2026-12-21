extends RefCounted

const Grid=preload("res://systems/grid.gd")
const C=preload("res://catalog.gd")
const NAMES=["Защита","Аптечка","Документы"]
const KEYS=["safe","med","papers"]
const HINTS=["При гибели вещи сохранятся.","Для бинтов, геля и шин.\nТеряется при гибели.","Только документы.\nТеряется при гибели."]

# The two fitted inserts are leaves of the worn backpack. Neither accepts containers.
static func prepare(raid):
	if not raid.has("pockets"): raid.pockets={"med":{},"papers":{}}

static func contents(raid,source):
	if source in ["bag","safe"]: return raid[source]
	return raid.pockets[source]

static func limit(game,index):
	if index==0: return 4
	if index<1 or index>=KEYS.size() or not game.data.worn.B: return 0
	return 4 if game.data.worn.B=="B03" else 2

static func accepts(index,id):
	match index:
		0: return id[0] in ["U","C","D"]
		1: return id in ["U04","U05","U06"]
		2: return id[0]=="D"
	return false

static func can_move(game,index,inward,id,key,amount):
	var capacity=limit(game,index)
	if capacity==0 or game.raid.is_empty() or amount<1 or not C.ITEMS.has(id): return false
	var raid=game.raid
	var source="bag" if inward else KEYS[index]
	var layout=raid.get(source+"_layout",{})
	if key and (Grid.item(key)!=id or layout.get("stacks",{}).get(key,0)<amount): return false
	if contents(raid,source).get(id,0)<amount: return false
	var space=C.ITEMS[id][3]*amount
	if inward:
		return accepts(index,id) and game.cells(contents(raid,KEYS[index]))+space<=capacity
	return index!=0 or game.pack_cells()+space<=game.capacity()

static func move(game,index,inward,id,key,amount):
	if not can_move(game,index,inward,id,key,amount): return false
	var raid=game.raid
	var source="bag" if inward else KEYS[index]
	var target=KEYS[index] if inward else "bag"
	game.add(contents(raid,source),id,-amount)
	Grid.consume(raid.get(source+"_layout",{}),key,amount)
	game.add(contents(raid,target),id,amount)
	return true
