extends RefCounted

static func run(scene):
	var worn=scene.game.data.worn
	var original=[worn.W,worn.O]
	var viewport=SubViewport.new()
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	scene.add_child(viewport)
	var camera=Camera3D.new()
	viewport.add_child(camera)
	var view=scene.weapon_view
	for index in 9:
		for attachment in ["","O01"]:
			worn.W="W%02d"%(index+1)
			worn.O=attachment
			scene.build_weapon()
			scene.aiming=true
			var gun=scene.gun
			var optical=index>=6 or attachment!=""
			assert(gun.has_node("LensDot")==optical)
			for fps in [30,60,120]:
				var last=scene.eye.fov
				for frame in range(fps/3):
					view.update(scene,1.0/fps,0,0)
					assert(scene.eye.fov<=last and scene.eye.fov>=34)
					last=scene.eye.fov
				assert(view.progress==1 and scene.eye.fov==(34 if optical else 47))
				var sight=gun.get_node("LensDot").position if optical else Vector3(0,.0865,-.79)
				var point=gun.to_global(sight)
				assert((point-scene.eye.global_position).normalized().distance_to(view.direction(scene.eye))<.0001)
				camera.global_transform=scene.eye.global_transform
				camera.fov=scene.eye.fov
				for size in [Vector2i(1280,720),Vector2i(2400,1080),Vector2i(1440,1080)]:
					viewport.size=size
					assert(camera.unproject_position(point).distance_to(Vector2(size)*.5)<.1)
					assert(view.direction(camera).distance_to(-camera.global_basis.z)<.0001)
				scene.aiming=false
				for frame in range(fps/3): view.update(scene,1.0/fps,0,0)
				assert(scene.eye.fov==75 and view.progress==0 and scene.look_scale==1)
				scene.aiming=true
	viewport.queue_free()
	scene.aiming=false
	worn.W=original[0]
	worn.O=original[1]
	scene.build_weapon()
	print("PASS: sights, 9 weapons, 2 attachment states, 3 aspect ratios, 3 time steps")
