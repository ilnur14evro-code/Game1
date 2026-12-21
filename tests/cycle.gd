extends SceneTree
const C = preload("res://campaign.gd")
func _initialize():
	run.call_deferred()

func run():
	# Never run against user profiles.
	if OS.get_environment("GAME1_TEST") != "isolated" or FileAccess.file_exists("user://game1-1-1.save") or FileAccess.file_exists("user://game1-1-0.save"):
		quit(2)
		return
	preload("res://tests/stacks.gd").run()
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	assert(scene.screen == "profiles")
	scene.select(1)
	scene.store()
	var board=scene.column.get_child(2).get_child(1).get_child(0)
	var stock=scene.game.data.stock.duplicate()
	await process_frame
	await process_frame
	board.select("W01")
	board.split_button.pressed.emit()
	var part_key=board.selected
	assert(board.grid.profile.stacks[part_key]==1)
	var start_pos=board.global_position+Vector2(board.grid.slots[part_key].position)*board.CELL+Vector2(24,24)
	var end_pos=board.global_position+Vector2(24,24)
	await drag(start_pos,end_pos,true)
	assert(board.grid.slots.has(part_key))
	await drag(start_pos,end_pos,false)
	assert(not board.grid.slots.has(part_key) and board.grid.profile.stacks.W01==2)
	assert(scene.game.data.stock==stock)
	print("PASS: cancelled touch and drag merge")
	assert(not board.grid.place("W01",Vector2i(-1,0),true))
	assert(not board.grid.place("W01",board.grid.slots.A01.position,true))
	assert(board.grid.place("W01",Vector2i(1,6),true))
	assert(scene.persist())
	var copy=C.new()
	assert(copy.load_slot(1) and copy.data.stock==stock)
	assert(copy.data.grid.W01==Rect2i(1,6,2,3))
	print("PASS: warehouse layout and ownership")
	scene.doctor()
	scene.quest()
	scene.equip("U05",0)
	scene.begin()
	for i in 40: await physics_frame
	var g = scene.game
	assert(scene.overlay.pick(scene.overlay.location("pause"))=="pause")
	assert(scene.overlay.pick(scene.overlay.location("fire"))=="fire")
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	touch.position = scene.center()+Vector2.UP*85
	scene._input(touch)
	for i in 20: await physics_frame
	touch.index = 1
	touch.position = Vector2(850,400)
	scene._input(touch)
	var drag := InputEventScreenDrag.new()
	drag.index = 1
	drag.relative = Vector2(40,20)
	scene._input(drag)
	assert(scene.player.is_on_floor() and scene.player.position.z < 9 and scene.eye.rotation.x < 0 and scene.player.rotation.y < 0)
	scene.reset_input()
	scene.player.position = Vector3(-3,1.1,0)
	scene.player.rotation.y = 0
	scene.stick = Vector2.LEFT
	for i in 60: await physics_frame
	scene.reset_input()
	assert(scene.player.position.x < -7.5 and scene.player.is_on_floor())
	await physics_frame
	await physics_frame
	scene.search()
	assert(g.raid.bag.U04>=1 and g.raid.bag.U05>=2)
	scene.inventory()
	var pack=scene.column.get_child(3).get_child(0)
	var total=g.raid.bag.U05
	pack.bag.select("U05")
	pack.split_button.pressed.emit()
	var part=pack.bag.selected
	assert(part!="U05" and g.raid.bag.U05==total)
	pack.transfer_button.pressed.emit()
	assert(g.raid.safe.U05==1 and g.raid.bag.U05==total-1)
	scene.transfer("U05",true,0,part)
	assert(g.raid.safe.U05==1)
	pack=scene.column.get_child(3).get_child(0)
	await process_frame
	await process_frame
	await drag(pack.safe.global_position+Vector2(24,24),pack.bag.global_position+Vector2(24,24),false)
	assert(g.raid.safe.is_empty() and g.raid.bag.U05==total)
	pack=scene.column.get_child(3).get_child(0)
	pack.bag.select("U05")
	pack.quantity.more.pressed.emit()
	assert(pack.quantity.amount==2)
	scene.transfer("U05",true,0,"U05",total+1)
	assert(g.raid.safe.is_empty())
	pack.transfer_button.pressed.emit()
	assert(g.raid.safe.U05==2 and g.raid.bag.get("U05",0)==total-2)
	scene.transfer("U05",false,0,"U05",2)
	assert(g.raid.safe.is_empty() and g.raid.bag.U05==total)
	scene.inventory(1)
	pack=scene.column.get_child(3).get_child(0)
	pack.bag.select("U05")
	pack.quantity.more.pressed.emit()
	pack.transfer_button.pressed.emit()
	assert(g.raid.pockets.med.U05==2)
	g.raid.hp=80
	scene.command("heal")
	assert(g.raid.hp==100 and g.raid.pockets.med.U05==1)
	scene.transfer("U05",false,1)
	assert(g.raid.pockets.med.is_empty() and g.raid.bag.U05==total-1)
	# Restore the consumed test fixture before the existing extraction checks.
	g.add(g.raid.bag,"U05")
	print("PASS: pack split, exact quantity, protection, field medicine and return")
	scene.resume()
	scene.stick = Vector2.RIGHT
	for i in 60: await physics_frame
	scene.reset_input()
	assert(scene.player.position.x > -4 and scene.player.is_on_floor())
	scene.pause_game()
	scene.edit_layout()
	var old_size=scene.overlay.radius("fire")
	scene.resize_control(.1)
	assert(scene.overlay.radius("fire")>old_size)
	scene.change_profile()
	assert(scene.options.profile==3 and scene.overlay.controls.has("secondary"))
	scene.change_profile()
	scene.change_profile()
	assert(scene.options.profile==2 and scene.overlay.radius("fire")>old_size)
	scene.end_layout(false)
	assert(is_equal_approx(scene.overlay.radius("fire"),old_size))
	preload("res://tests/layouts.gd").run(scene)
	await preload("res://tests/running.gd").run(scene)
	await preload("res://tests/cover.gd").run(scene)
	scene.pause_game()
	var shadow_state = scene.sun.shadow_enabled
	scene.set_option("shadows",not scene.options.shadows)
	assert(scene.sun.shadow_enabled != shadow_state)
	scene.set_option("shadows",not scene.options.shadows)
	var t = g.raid.elapsed
	await physics_frame
	assert(g.raid.elapsed == t)
	scene.profiles()
	scene.select(1)
	assert(scene.screen=="pause" and g.raid.visited[0] and g.raid.bag.U05>=2)
	scene.resume()
	scene.player.position = Vector3(0,1.1,22)
	for i in 90: await physics_frame
	scene.player.position.z = 16
	for i in 2: await physics_frame
	assert(g.raid.seconds == 0)
	scene.player.position.z = 22
	for i in 306: await physics_frame
	assert(scene.screen=="result" and g.data.report and g.data.stock.U04>=2 and g.data.stock.U05>=3)
	scene.quest()
	assert(g.data.cash==222000 and g.data.xp==1520)
	scene.quest()
	assert(g.data.cash==222000)
	var count=g.data.stock.U05
	assert(g.trade("U04",true,1))
	assert(not g.trade("W09",true,2))
	assert(g.data.cash==220000)
	scene.equip("U05",0)
	scene.begin()
	scene.player.look_at(scene.actors[0].position)
	scene.eye.look_at(scene.actors[0].global_position)
	preload("res://tests/sights.gd").run(scene)
	await physics_frame
	scene.fire()
	assert(g.raid.enemies[0].hp==43 and g.raid.shots==15)
	g.raid.hp=0
	g.raid.exit=0
	g.raid.seconds=5
	await physics_frame
	await physics_frame
	assert(g.data.losses==1 and g.data.stock.U05==count-1 and g.data.wins==1)
	assert(not g.finish(true))
	g.data.cash=0
	assert(g.start())
	assert(g.travel("FOR"))
	g.search(0)
	assert(g.travel("VIL"))
	assert(g.travel("FOR") and g.raid.visited[0])
	g.finish(false)
	g.data.cash = 0
	assert(g.start())
	assert(g.save())
	var last = g.data.revision
	var pending := FileAccess.open(g.path((last+1)%2)+".pending",FileAccess.WRITE)
	pending.store_string("unfinished next revision")
	pending.close()
	assert(g.load_slot(1) and g.data.revision==last)
	var f := FileAccess.open(g.path(last%2),FileAccess.WRITE)
	f.store_string("incomplete")
	f.close()
	assert(g.load_slot(1) and g.data.revision==last-1)
	assert(g.load_slot(2) and g.data.progress[1]==0)
	for zone in C.C.MAPS:
		g.data.map=zone
		scene.begin()
		for j in 3: await physics_frame
		assert(scene.loaded==zone and scene.boxes.size()==3)
		for j in 3:
			scene.player.position=g.point(j)+Vector3.UP*1.1
			await physics_frame
			await physics_frame
			if scene.near!=j: print(zone,j,scene.near,scene.player.position,scene.hit(scene.eye.global_position,g.point(j)+Vector3.UP*.65,scene.player))
			assert(scene.near==j)
		scene.finish(false)
	print("PASS: 10 scenes, 30 sites")
	catalog()
	print("PASS: village cycle")
	quit()

func catalog():
	var g=C.new()
	g.data.xp=800000
	g.data.cash=5000000
	for t in 8:
		g.data.trader=t
		for i in 20:
			assert(g.quest_action())
			assert(g.start())
			var q=g.mission
			for j in 3: g.search(j)
			if i%5==3: g.merge(g.data.stock,q[6])
			g.raid.exit=1
			g.raid.seconds=5
			assert(g.finish(true))
			assert(g.quest_action())
			assert(g.data.progress[t]==i+1)
		assert(not g.quest_action())
	for i in 16:
		for j in 3: assert(g.improve(i))
		assert(not g.improve(i))
	g.data.stock.clear()
	for i in 6:
		g.merge(g.data.stock,C.C.CRAFT[i][2])
		assert(g.craft(i))
	for w in range(1,10):
		var id="W%02d"%w
		g.add(g.data.stock,id)
		assert(g.equip(id))
		assert(g.weapon==w-1)
	print("PASS: 160 quests, 48 upgrades, 6 recipes, 9 weapons")


func drag(start_pos,end_pos,cancel):
	var finger=InputEventScreenTouch.new()
	finger.pressed=true
	finger.position=start_pos
	root.push_input(finger,true)
	await process_frame
	var motion=InputEventScreenDrag.new()
	motion.position=end_pos
	motion.relative=end_pos-start_pos
	root.push_input(motion,true)
	await process_frame
	finger.pressed=false
	finger.canceled=cancel
	finger.position=end_pos
	root.push_input(finger,true)
	await process_frame
