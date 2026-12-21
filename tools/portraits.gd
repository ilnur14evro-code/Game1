extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	root.transparent_bg=true
	var camera=Camera3D.new()
	root.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect=Camera3D.KEEP_WIDTH
	camera.size=1.38
	camera.position=Vector3(2,.58,-.47)
	camera.look_at(Vector3(0,0,-.47))
	var light=DirectionalLight3D.new()
	root.add_child(light)
	light.rotation_degrees=Vector3(-40,70,0)
	light.light_energy=2.6
	for i in 9:
		var model=Node3D.new()
		root.add_child(model)
		preload("res://equipment.gd").new(model).rifle(i,false,true)
		model.scale.z=[1,.77,1.14][i/3]
		await RenderingServer.frame_post_draw
		var image=root.get_texture().get_image()
		image.resize(384,192,Image.INTERPOLATE_LANCZOS)
		image.save_png("res://assets/previews/W%02d.png"%(i+1))
		root.remove_child(model)
		model.queue_free()
	quit()
