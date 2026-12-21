extends RefCounted

static func run(scene):
	var tree=scene.get_tree()
	var old=scene.player.transform
	var pitch=scene.eye.rotation.x
	scene.player.position=Vector3(-5.1,1.04,2.4)
	scene.player.rotation.y=PI/2
	scene.eye.rotation.x=0
	var r=scene.game.raid
	var count=r.shots
	var fx=scene.district.effects
	for i in 12: await tree.physics_frame
	assert(scene.cover.amount>.35 and scene.gun.rotation.y>.7)
	assert(scene.gun.to_global(scene.weapon_view.muzzle).x> -5.85)
	scene.fire()
	assert(r.shots==count and fx.tick==0)
	scene.player.position.x=-3.0
	for i in 16: await tree.physics_frame
	assert(scene.cover.amount==0 and not scene.cover.obstructed(scene))
	var origin=scene.eye.global_position
	var muzzle=scene.gun.to_global(scene.weapon_view.muzzle)
	var wall=scene.cover.trace(scene,muzzle,15)
	assert(wall.collider.get_meta("skin")=="plaster")
	# Place a thin sill below the camera ray, between the muzzle and facade.
	scene.district.collider(Vector3(-4.65,origin.y-.42,2.4),Vector3(.08,.58,1),"boards")
	var sill=scene.district.get_child(-1)
	await tree.physics_frame
	assert(scene.cover.cast(scene,origin,origin+Vector3.LEFT*5).collider==wall.collider)
	var impact=scene.cover.trace(scene,muzzle,15)
	assert(impact.collider==sill)
	var children=fx.get_child_count()
	for i in 21: fx.play(muzzle,impact,false,0.0)
	assert(fx.get_child_count()==children and fx.cursor==5 and not fx.light.visible)
	assert(fx.marks[4].global_position.distance_to(impact.position)<.01)
	assert(fx.sounds[0].stream==null)
	fx.play(muzzle,impact,true,.5)
	assert(fx.sounds[1].stream==fx.SOUNDS.boards and fx.light.visible)
	assert(fx.sounds[1].global_position.is_equal_approx(impact.position))
	sill.queue_free()
	scene.player.transform=old
	scene.eye.rotation.x=pitch
	scene.timer=0
	print("PASS: blocked shot, clearance recovery, sill occlusion and bounded effects")
