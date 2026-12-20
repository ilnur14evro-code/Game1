extends Node3D

var lifetime := .32
var light: OmniLight3D
var flare: MeshInstance3D
var dust: MeshInstance3D

func spark(pos:Vector3,size:float,tint:Color) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var shape := SphereMesh.new()
	shape.radial_segments=6
	shape.rings=3
	mesh.mesh=shape
	var material := StandardMaterial3D.new()
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color=tint
	mesh.material_override=material
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	mesh.global_position=pos
	mesh.scale=Vector3.ONE*size
	return mesh

func play(muzzle:Vector3,impact:Dictionary,is_actor:bool):
	flare=spark(muzzle,.095,Color(1,.75,.32,.94))
	light=OmniLight3D.new()
	add_child(light)
	light.global_position=muzzle
	light.light_color=Color("ffb762")
	light.light_energy=2.2
	light.omni_range=3.0
	if not impact.is_empty() and not is_actor:
		dust=spark(impact.position+impact.normal*.06,.135,Color(.64,.58,.49,.5))

func _process(dt:float):
	lifetime-=dt
	flare.visible=lifetime>.255
	light.visible=flare.visible
	if dust:
		dust.position.y+=dt*.32
		dust.scale+=Vector3.ONE*dt*.61
		dust.material_override.albedo_color.a=maxf(0,lifetime*1.6)
	if lifetime<=0: queue_free()
