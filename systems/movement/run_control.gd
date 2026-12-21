extends RefCounted

var locked := false
var armed := false

func cancel():
	locked = false
	armed = false

func automatic(options, stick:Vector2) -> bool:
	return options.auto_run and -stick.y >= options.run_threshold

func touch(scene, event):
	if scene.editing or scene.screen!="raid": return
	if event is InputEventScreenTouch:
		if event.pressed and event.index==scene.left:
			cancel()
		elif not event.pressed and event.index==scene.left:
			locked = armed and not event.canceled
			armed = false
	elif event is InputEventScreenDrag and event.index==scene.left:
		var delta:Vector2 = (event.position-scene.center())/scene.stick_scale
		var distance = minf(145,scene.center().y/scene.stick_scale*.85)
		armed = scene.options.run_lock and -delta.y>=distance and absf(delta.x)<-delta.y*.42
	if scene.crouch or scene.aiming or scene.fatigue_stop: cancel()

func settings(scene):
	scene.page("running","Бег   /   Джойстик")
	var options=scene.options
	scene.column.add_child(scene.button("Автобег   ·   "+("Вкл" if options.auto_run else "Выкл"),toggle.bind(scene,"auto_run"),options.auto_run))
	scene.line("Порог по ходу джойстика вперёд",20)
	var row=scene.row()
	for percent in [55,65,75,85,93,100]:
		var value=percent*.01
		row.add_child(scene.button("%d %%"%percent,threshold.bind(scene,value),is_equal_approx(options.run_threshold,value)))
	scene.column.add_child(scene.button("Фиксация бега   ·   "+("Вкл" if options.run_lock else "Выкл"),toggle.bind(scene,"run_lock"),options.run_lock))
	scene.line("Потяните джойстик вверх за край круга и отпустите при надписи «Отпустить».",19)
	scene.line("Для остановки коснитесь джойстика или нажмите кнопку бега.",19)
	scene.column.add_child(scene.button("К настройкам",scene.settings))

func toggle(scene,key):
	scene.options[key]=not scene.options[key]
	scene.save_settings()
	settings(scene)

func threshold(scene,value):
	scene.options.run_threshold=value
	scene.options.auto_run=true
	scene.save_settings()
	settings(scene)
