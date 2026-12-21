extends SceneTree
var scene
func _initialize():
	run.call_deferred()

func snap(id):
	for i in 2: await process_frame
	await RenderingServer.frame_post_draw
	var image = root.get_texture().get_image()
	assert(image.save_png(OS.get_environment("FRAMES")+"/"+id+".png")==OK)

func run():
	if OS.get_environment("GAME1_TEST")!="isolated": quit(1);return
	scene=load("res://main.tscn").instantiate()
	root.add_child(scene)
	await create_timer(.24).timeout
	await snap("profiles")
	scene.select(3)
	await snap("spawn")
	scene.home()
	await snap("home")
	scene.settings()
	await snap("settings")
	scene.runner.threshold(scene,.75)
	scene.runner.toggle(scene,"run_lock")
	await snap("running")
	scene.store()
	await snap("store")
	var board=scene.column.get_child(2).get_child(1).get_child(0)
	board.select("W01")
	board.split_button.pressed.emit()
	await snap("split")
	scene.kit()
	await snap("kit")
	scene.market()
	await snap("market")
	scene.contact(1,false)
	await snap("job")
	scene.hall()
	await snap("hall")
	scene.home()
	scene.begin()
	await snap("village")
	scene.stick=Vector2(.6,-.65)
	scene.pads.queue_redraw()
	await snap("controls")
	scene.reset_input()
	preload("res://tests/running.gd").lock(scene)
	await snap("locked")
	scene.reset_input()
	scene.pause_game()
	scene.edit_layout()
	await snap("editor")
	scene.adjust_touch(.2)
	scene.options.layout.fire=scene.overlay.location("reload")/scene.overlay.size
	scene.update_selection()
	await snap("intersections")
	scene.editor_bar.reset_one()
	scene.editor_bar.flip()
	scene.editor_bar.copy_mode()
	scene.editor_bar.choose(4)
	await snap("copy")
	scene.editor_bar.choose(4)
	await snap("profile")
	scene.end_layout(false)
	scene.player.position=Vector3(-8.1,1.04,.45)
	scene.player.rotation.y=.38
	await snap("clinic")
	scene.search()
	scene.game.add(scene.game.raid.bag,"U05",2)
	scene.game.add(scene.game.raid.bag,"D01")
	scene.inventory()
	await snap("bag")
	scene.transfer("U04",true,0)
	await snap("protected")
	scene.inventory(1)
	var pack=scene.column.get_child(3).get_child(0)
	pack.bag.select("U05")
	pack.quantity.more.pressed.emit()
	await snap("quantity")
	pack.transfer_button.pressed.emit()
	await snap("med")
	scene.transfer("D01",true,2)
	await snap("papers")
	scene.resume()
	scene.player.position=Vector3(-5.1,1.04,2.4)
	scene.player.rotation.y=PI/2
	scene.eye.rotation.x=0
	for i in 12: await physics_frame
	scene.fire()
	await snap("cover")
	scene.player.position.x=-3.0
	for i in 16: await physics_frame
	scene.fire()
	for i in 4: await physics_frame
	await snap("impact")
	for i in 25: await physics_frame
	await snap("mark")
	scene.player.position=Vector3(0,1.04,9)
	scene.player.rotation.y=0
	scene.actors[0].position=Vector3(0,1.05,6.6)
	scene.actors[0].rotation.y=PI
	scene.game.raid.enemies[0].target=scene.player.position
	scene.game.raid.enemies[0].memory=4
	scene.eye.rotation.x=-.22
	await snap("patrol")
	scene.actors[0].position.z=4
	for i in 13: await physics_frame
	await snap("walk")
	scene.command("aim")
	for i in 18: await physics_frame
	await snap("aim")
	scene.command("aim")
	for i in 16: await physics_frame
	scene.command("fire")
	await snap("shot")
	scene.game.data.worn.W="W07"
	scene.aiming=false
	scene.build_weapon()
	await snap("equipment")
	scene.command("aim")
	for i in 7: await physics_frame
	await snap("raising")
	for i in 12: await physics_frame
	await snap("optic")
	scene.finish(false)
	await snap("result")
	scene.home()
	scene.game.data.map="FOR"
	scene.begin()
	await snap("forest")
	quit()
