extends RefCounted

const INDEX=preload("res://assets/models/index.gd")
var batches={}
var cache={}
var parent:Node3D

func _init(host:Node3D):
	parent=host

func prototype(id:String):
	if cache.has(id): return cache[id]
	var scene=load(INDEX.PATHS[id]).instantiate()
	var parts=[]
	var bounds:AABB
	for node in scene.find_children("*","MeshInstance3D",true,false):
		var transform=node.transform
		var ancestor=node.get_parent()
		while ancestor and ancestor!=scene:
			transform=ancestor.transform*transform
			ancestor=ancestor.get_parent()
		var box=transform*node.get_aabb()
		bounds=box if parts.is_empty() else bounds.merge(box)
		parts.append([node.mesh,transform])
		if id in INDEX.CLUMPS: break
	scene.free()
	assert(not parts.is_empty(),id)
	cache[id]=[parts,bounds]
	return cache[id]

func place(id:String,pos:Vector3,extent:Vector3,yaw:=0.0,limit:=65.0,collision:=false):
	var data=prototype(id)
	var bounds:AABB=data[1]
	var size=bounds.size.max(Vector3.ONE*.001)
	var scale=extent/size if extent.x>0 else Vector3.ONE*extent.y/size.y
	var basis=Basis(Vector3.UP,yaw)*Basis.from_scale(scale)
	var anchor=bounds.get_center()
	anchor.y=bounds.position.y
	var transform=Transform3D(basis,pos-basis*anchor)
	var key=[id,floori(pos.x/22),floori(pos.z/22),limit]
	if not batches.has(key): batches[key]=[]
	batches[key].append(transform)
	if collision: parent.collider(pos+Vector3.UP*extent.y*.5,extent)

func flush():
	for key in batches:
		var transforms=batches[key]
		for part in cache[key[0]][0]:
			var mm=MultiMesh.new()
			mm.transform_format=MultiMesh.TRANSFORM_3D
			mm.mesh=part[0]
			mm.instance_count=transforms.size()
			for i in transforms.size(): mm.set_instance_transform(i,transforms[i]*part[1])
			var node=MultiMeshInstance3D.new()
			node.name=key[0]
			node.set_meta("art_id",key[0])
			node.multimesh=mm
			node.visibility_range_end=key[3]
			if key[3]<40: node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(node)
	batches.clear()
