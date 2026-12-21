extends SceneTree
func _initialize():
	run.call_deferred()

func shot(label):
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/"+label+".png")

func run():
	if OS.get_environment("GAME1_TEST")!="isolated" or FileAccess.file_exists("user://game1-3-0.save") or FileAccess.file_exists("user://game1-3-1.save"):
		quit(2)
		return
	var gallery=load("res://AssetGallery.tscn").instantiate()
	root.add_child(gallery)
	var lod=0
	for model in gallery.art.cache.values():
		var found=false
		for part in model[0]:
			for surface in part[0].get("_surfaces"):
				if surface.has("lods") and surface.lods.size()>0: found=true
		if found: lod+=1
	print("ART models ",gallery.art.cache.size()," LOD ",lod)
	await shot("gallery109")
	gallery.get_node("Camera").position=Vector3(8,3,7)
	gallery.get_node("Camera").look_at(Vector3(6,0,2))
	await shot("detail109")
	gallery.free()
	var scene=load("res://main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.select(3)
	var seen={}
	for code in ["hall","VIL","FOR","QUA","PAS","SUB","EST","CTY","RAI","DAM","MIL"]:
		if code=="VIL":
			scene.home()
			scene.begin()
		elif code!="hall": scene.load_district(code)
		for node in scene.district.get_children():
			if node.has_meta("art_id"): seen[node.get_meta("art_id")]=true
		if code in ["hall","VIL"]: await shot(code+"109")
	print("ART runtime ",seen.size()," ",seen.keys())
	quit()
