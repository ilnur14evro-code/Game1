extends SceneTree
const C = preload("res://campaign.gd")
func _initialize():
	run.call_deferred()

func run():
	# Never run against user profiles.
	if OS.get_environment("GAME1_TEST") != "isolated" or FileAccess.file_exists("user://game1-1-1.save") or FileAccess.file_exists("user://game1-1-0.save"):
		quit(2)
		return
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	assert(scene.screen == "profiles")
	scene.select(1)
	scene.doctor()
	scene.quest()
	scene.pack_gel()
	scene.begin()
	for i in 40: await physics_frame
	var g = scene.game
	print("HUD ",scene.pause_button.get_global_rect(),scene.cross.get_global_rect(),scene.edit.get_global_rect(),scene.action.get_global_rect())
	assert(scene.cross.get_global_rect().has_point(scene.get_viewport().get_visible_rect().size*0.5))
	assert(scene.pause_button.position.x > 1000)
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
	scene.player.position = Vector3(-3,1.1,1)
	await physics_frame
	await physics_frame
	scene.search()
	assert(g.raid.bag == [1,2,0,0])
	scene.pause_game()
	var shadow_state = scene.sun.shadow_enabled
	scene.toggle_shadows()
	assert(scene.sun.shadow_enabled != shadow_state)
	scene.toggle_shadows()
	var t = g.raid.elapsed
	await physics_frame
	assert(g.raid.elapsed == t)
	scene.profiles()
	scene.select(1)
	assert(scene.screen=="pause" and g.raid.taken[0] and g.raid.bag[1]==2)
	scene.resume()
	scene.player.position = Vector3(0,1.1,22)
	for i in 90: await physics_frame
	scene.player.position.z = 16
	for i in 2: await physics_frame
	assert(g.raid.seconds == 0)
	scene.player.position.z = 22
	for i in 306: await physics_frame
	assert(scene.screen=="home" and g.data.report and g.data.stock==[2,3,0,0])
	scene.quest()
	assert(g.data.cash==222000 and g.data.xp==900)
	scene.quest()
	assert(g.data.cash==222000)
	scene.trade(1,true)
	scene.trade(2,false)
	assert(g.data.stock[1]==4 and g.data.cash==218000)
	scene.pack_gel()
	scene.begin()
	scene.player.look_at(scene.actors[0].position)
	scene.eye.look_at(scene.actors[0].global_position)
	await physics_frame
	scene.fire()
	assert(g.raid.enemies[0].hp==30)
	g.raid.hp=0
	g.raid.exit=0
	g.raid.seconds=5
	await physics_frame
	await physics_frame
	assert(g.data.losses==1 and g.data.stock[1]==3 and g.data.wins==1)
	assert(not g.finish(true))
	for q in range(1,5):
		if not g.data.accepted: g.quest_action()
		if q!=3:
			g.start()
			for i in 3: g.search(i)
			g.raid.exit=1
			g.raid.seconds=5
			g.finish(true)
		g.quest_action()
		assert(g.data.quest == q+1)
	assert(g.data.xp==8000)
	g.data.cash = 0
	assert(g.start())
	assert(g.save())
	var last = g.data.revision
	var f := FileAccess.open(g.path(last%2),FileAccess.WRITE)
	f.store_string("incomplete")
	f.close()
	assert(g.load_slot(1) and g.data.revision==last-1)
	assert(g.load_slot(2) and g.data.quest==0)
	print("PASS: village cycle")
	quit()
