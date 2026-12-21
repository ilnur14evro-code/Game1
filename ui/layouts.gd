extends RefCounted

static func switch(scene,index,copy=false):
	var config=scene.options
	var current=config.profile
	config.profiles[current]={
		"layout":config.layout.duplicate(),
		"sizes":config.sizes.duplicate(),
		"opacity":config.opacity.duplicate(),
		"touch":config.touch.duplicate(),
		"secondary":config.secondary,
		"anchor":scene.anchor
	}
	config.profile=index
	if copy:
		config.profiles[config.profile]=config.profiles[current].duplicate(true)
	var saved=config.profiles.get(config.profile,{})
	config.layout=saved.get("layout",preset(config.profile)).duplicate()
	config.sizes=saved.get("sizes",{}).duplicate()
	config.opacity=saved.get("opacity",{}).duplicate()
	config.touch=saved.get("touch",{}).duplicate()
	config.secondary=saved.get("secondary",true)
	scene.anchor=saved.get("anchor",Vector2(.135,.76))
	scene.apply_settings()
	scene.update_selection()

static func reset_element(scene,key):
	var config=scene.options
	var defaults=preset(config.profile)
	for group in [config.sizes,config.opacity,config.touch,config.layout]:
		group.erase(key)
	if defaults.has(key): config.layout[key]=defaults[key]
	if key=="stick": scene.anchor=Vector2(.135,.76)
	if key=="secondary": config.secondary=true

static func preset(count):
	var positions={}
	if count>=3: positions.secondary=Vector2(.24,.105)
	if count==4: positions.aim=Vector2(.86,.105)
	return positions

static func conflicts(scene) -> Dictionary:
	var hud=scene.overlay
	var collisions={}
	var used={"stick":[scene.center(),scene.stick_radius()]}
	for key in hud.defaults:
		if not hud.enabled(key): continue
		var pos=hud.location(key)
		var radius=hud.touch_radius(key)
		for other in used:
			if pos.distance_to(used[other][0])<radius+used[other][1]:
				collisions[key]=other
				collisions[other]=key
		used[key]=[pos,radius]
	return collisions
