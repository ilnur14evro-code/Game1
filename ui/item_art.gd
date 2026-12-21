extends RefCounted

static func texture(id):
	if id.begins_with("W"): return load("res://assets/previews/"+id+".png")
	return load("res://assets/icons/"+id+".svg")

static func show_in(parent,id):
	var icon=TextureRect.new()
	icon.texture=texture(id)
	icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size=Vector2(92 if id.begins_with("W") else 48,48)
	parent.add_child(icon)
