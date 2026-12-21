extends Node3D

var lifetime := .55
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

func play(muzzle:Vector3,impact:Dictionary,is_actor:bool,detail:bool):
	flare=spark(muzzle,.095,Color(1,.75,.32,.94))
	light=OmniLight3D.new()
	add_child(light)
	light.global_position=muzzle
	light.light_color=Color("ffb762")
	light.light_energy=2.2
	light.omni_range=3.0
	if detail:
		var smoke=CPUParticles3D.new()
		smoke.amount=12
		smoke.lifetime=.44
		smoke.one_shot=true
		smoke.explosiveness=.84
		smoke.direction=Vector3.UP
		smoke.spread=75
		smoke.gravity=Vector3(.32,.44,0)
		smoke.initial_velocity_min=.2
		smoke.initial_velocity_max=.62
		smoke.scale_amount_min=.05
		smoke.scale_amount_max=.18
		smoke.color_ramp=Gradient.new()
		smoke.color_ramp.colors=PackedColorArray([Color(.78,.73,.68,.23),Color(.6,.58,.54,0)])
		smoke.mesh=smoke_quad()
		add_child(smoke)
		smoke.global_position=muzzle
		smoke.restart()
	if not impact.is_empty() and not is_actor:
		dust=spark(impact.position+impact.normal*.06,.135,Color(.64,.58,.49,.5))

func _process(dt:float):
	lifetime-=dt
	flare.visible=lifetime>.485
	light.visible=flare.visible
	if dust:
		dust.position.y+=dt*.32
		dust.scale+=Vector3.ONE*dt*.61
		dust.material_override.albedo_color.a=maxf(0,lifetime*.9)
	if lifetime<=0: queue_free()

static var cached_quad:QuadMesh

static func smoke_quad():
	if cached_quad: return cached_quad
	var puff=QuadMesh.new()
	var surface=StandardMaterial3D.new()
	surface.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	surface.billboard_keep_scale=true
	surface.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	surface.vertex_color_use_as_albedo=true
	surface.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var soft=GradientTexture2D.new()
	soft.fill=GradientTexture2D.FILL_RADIAL
	soft.fill_from=Vector2(.5,.5)
	soft.fill_to=Vector2(1,.5)
	soft.gradient=Gradient.new()
	soft.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	surface.albedo_texture=soft
	puff.material=surface
	cached_quad=puff
	return puff
