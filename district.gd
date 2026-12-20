extends Node3D

func collider(pos:Vector3,size:Vector3):
	var body := StaticBody3D.new()
	add_child(body)
	body.position=pos
	var shape := CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=size
	body.add_child(shape)

func glass(pos:Vector3):
	var pane := MeshInstance3D.new()
	pane.mesh=BoxMesh.new()
	pane.mesh.size=Vector3(1.8,1.2,.025)
	var mat:=StandardMaterial3D.new()
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color=Color(.43,.64,.72,.28)
	mat.roughness=.18
	pane.material_override=mat
	pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pane)
	pane.position=pos
	collider(pos,pane.mesh.size)
