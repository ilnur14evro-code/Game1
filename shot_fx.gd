extends Node3D

const SOUNDS={
	"boards":preload("res://assets/audio/impact_boards.wav"),
	"glass":preload("res://assets/audio/impact_glass.wav"),
	"zinc":preload("res://assets/audio/impact_zinc.wav"),
	"soil":preload("res://assets/audio/impact_soil.wav"),
	"stone":preload("res://assets/audio/impact_stone.wav")
}
var sounds:Array[AudioStreamPlayer3D]=[]
const SLOTS=5
const MARKS=16
const COLORS={"brick":"c37c55","boards":"c7935d","glass":"b0d7dc","zinc":"ffc358","soil":"94785d","plaster":"d0c3ad"}
var smoke:Array[CPUParticles3D]=[]
var debris:Array[CPUParticles3D]=[]
var marks:Array[MeshInstance3D]=[]
var light:=OmniLight3D.new()
var flare:=MeshInstance3D.new()
var tick:=0
var cursor:=0
var remaining:=0.0

func _ready():
	add_child(light)
	light.light_color=Color("ffb762")
	light.light_energy=2.2
	light.omni_range=3.0
	light.hide()
	add_child(flare)
	flare.mesh=smoke_quad().duplicate()
	flare.mesh.material=smoke_quad().material.duplicate()
	flare.mesh.material.albedo_color=Color("ffbe51")
	flare.scale=Vector3.ONE*.2
	flare.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flare.hide()
	var stamp=QuadMesh.new()
	stamp.size=Vector2(.095,.095)
	var ink=StandardMaterial3D.new()
	ink.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.albedo_texture=smoke_quad().material.albedo_texture
	ink.albedo_color=Color("1a1410")
	ink.roughness=1
	stamp.material=ink
	for i in MARKS:
		var mark=MeshInstance3D.new()
		mark.mesh=stamp
		mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mark.visibility_range_end=22
		mark.hide()
		add_child(mark)
		marks.append(mark)
	for i in SLOTS:
		var player=AudioStreamPlayer3D.new()
		player.max_distance=50
		player.unit_size=4
		add_child(player)
		sounds.append(player)
		smoke.append(burst(true))
		debris.append(burst(false))
	set_process(false)

func burst(vapor:bool) -> CPUParticles3D:
	var p=CPUParticles3D.new()
	p.emitting=false
	p.amount=12 if vapor else 18
	p.lifetime=.44 if vapor else .36
	p.one_shot=true
	p.explosiveness=.95
	p.direction=Vector3.UP
	p.spread=75 if vapor else 62
	p.gravity=Vector3(.32,.44,0) if vapor else Vector3.DOWN*4
	p.initial_velocity_min=.2 if vapor else .6
	p.initial_velocity_max=.62 if vapor else 2.4
	p.scale_amount_min=.05 if vapor else .018
	p.scale_amount_max=.18 if vapor else .095
	p.color_ramp=Gradient.new()
	p.color_ramp.colors=PackedColorArray([Color(1,1,1,.28 if vapor else 1),Color(1,1,1,0)])
	p.mesh=smoke_quad()
	p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p

func play(muzzle:Vector3,impact:Dictionary,detail:bool,volume:float):
	var i=tick%SLOTS
	tick+=1
	remaining=.065
	set_process(true)
	flare.global_position=muzzle
	flare.show()
	light.global_position=muzzle
	light.visible=detail
	if detail:
		smoke[i].global_position=muzzle
		smoke[i].restart()
	if impact.is_empty() or impact.collider.has_meta("index"): return
	var n:Vector3=impact.normal
	if n.is_zero_approx(): return
	var pos:Vector3=impact.position
	var skin=impact.collider.get_meta("skin","plain")
	if volume>0:
		var player=sounds[i]
		player.stream=SOUNDS.get(skin,SOUNDS.stone)
		player.global_position=pos
		player.volume_db=linear_to_db(volume*.72)
		player.pitch_scale=1.0+.025*(i-2)
		player.play()
	if detail:
		var p=debris[i]
		p.global_position=pos+n*.025
		p.direction=n
		p.color=Color(COLORS.get(skin,"bcaf98"))
		p.scale_amount_max=.038 if skin in ["zinc","glass"] else .13
		p.restart()
	var mark=marks[cursor]
	cursor=(cursor+1)%MARKS
	mark.global_position=pos+n*.004
	mark.global_basis=Basis.looking_at(-n,Vector3.RIGHT if absf(n.y)>.95 else Vector3.UP)
	mark.show()

func _process(dt:float):
	remaining-=dt
	if remaining<=0:
		flare.hide()
		light.hide()
		set_process(false)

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
