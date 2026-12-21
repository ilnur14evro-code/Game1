extends RefCounted

static func switch(scene,copy=false):
	var config=scene.options
	var current=config.profile
	config.profiles[current]={
		"layout":config.layout.duplicate(),
		"sizes":config.sizes.duplicate(),
		"opacity":config.opacity.duplicate(),
		"anchor":scene.anchor
	}
	config.profile=2+(current-1)%3
	if copy:
		config.profiles[config.profile]=config.profiles[current].duplicate(true)
	var saved=config.profiles.get(config.profile,{})
	config.layout=saved.get("layout",preset(config.profile)).duplicate()
	config.sizes=saved.get("sizes",{}).duplicate()
	config.opacity=saved.get("opacity",{}).duplicate()
	scene.anchor=saved.get("anchor",Vector2(.135,.76))
	scene.apply_settings()
	scene.update_selection()

static func preset(count):
	var positions={}
	if count>=3: positions.secondary=Vector2(.25,.105)
	if count==4: positions.aim=Vector2(.85,.105)
	return positions

static func conflicts(scene):
	var hud=scene.overlay
	var used=[Vector3(scene.center().x,scene.center().y,scene.stick_scale*91)]
	for key in hud.defaults:
		var pos=hud.location(key)
		var radius=maxf(32,hud.radius(key)+4)
		for other in used:
			if pos.distance_to(Vector2(other.x,other.y))<radius+other.z:
				return true
		used.append(Vector3(pos.x,pos.y,radius))
	return false
