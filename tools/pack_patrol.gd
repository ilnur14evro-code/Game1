extends SceneTree

# Rebuild the runtime scene without an editor preview renderer.
func _initialize():
	var document=GLTFDocument.new()
	var state=GLTFState.new()
	var error=document.append_from_file("res://assets/.sources/patrol.glb",state)
	if error!=OK:
		quit(error)
		return
	var model=document.generate_scene(state)
	var scene=PackedScene.new()
	error=scene.pack(model)
	if error==OK:
		error=ResourceSaver.save(scene,"res://assets/patrol.scn",ResourceSaver.FLAG_COMPRESS)
	model.free()
	quit(error)
