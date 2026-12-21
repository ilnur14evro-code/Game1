extends Node3D
const Body=preload("res://assets/patrol.scn")
var animator:AnimationPlayer

func _ready():
	var body=Body.instantiate()
	add_child(body)
	body.scale=Vector3.ONE*1.31
	body.position.y=-1
	body.rotation.y=PI
	animator=body.find_child("AnimationPlayer",true,false)
	var clip=animator.get_animation_list()[0]
	animator.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
	animator.play(clip)
	animator.seek(.1,true)
	animator.speed_scale=0

func stride(speed):
	animator.speed_scale=speed*.62
