extends Node3D
func _ready():
	var names=["electrical_cabinet","ventilation_grille","workshop_shelf","cable_tray","pipe_elbow","steel_locker"]
	for i in names.size():
		var model=load("res://assets/models/industrial/"+names[i]+".glb").instantiate()
		add_child(model)
		model.position=Vector3((i%3)*2.5,0,(i/3)*3)
