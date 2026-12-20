extends MultiMeshInstance3D

func build(caches:Array):
	var box:=BoxMesh.new()
	box.size=Vector3.ONE
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.albedo_texture=load("res://art/boards.png")
	box.material=mat
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	multimesh=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.use_colors=true
	multimesh.mesh=box
	multimesh.instance_count=caches.size()*4
	for i in caches.size():
		var entry=caches[i]
		var dim=Vector3(.67,.47,.48) if entry.kind else Vector3(.37,.23,.33)
		var rot=Basis(Vector3.UP,sin(i*24.0)*.62)
		var center=entry.pos+Vector3.UP*(dim.y*.5+.042)
		var base=Transform3D(rot,center)
		var color=["b9ad84","92643b","546359","53606a","704630","4c5953"][entry.kind]
		put(i*4,base,dim,color)
		put(i*4+1,base.translated_local(Vector3.UP*dim.y*.51),dim*Vector3(1.04,.1,1.04),"ad9561")
		for j in 2:
			put(i*4+2+j,base.translated_local(Vector3.RIGHT*(j-.5)*dim.x*.65),dim*Vector3(.08,1.15,1.05),"433932")
		if entry.taken: hide_cache(i)

func put(i:int,base:Transform3D,dim:Vector3,color:String):
	multimesh.set_instance_transform(i,base.scaled_local(dim))
	multimesh.set_instance_color(i,Color(color))

func hide_cache(i:int):
	for j in 4: multimesh.set_instance_transform(i*4+j,Transform3D.IDENTITY.scaled(Vector3.ZERO))
