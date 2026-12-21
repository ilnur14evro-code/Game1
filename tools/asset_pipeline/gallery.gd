extends Node3D
const Library=preload("res://art_library.gd")
var art=Library.new(self)

func _ready():
	var i=0
	for id in Library.INDEX.PATHS:
		var bounds=art.prototype(id)[1]
		var height=1.6*bounds.size.y/bounds.size[bounds.size.max_axis_index()]
		art.place(id,Vector3(i%11*2.35,0,floori(i/11.)*2.35),Vector3.UP*height,.35,90)
		i+=1
	art.flush()
	var floor_mesh=MeshInstance3D.new()
	floor_mesh.mesh=PlaneMesh.new()
	floor_mesh.mesh.size=Vector2(29,26)
	floor_mesh.position=Vector3(11.75,-.01,10.6)
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color("858783")
	floor_mesh.material_override=mat
	add_child(floor_mesh)
	var camera=$Camera
	camera.position=Vector3(14,24,32)
	camera.look_at(Vector3(11.75,0,10.6))
	camera.fov=49
