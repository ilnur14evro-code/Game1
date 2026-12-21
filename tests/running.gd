extends RefCounted

static func touch(scene,down,index=7,canceled=false):
	var e=InputEventScreenTouch.new()
	e.index=index
	e.position=scene.center() if index==7 else scene.overlay.size*Vector2(.6,.5)
	e.pressed=down
	e.canceled=canceled
	scene._input(e)

static func drag(scene):
	var e=InputEventScreenDrag.new()
	e.index=7
	e.position=scene.center()-Vector2(0,160)*scene.stick_scale
	scene._input(e)

static func lock(scene):
	touch(scene,true)
	drag(scene)
	assert(scene.runner.armed)
	touch(scene,false)
	assert(scene.runner.locked and scene.left==-1 and scene.stick==Vector2.ZERO)

static func run(scene):
	scene.runner.threshold(scene,.75)
	scene.runner.toggle(scene,"run_lock")
	var cfg=ConfigFile.new()
	assert(cfg.load("user://controls.cfg")==OK and cfg.get_value("settings","run_lock"))
	assert(cfg.get_value("settings","run_threshold")==.75)
	scene.resume()
	assert(not scene.runner.automatic(scene.options,Vector2(0,-.74)))
	assert(scene.runner.automatic(scene.options,Vector2(0,-.75)))
	touch(scene,true)
	drag(scene)
	touch(scene,false,7,true)
	assert(not scene.runner.locked)
	touch(scene,true,8)
	lock(scene)
	assert(scene.right==8)
	touch(scene,false,8)
	assert(scene.runner.locked)
	var start=scene.player.position
	for i in 4: await scene.get_tree().physics_frame
	assert(start.distance_to(scene.player.position)>.1 and scene.pace>5)
	scene.command("crouch")
	assert(scene.crouch and not scene.runner.locked)
	scene.command("crouch")
	lock(scene)
	scene.command("run")
	assert(not scene.runner.locked and not scene.sprint)
	lock(scene)
	touch(scene,true)
	assert(not scene.runner.locked)
	touch(scene,false)
	lock(scene)
	scene._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert(scene.screen=="pause" and not scene.runner.locked)
	scene.options.run_lock=false
	scene.options.auto_run=false
	scene.options.run_threshold=.93
	scene.save_settings()
	scene.resume()
	print("PASS: run threshold, multitouch, lock, movement, cancel, stance and focus")
