extends RefCounted

const Equipment=preload("res://equipment.gd")
const HIP=Vector3(.195,-.315,-.195)
var progress:=0.0
var optical:=false
var sight:=Vector3.ZERO
var muzzle:=Vector3.ZERO

func configure(scene):
	var index:int=scene.game.weapon
	optical=Equipment.has_optic(index,scene.game.data.worn.O!="")
	sight=Equipment.DOT if optical else Equipment.POST
	muzzle=Equipment.muzzle(index)
	progress=0.0
	scene.eye.fov=scene.options.fov
	scene.look_scale=1.0
	scene.gun.position=HIP
	scene.gun.rotation=Vector3(0,.155,0)
	scene.gun.scale.z=[1.0,.77,1.14][index/3]

func update(scene,dt:float,phase:float,recoil:float):
	var raid=scene.game.raid
	var raised:bool=scene.aiming and raid.reload<=0 and scene.cover.amount<.08
	var duration:=.24 if optical else .19
	progress=move_toward(progress,1.0 if raised else 0.0,dt/duration)
	var weight:=smoothstep(0.0,1.0,progress)
	scene.eye.fov=lerpf(scene.options.fov,34 if optical else 47,weight)
	scene.look_scale=lerpf(1,scene.options.aim_sensitivity,weight)
	var sway:float=sin(raid.elapsed*10)*minf(scene.player.velocity.length(),5)*.0015*scene.options.sway
	var gun:Node3D=scene.gun
	var hip:=HIP+Vector3.UP*sway
	gun.rotation=Vector3(recoil*.39-phase*.32,.155*(1-weight),-.48*phase)
	# Pivot recoil about the sight. Camera kick already changes the shot direction.
	var pivot:=gun.basis*sight
	var aligned:=Vector3(0,0,-.18+sight.z*gun.scale.z)-pivot
	gun.position=hip.lerp(aligned,weight)
	var lower:float=scene.cover.amount
	if lower>0:
		gun.position=gun.position.lerp(Vector3(.26,-.175,.04),lower)
		gun.rotation.x-=.24*lower
		gun.rotation.y+=1.46*lower
		gun.rotation.z-=.32*lower

static func direction(camera:Camera3D) -> Vector3:
	return camera.project_ray_normal(camera.get_viewport().get_visible_rect().size*.5)
