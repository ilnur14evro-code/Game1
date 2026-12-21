extends RefCounted
const C = preload("res://catalog.gd")
const Pockets=preload("res://systems/pockets.gd")
const Grid=preload("res://systems/grid.gd")
const DAMAGE = [27,32,37,24,26,31,38,40,42]
const INTERVAL = [.55,.48,.45,.43,.42,.4,.75,.78,.72]
const MAG = [12,16,18,20,24,28,8,10,12]
const ARMOR = [.18,.32,.45,.22,.28,.39]
const TURN = [[610,3700,7400],[390,2350,4700],[500,3020,6050],[280,1680,3360],[360,2180,4370],[300,1850,3700],[190,1170,2350],[140,840,1680]]
const GATES = ["Южный выход","Дальний выход","Калитка","Транспорт"]
const EXITS = [Vector3(0,0,22),Vector3(0,0,-48),Vector3(3,0,-36),Vector3(-4,0,-9)]
const POINTS = {
	"VIL":[[-8,1],[3,-15],[-3,-32]], "FOR":[[5,0],[-8,-18],[4,-34]],
	"PAS":[[-4,-3],[0,-17],[9,-31]], "QUA":[[6,1],[-5,-14],[9,-32]],
	"SUB":[[-6,-4],[7,-10],[-5,-33]], "EST":[[4,0],[-7,-20],[7,-30]],
	"CTY":[[-9,-2],[0,-19],[10,-32]], "RAI":[[5,-3],[9,-22],[-7,-32]],
	"DAM":[[-6,-1],[5,-15],[8,-35]], "MIL":[[6,-3],[-9,-19],[4,-33]]}
var slot := 1
var data: Dictionary
var raid: Dictionary:
	get: return data.raid
var zone: String:
	get: return data.map if raid.is_empty() else raid.zone
var sites: Array:
	get: return C.MAPS[zone][1]
var boss: Array:
	get: return C.BOSSES.get(zone,["",0,""])
var weapon:int:
	get: return int(data.worn.W.substr(1))-1 if data.worn.W else 0
var magazine:int:
	get: return MAG[weapon]+(3 if data.worn.M=="M09" else 0)
var level:int:
	get:
		var n := 1
		while n<70 and data.xp>=n*1150+150*n*(n-1): n+=1
		return n
var mission:Array:
	get:
		var n:int = data.progress[data.trader]
		return C.QUESTS[data.trader][n] if n<20 else []
var step:int:
	get: return data.progress[data.trader]%5

func point(i:int) -> Vector3:
	var p = POINTS[zone][i]
	return Vector3(p[0],0,p[1])

func _init():
	fresh()

func fresh():
	data = dict_default()

func dict_default() -> Dictionary:
	return {"format":2,"slot":slot,"revision":0,"cash":216000,"stock":{"U04":1,"U05":2,"W01":2,"A01":2,"B01":2,"U01":2,"U02":1},
		"worn":{"W":"W02","A":"A02","B":"B02","M":"","O":""},"packed":{},"condition":100.0,"armor":100.0,
		"progress":[0,0,0,0,0,0,0,0],"turn":[0,0,0,0,0,0,0,0],"trader":1,"accepted":false,"report":false,
		"rooms":[0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0],"skills":[0,0,0,0,0,0,0,0,0,0],
		"claimed":{},"history":[],"map":"VIL","xp":0,"wins":0,"losses":0,"raid":{},"summary":"","kills":0,"visited":{}}

func path(index:int) -> String:
	return "user://game1-%d-%d.save" % [slot,index]

# Alternate complete snapshots so an interrupted write leaves the previous one intact.
func load_slot(number:int) -> bool:
	slot = number
	fresh()
	var exists := false
	for i in 2:
		if not FileAccess.file_exists(path(i)): continue
		exists = true
		var file := FileAccess.open(path(i), FileAccess.READ)
		if not file: continue
		var digest := file.get_line()
		var payload := file.get_buffer(file.get_length()-file.get_position()).get_string_from_utf8()
		if digest != payload.sha256_text(): continue
		var state = str_to_var(payload)
		if state is Dictionary and state.get("format") == 2 and state.get("slot") == slot and state.get("revision",0) > data.revision:
			data = state
			if not raid.is_empty():
				Pockets.prepare(raid)
				sync_zone()
	return not exists or data.revision > 0

func save() -> bool:
	Grid.reconcile(data,data.stock)
	for source in ["bag"]+Pockets.KEYS:
		if raid.has(source+"_layout"):
			Grid.reconcile(raid[source+"_layout"],Pockets.contents(raid,source))
	var revision:int = data.revision + 1
	var state := data.duplicate(false)
	state.revision = revision
	state.time = Time.get_unix_time_from_system()
	var payload := var_to_str(state)
	var destination := path(revision % 2)
	var pending := destination + ".pending"
	var file := FileAccess.open(pending, FileAccess.WRITE)
	if not file: return false
	file.store_line(payload.sha256_text())
	file.store_string(payload)
	file.flush()
	var written := file.get_error() == OK
	file.close()
	if not written: return false
	# Publish only a complete snapshot. The loader ignores unfinished writes.
	if DirAccess.rename_absolute(pending, destination) != OK: return false
	data.revision = revision
	data.time = state.time
	return true


func add(inv:Dictionary,id:String,n:=1):
	var total:int = inv.get(id,0)+n
	if total>0: inv[id]=total
	else: inv.erase(id)

func merge(inv:Dictionary,source:Dictionary,factor:=1):
	for id in source: add(inv,id,source[id]*factor)

func contains(inv:Dictionary,req:Dictionary) -> bool:
	for id in req:
		if inv.get(id,0)<req[id]: return false
	return true

func cells(inv:Dictionary) -> int:
	var n:=0
	for id in inv: n+=C.ITEMS[id][3]*inv[id]
	return n

func capacity() -> int:
	return [8,16,25,30][int(data.worn.B.substr(1))]

func storage() -> int:
	return [160,200,260,340][data.rooms[0]]+data.rooms[9]*12

func pack_cells() -> int:
	var total=cells(raid.bag)
	for pocket in raid.pockets.values(): total+=cells(pocket)
	return total

func mass() -> float:
	var kg:=0.0
	for id in data.worn.values():
		if id: kg+=C.ITEMS[id][2]
	for inv in [raid.bag,raid.safe]+raid.pockets.values():
		for id in inv: kg+=C.ITEMS[id][2]*inv[id]
	return kg-(.15 if data.worn.M=="M05" else 0.0)

func rank(t:int) -> int:
	var n:=1
	for i in 3:
		if level>=[12,32,50][i] and data.progress[t]>=[2,9,18][i] and data.turn[t]>=TURN[t][i]*1000: n+=1
	return n

func has_stack(id:String,key:String) -> bool:
	return key.is_empty() or (Grid.item(key)==id and data.get("stacks",{}).get(key,0)>0)

func trade(id:String,buy:bool,t:int,key:="") -> bool:
	if not raid.is_empty(): return false
	var price:int = C.ITEMS[id][1]
	if price<=0: return false
	if buy:
		if rank(t)<C.SHOPS[t].get(id,99) or data.cash<price or cells(data.stock)+C.ITEMS[id][3]>storage(): return false
		data.cash-=price
		add(data.stock,id)
	else:
		if not data.stock.has(id) or not has_stack(id,key): return false
		price=int(price*(.5+.03*skill(7)))
		add(data.stock,id,-1)
		Grid.consume(data,key)
		data.cash+=price
	data.turn[t]+=price
	return true

func equip(id:String,key:="") -> bool:
	if not has_stack(id,key): return false
	if not raid.is_empty() or not data.stock.has(id): return false
	var kind := id.left(1)
	if kind=="U":
		if cells(data.packed)>=capacity(): return false
		add(data.packed,id)
	elif kind in ["A","B","W","M"]:
		if kind=="M":
			var index:=int(id.substr(1))
			if [0,0,1,2,0,1,2,1,2,0][index]!=weapon/3: return false
			kind="O" if index<=3 else "M"
		if kind=="W":
			if data.condition<100: return false
			for k in ["M","O"]:
				if data.worn[k]: add(data.stock,data.worn[k])
				data.worn[k]=""
		if kind=="A" and data.armor<100: return false
		if kind=="B" and cells(data.packed)>[0,16,25,30][int(id.substr(1))]: return false
		if data.worn[kind]: add(data.stock,data.worn[kind])
		data.worn[kind]=id
	else: return false
	add(data.stock,id,-1)
	Grid.consume(data,key)
	return true

func practice(i:int,n:=1):
	data.skills[i]=mini(5000,data.skills[i]+n)

func skill(i:int) -> float:
	return data.skills[i]/5000.0

func repair_price() -> int:
	return ceili((200-data.armor-data.condition)*48*(1-.1*skill(5)-.03*data.rooms[8]))

func repair():
	var cost:=repair_price()
	if cost>0 and data.cash>=cost:
		data.cash-=cost
		data.armor=100.0
		data.condition=100.0
		practice(5,10)

func improve(i:int) -> bool:
	var n:int=data.rooms[i]
	var dep:int=C.ROOMS[i][1]
	if not raid.is_empty() or n>=3 or (dep>0 and data.rooms[dep-1]==0): return false
	var cost:int=[20000,60000,120000][n]
	if data.cash<cost: return false
	data.rooms[i]+=1
	data.cash-=cost
	practice(8,10)
	return true

func craft(i:int) -> bool:
	var rc=C.CRAFT[i]
	var fee:=ceili(rc[3]*(1-.1*skill(8)))
	if not raid.is_empty() or data.rooms[rc[0]]<rc[1] or data.cash<fee or not contains(data.stock,rc[2]): return false
	if cells(data.stock)-cells(rc[2])+cells(rc[4])>storage(): return false
	data.cash-=fee
	merge(data.stock,rc[2],-1)
	merge(data.stock,rc[4])
	practice(8,5)
	return true

func start() -> bool:
	if not raid.is_empty() or data.condition<=0: return false
	data.raid={"zone":data.map,"maps":{},"pos":Vector3(0,1.1,10),"yaw":0.0,"pitch":0.0,"hp":100.0,
		"bag":data.packed.duplicate(),"safe":{},"seconds":0.0,"exit":-1,"elapsed":0.0,"shots":magazine,
		"reserve":36,"reload":0.0,"cool":0.0,"stamina":100.0,"rest":0.0,"food":100.0,"water":100.0,
		"fatigue":0.0,"warmth":80.0+[0,5,8,10][data.rooms[14]],"injury":0,"splint":0.0,"lamp":0.0,"heat":0,"xp":0,"kills":0,"proof":false}
	data.packed.clear()
	Pockets.prepare(raid)
	enter(data.map)
	return true

func enter(dest:String):
	raid.zone=dest
	raid.pos=Vector3(0,1.1,10)
	raid.yaw=0.0
	raid.pitch=0.0
	raid.exit=-1
	raid.seconds=0.0
	if not raid.maps.has(dest):
		var enemies:=patrols(dest)
		var loot:=[]
		var pool:=C.ITEMS.keys().filter(func(k): return k[0] in ["C","T","V","M","U"])
		for i in 3:
			var items:Dictionary={}
			add(items,["U04","U05","C02"][i])
			add(items,"U05" if i==0 else pool.pick_random())
			add(items,pool.pick_random())
			if i==2: add(items,"W%02d"%randi_range(1,9))
			if i==1 and data.accepted and mission[2]==dest and step==3: merge(items,mission[6])
			loot.append(items)
		raid.maps[dest]={"enemies":enemies,"loot":loot,"visited":[false,false,false],"drops":[],"caches":caches(dest)}
	for k in ["enemies","loot","visited","drops","caches"]: raid[k]=raid.maps[dest][k]

func sync_zone():
	for k in ["enemies","loot","visited","drops","caches"]: raid.maps[zone][k]=raid[k]

func travel(dest:String) -> bool:
	if raid.is_empty() or not dest in C.MAPS[zone][2]: return false
	sync_zone()
	enter(dest)
	return true

func search(i:int) -> Dictionary:
	var found:={}
	if not raid.visited[i]:
		if data.accepted and zone==mission[2] and step==4 and i==2 and not raid.visited[0]: return found
		raid.visited[i]=true
		raid.xp+=220
		practice(3,10)
		if data.accepted and zone==mission[2] and step==2 and i==2:
			add(raid.loot[i],mission[3].split("IT-")[1].left(3))
	var source:Dictionary=raid.loot[i]
	for id in source.keys():
		while source.has(id) and pack_cells()+C.ITEMS[id][3]<=capacity() and mass()+C.ITEMS[id][2]<=60:
			add(raid.bag,id)
			add(found,id)
			add(source,id,-1)
	if ready_for_report(-1): raid.proof=true
	return found

func ready_for_report(gate:int) -> bool:
	if not data.accepted: return false
	if raid.proof and step in [0,1]: return true
	if step==2:
		var id:String=mission[3].split("IT-")[1].left(3)
		return raid.bag.has(id) or raid.safe.has(id) or raid.pockets.papers.has(id)
	if zone!=mission[2]: return false
	match step:
		0: return raid.visited[0]
		1: return raid.visited[1] and raid.visited[2]
		4: return raid.visited[0] and raid.visited[2] and gate==1
	return false

func finish(success:bool) -> bool:
	if raid.is_empty(): return false
	var win:bool=success and raid.hp>0 and raid.seconds>=5 and raid.exit>=0
	if win and raid.exit==3:
		if data.cash<8000: return false
		data.cash-=8000
	merge(data.stock,raid.safe)
	if win:
		data.wins+=1
		data.report=data.report or ready_for_report(raid.exit)
		merge(data.stock,raid.bag)
		for pocket in raid.pockets.values(): merge(data.stock,pocket)
		for key in raid.maps: data.visited[key]=true
		practice(1,pack_cells())
		practice(2,raid.bag.size())
		practice(7,raid.bag.size())
		data.summary="Выход  •  Добыча на складе  •  +%d XP"%(raid.xp+400)
		data.xp+=raid.xp+400
	else:
		data.losses+=1
		data.summary="Гибель  •  Рюкзак потерян  •  Защищённые вещи возвращены"
		for k in data.worn: data.worn[k]=""
		data.condition=100.0
		data.armor=100.0
		data.xp+=int(raid.xp*.6)
	data.kills+=raid.kills
	data.raid={}
	return true

func quest_action() -> bool:
	if not raid.is_empty() or mission.is_empty() or level<mission[1]: return false
	if not data.accepted:
		data.accepted=true
		data.map=mission[2]
		return true
	if step==3:
		if not contains(data.stock,mission[6]): return false
		merge(data.stock,mission[6],-1)
	elif not data.report: return false
	if step==2:
		add(data.stock,mission[3].split("IT-")[1].left(3),-1)
		practice(9,10)
	var key="%d-%d"%[data.trader,data.progress[data.trader]]
	var money=0 if data.claimed.has(key) else mission[4]
	data.claimed[key]=true
	data.cash+=money
	data.xp+=mission[5]
	data.summary="%s   •   +%d ₽   +%d XP"%[C.TRADERS[data.trader],money,mission[5]]
	data.progress[data.trader]+=1
	data.accepted=false
	data.report=false
	return true
const CHANCES=[
	[55,25,14,4,2,0],[27,20,41,8,4,0],[17,45,5,23,10,0],
	[25,12,23,6,0,34],[35,12,10,13,25,5],[10,20,5,16,35,14]]
const SOURCES=["Полка","Бытовой ящик","Сервисный ящик","Снаряжение","Тайник","Кладовая"]

func caches(dest:String) -> Array:
	var result:=[]
	var rng:=RandomNumberGenerator.new()
	rng.seed=dest.hash()
	var count:int=C.MAPS[dest][4][0]-3
	var shelves:int=C.MAPS[dest][4][1]
	for i in count+shelves:
		var source:=0
		if i<count:
			source=1 if i<count*.25 else (2 if i<count*.6 else 3)
			if i==count-2: source=4
			if i==count-1: source=5
		var roll:=randi_range(0,99)
		var item:=""
		for j in 6:
			roll-=CHANCES[source][j]
			if roll<0:
				if j>0:
					var prefixes=["","C","U","T","V","WABM"][j]
					item=C.ITEMS.keys().filter(func(k): return k[0] in prefixes).pick_random()
				break
		var side:=1 if i%2 else -1
		var p:=Vector3(side*(4.4 if i<count else 10.1),0,17-6.0*floori(i*.5))
		if i>=count: p.z=17-6.0*floori((i-count)*.5)
		if dest=="VIL" and i>=count:
			p=Vector3(side*8.15,0,32-16*floori((i-count)*.5))
			if p.z< -48: p=Vector3(side*13,0,3*i-70)
		if dest=="DAM" and p.x< -9: p.x=-8
		if dest=="QUA" and absf(p.x)>9: p.x=side*8.5
		if dest=="CTY" and absf(p.x)>9: p.x=side*8
		if dest=="PAS" and absf(p.x)>9: p.x=side*7.5
		if dest=="FOR" and i<count: p.x=side*3.55
		if dest!="VIL":
			p.z+=rng.randf_range(-2.2,2.2)
			p.x+=rng.randf_range(-1.3,1.3)
			if i>=count and dest in ["EST","MIL","CTY","SUB","RAI"] and i%3!=0:
				var lane:=clampi(roundi(p.z/13),-4,2)
				p=Vector3(side*(16+posmod(lane,3)+rng.randf_range(-2.6,2.6)),0,lane*13+rng.randf_range(-3,3))
			if dest=="DAM": p.x=maxf(-8.6,p.x)
		elif i<count:
			p.z+=rng.randf_range(-1.5,1.5)
		result.append({"pos":p,"kind":source,"item":item,"taken":false})
	return result

func loot_cache(i:int) -> String:
	var cache=raid.caches[i]
	if cache.taken: return ""
	if cache.kind==5 and not raid.visited[2]: return "Нужна отметка: "+sites[2]
	var item=cache.item
	if item and (pack_cells()+C.ITEMS[item][3]>capacity() or mass()+C.ITEMS[item][2]>60): return "Рюкзак заполнен"
	cache.taken=true
	raid.xp+=35
	if item:
		add(raid.bag,item)
		return C.ITEMS[item][0]
	return "Пусто"

func patrols(dest:String) -> Array:
	var squad:=[]
	var count:int=C.MAPS[dest][4][2]
	var leader:bool=randf()<boss[1]
	for i in count:
		var special:bool=leader and i==2
		var side:=1 if i%2 else -1
		var pos:=Vector3(side*(5+i%5),1,-7-(i-3)*3.7)
		if i>=3 and dest in ["EST","CTY","RAI","MIL","SUB"] and i%2==1:
			var lane:=clampi(roundi(pos.z/13),-4,1)
			pos=Vector3(side*(16+posmod(lane,3)),1,lane*13.0)
		if dest=="VIL": pos=Vector3(side*8,1,16-floori((i-3)/2.0)*16)
		if i<3: pos=[Vector3(2,1,-9),Vector3(-2,1,-26),Vector3(1,1,-34)][i]
		var tier:=i%3
		var hp:float=150.0 if special else [75,100,125][tier]
		squad.append({"pos":pos,"hp":hp,"max":hp,"boss":special,"cool":1.5,"tier":tier,
			"attention":0.0,"memory":0.0,"target":pos,"yaw":PI if i<3 else i*1.6,"seen":false,"sense":0.0})
	return squad
