extends RefCounted

const ITEMS = ["Перевязочный пакет", "Гель отдыха", "Крепёж", "Пломба Старосты"]
const PRICE = [2000, 4000, 8000, 0]
const QUESTS = ["Дежурный медпункт", "След фельдшера", "Старый журнал", "Набор для смены", "Возвращение помощи"]
const TASKS = ["Сверьте метку у медпункта", "Проверьте сад и правление за одну вылазку", "Заберите сводку из правления", "Сдайте один перевязочный пакет со склада", "Медпункт → правление → дальний выход"]
const REWARD = [6000, 7000, 8000, 8000, 11000]
const XP = [900, 1300, 1800, 1600, 2400]
const SITES = ["Медпункт", "Сад", "Правление"]
const POINTS = [Vector3(-3,0,1), Vector3(3,0,-15), Vector3(-3,0,-32)]
const EXITS = [Vector3(0,0,22), Vector3(0,0,-48), Vector3(3,0,-36)]
const GATES = ["Южный выход", "Дальний выход", "Калитка"]
var slot := 1
var data: Dictionary
var raid: Dictionary:
	get: return data.raid

func fresh():
	data = dict_default()

func dict_default() -> Dictionary:
	return {"format":1, "slot":slot, "revision":0, "cash":216000, "stock":[1,2,0,0],
		"quest":0, "accepted":false, "report":false, "xp":0, "wins":0, "losses":0,
		"raid":{}, "summary":"", "packed":0}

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
		if state is Dictionary and state.get("format") == 1 and state.get("slot") == slot and state.get("revision",0) > data.revision:
			data = state
	return not exists or data.revision > 0

func save() -> bool:
	data.revision += 1
	data.time = Time.get_unix_time_from_system()
	var payload := var_to_str(data)
	var file := FileAccess.open(path(data.revision % 2), FileAccess.WRITE)
	if file:
		file.store_line(payload.sha256_text())
		file.store_string(payload)
		file.flush()
		if file.get_error() == OK: return true
	data.revision -= 1
	return false

func start() -> bool:
	if not raid.is_empty(): return false
	var enemies := []
	for i in 3:
		if i == 2 and randf() >= 0.18: break
		enemies.append({"pos":[Vector3(2,1,-9),Vector3(-2,1,-26),Vector3(1,1,-34)][i],
			"hp":150 if i == 2 else 60,"cool":1.5})
	data.raid = {"pos":Vector3(0,1.1,10), "yaw":0.0, "pitch":0.0, "hp":100,
		"bag":[0,data.packed,0,0], "visited":[false,false,false], "taken":[false,false,false],
		"loot":[[0,1],[1,2],[2,randi_range(0,1)]], "exit":-1, "seconds":0.0,
		"enemies":enemies,"elapsed":0.0,"shots":12,"reload":0.0,"cool":0.0}
	data.packed = 0
	return true

func search(i:int):
	if raid.taken[i]: return
	raid.taken[i] = true
	if data.quest != 4 or i != 2 or raid.visited[0]:
		raid.visited[i] = true
	for item in raid.loot[i]: raid.bag[item] += 1

func ready_for_report(gate:int) -> bool:
	if not data.accepted: return false
	var v = raid.visited
	match data.quest:
		0: return v[0]
		1: return v[1] and v[2]
		2: return v[2]
		4: return v[0] and v[2] and gate == 1
	return false

func finish(success:bool) -> bool:
	if raid.is_empty(): return false
	var bag = raid.bag
	if success and raid.hp > 0 and raid.seconds >= 5 and raid.exit >= 0:
		data.wins += 1
		data.report = data.report or ready_for_report(raid.exit)
		for i in bag.size(): data.stock[i] += bag[i]
		data.summary = "Эвакуация  •  На склад: %d шт." % bag.reduce(func(a,b): return a+b)
	else:
		data.losses += 1
		data.summary = "Вылазка потеряна  •  Потеряно: %d шт." % bag.reduce(func(a,b): return a+b)
	data.raid = {}
	return true

func quest_action():
	var q:int = data.quest
	if q >= QUESTS.size() or not raid.is_empty(): return
	if not data.accepted:
		data.accepted = true
		return
	if q == 3:
		if data.stock[0] < 1: return
		data.stock[0] -= 1
	elif not data.report: return
	data.cash += REWARD[q]
	data.xp += XP[q]
	data.summary = "Доктор  •  +%d ₽   +%d XP" % [REWARD[q], XP[q]]
	data.quest += 1
	data.accepted = false
	data.report = false

func trade(i:int, buy:bool):
	if not raid.is_empty(): return
	if buy and i in [0,1] and data.cash >= PRICE[i]:
		data.cash -= PRICE[i]
		data.stock[i] += 1
	elif not buy and data.stock[i] > 0 and PRICE[i] > 0:
		data.stock[i] -= 1
		data.cash += int(PRICE[i]*0.5)
