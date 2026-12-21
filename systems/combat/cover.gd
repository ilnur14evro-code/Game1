extends RefCounted

var amount:=0.0
var length_m:=1.0
var query:=PhysicsRayQueryParameters3D.new()

func configure(scene):
	amount=0.0
	length_m=.195-scene.weapon_view.muzzle.z*scene.gun.scale.z
	query.exclude=[scene.player.get_rid()]
	query.collision_mask=1
	query.hit_from_inside=true

func cast(scene,a:Vector3,b:Vector3) -> Dictionary:
	query.from=a
	query.to=b
	return scene.get_world_3d().direct_space_state.intersect_ray(query)

# Probe the intended pose, independent of how far the weapon is already withdrawn.
func update(scene,dt:float):
	var eye:Camera3D=scene.eye
	var origin:=eye.global_position
	var forward:=-eye.global_basis.z
	var height:float=scene.weapon_view.sight.y if scene.aiming else .315
	var offset:=eye.global_basis*Vector3(0 if scene.aiming else .13,-height,0)
	var distance:=length_m+.32
	for start in [origin,origin+offset]:
		var obstacle=cast(scene,start,start+forward*distance)
		if not obstacle.is_empty() and not obstacle.collider.has_meta("index"):
			distance=minf(distance,start.distance_to(obstacle.position))
	var target:=1.0-smoothstep(.35,length_m+.32,distance)
	amount=move_toward(amount,target,dt*(12 if target>amount else 5))

func obstructed(scene) -> bool:
	if amount>.16: return true
	var muzzle:Vector3=scene.gun.to_global(scene.weapon_view.muzzle)
	var breech:Vector3=scene.gun.to_global(Vector3(0,0,-.14))
	for start in [scene.eye.global_position,breech]:
		var result=cast(scene,start,muzzle)
		if not result.is_empty() and not result.collider.has_meta("index"): return true
	return false

# The camera selects the intended point. A nearer object on the muzzle path wins.
func trace(scene,muzzle:Vector3,reach:float) -> Dictionary:
	var origin:Vector3=scene.eye.global_position
	var axis:Vector3=scene.weapon_view.direction(scene.eye)
	var end:=origin+axis*reach
	var target=cast(scene,origin,end)
	if not target.is_empty():
		end=target.position
		if (end-muzzle).dot(axis)<=0: return target
	var before=cast(scene,muzzle,end)
	if not before.is_empty(): return before
	return target
