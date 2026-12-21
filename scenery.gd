extends RefCounted

# Batch opaque pieces by material and street section. UVs follow local face axes in metres.
var chunks := {}
var materials := {}
var shapes := {}
var rng := RandomNumberGenerator.new()
var world: Node3D
var section := 0
var art

func _init(parent:Node3D):
	world = parent
	art=preload("res://art_library.gd").new(parent)
	rng.seed = 1817
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE
	shapes.box = cube.get_mesh_arrays()
	var ball := SphereMesh.new()
	ball.radial_segments = 8
	ball.rings = 4
	shapes.ball = ball.get_mesh_arrays()
	for key in ["cone","pole"]:
		var cylinder := CylinderMesh.new()
		cylinder.radial_segments = 8
		cylinder.height = 1
		cylinder.top_radius = 0 if key=="cone" else 0.5
		shapes[key] = cylinder.get_mesh_arrays()

func material(key:String):
	if not materials.has(key):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.93
		if key=="plain": m.cull_mode=BaseMaterial3D.CULL_DISABLED
		if key != "plain":
			var surfaces={"brick":"brick_4","boards":"brown_planks_03","plaster":"damaged_plaster","zinc":"box_profile_metal_sheet"}
			if surfaces.has(key):
				var source=load("res://assets/materials/"+surfaces[key]+".tres")
				m.albedo_texture=source.albedo_texture
				m.normal_enabled=true
				m.normal_texture=source.normal_texture
				m.normal_scale=.48
			else: m.albedo_texture = load("res://art/"+key+".png")
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		materials[key] = m
	return materials[key]

func piece(pos:Vector3,size:Vector3,color:String,skin:="plain",angles:=Vector3.ZERO,kind:="box"):
	var key := skin+str(section)
	if not chunks.has(key):
		var builder := SurfaceTool.new()
		builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		builder.set_material(material(skin))
		chunks[key] = builder
	var st:SurfaceTool = chunks[key]
	var a:Array = shapes[kind]
	var rot := Basis.from_euler(angles)
	var tint := Color(color)
	var tile := 2.4
	if skin=="soil": tile = 7
	if skin=="road": tile = 7
	var vertices:PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var ids:PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for j in ids:
		var v := vertices[j]*size
		var n := normals[j]
		if skin!="plain":
			var uv := Vector2(v.x,-v.y)
			if absf(n.x)>0.5: uv.x = v.z
			if absf(n.y)>0.5: uv.y = v.z
			if skin=="zinc" and absf(n.y)>.5: uv = Vector2(v.z,-v.x)
			st.set_uv(uv/tile)
		st.set_color(tint)
		st.set_normal(rot*n)
		st.add_vertex(rot*v+pos)

func flush():
	art.flush()
	for key in chunks:
		var node := MeshInstance3D.new()
		if key in ["plain10","plain11","plain12"]:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.mesh = chunks[key].commit()
		world.add_child(node)
	chunks.clear()

func solid(p:Vector3,s:Vector3,c:String,skin:="plain"):
	piece(p,s,c,skin)
	world.collider(p,s,skin)

func beam(a:Vector3,b:Vector3,width:float,color:String):
	var d := b-a
	var rotation := Quaternion(Vector3.UP,d.normalized()).get_euler()
	piece((a+b)*0.5,Vector3(width,d.length(),width),color,"plain",rotation)

func house(side:int,i:int):
	var p := Vector3(side*9,0,i*16)
	var clinic := i==0 and side==-1
	var index := posmod(i+side,4)
	var paint:String = ["c3b39c","a7b3a5","c6aa80","9caeb3"][index]
	var wall := "boards" if index%2 else "plaster"
	if clinic:
		paint = "e8e4d7"
		wall = "plaster"
	var roof:String = ["697577","864f42","566269","606960"][index]
	var frame := "ede2c9" if not clinic else "508280"
	var street := p-Vector3(side*3,0,0)
	solid(p+Vector3(side*3,1.5,0),Vector3(.3,3,8),paint,wall)
	for s in [-1,1]:
		var w := p+Vector3(0,0,s*4)
		for k in [-1,1]:
			solid(w+Vector3(k*2,1.5,0),Vector3(2,3,.3),paint,wall)
			piece(w+Vector3(k*.95,1.6,0),Vector3(.12,1.5,.4),frame)
			piece(w+Vector3(0,1.6+k*.65,0),Vector3(2,.12,.43),frame)
			piece(w+Vector3(k*2.88,1.5,0),Vector3(.2,3,.34),frame)
		solid(w+Vector3.UP*.45,Vector3(2,.9,.3),paint,wall)
		solid(w+Vector3.UP*2.65,Vector3(2,.7,.3),paint,wall)
		world.glass(w+Vector3.UP*1.6)
		piece(w+Vector3.UP*1.6,Vector3(.06,1.2,.15),frame)
		piece(w+Vector3.UP*1.84,Vector3(1.86,.06,.15),frame)
		piece(w+Vector3.UP*.15,Vector3(6,.3,.36),"796e60","brick")
		var facade := street+Vector3(0,1.5,s*2.5)
		solid(facade,Vector3(.3,3,3),paint,wall)
		piece(facade-Vector3.UP*1.35,Vector3(.36,.3,3),"73665c","brick")
		piece(street+Vector3(0,1.5,s*1.02),Vector3(.4,3,.12),frame)
		# Pitched zinc sheets with contrasting fascia and closed gables.
		var pitch := .33+index*.047
		var h := 4.42*tan(pitch)
		piece(p+Vector3(0,3+h*.5,s*2.21),Vector3(4.42/cos(pitch),.17,7),roof,"zinc",Vector3(0,PI/2,s*pitch))
		for k in [-1,1]:
			var end := p+Vector3(k*3.48,3,0)
			beam(end+Vector3(0,0,s*4.44),end+Vector3.UP*h,.16,frame)
		for j in 15:
			var width := 8.28*(1.0-float(j)/15)
			piece(p+Vector3(s*3,3+h*(j+.5)/15,0),Vector3(.24,h/15+.006,width),paint,wall)
		piece(p+Vector3(0,3,s*4.39),Vector3(7,.2,.14),frame)
	piece(p+Vector3(0,3+4.42*tan(.33+index*.047),0),Vector3(7.1,.19,.24),roof)
	piece(p+Vector3(side*1.7,4,1.45),Vector3(.56,2.4,.62),"a06651","brick")
	piece(p+Vector3(side*1.7,5.2,1.45),Vector3(.7,.14,.76),"4b4945")
	solid(street+Vector3.UP*2.67,Vector3(.32,.66,2),paint,wall)
	piece(street+Vector3(-side*.65,2.57,0),Vector3(1.5,.12,2.52),roof,"zinc",Vector3(0,0,side*.14))
	for s in [-1,1]:
		beam(street+Vector3(0,1.9,s*1.12),street+Vector3(-side*1.15,2.43,s*1.12),.09,frame)
	piece(p+Vector3.UP*.018,Vector3(6,.035,8),"89755c","boards")
	# A solid ceiling hides the attic. The flue runs down into a stove.
	piece(p+Vector3.UP*2.99,Vector3(6,.12,8),"988b72","boards")
	solid(p+Vector3(side*1.7,1.51,1.45),Vector3(.58,3,.65),"8b5645","brick")
	solid(p+Vector3(side*1.7,.57,1.45),Vector3(1.2,1.14,1.05),"ac8267","brick")
	piece(p+Vector3(side*1.08,.54,1.45),Vector3(.08,.58,.67),"302f2b")
	for j in [-1,0,1]:
		piece(p+Vector3(0,2.86,j*2.45),Vector3(6,.22,.18),"544539","boards")
	var table := p+Vector3(side*1.73,0,-1.7)
	world.collider(table+Vector3.UP*.43,Vector3(1.25,.86,1.75),"boards")
	art.place("WoodenTable_01",table,Vector3(1.25,.86,1.75))
	var objects=["pot_enamel_01","desk_lamp_arm_01","alarm_clock_01","boombox","wooden_bowl_01","brass_pot_01","vintage_oil_lamp"]
	art.place(objects[posmod(i*side,7)],table+Vector3.UP*.86,Vector3.UP*.24,0,27)
	piece(p+Vector3(0,.048,0),Vector3(2.4,.015,3.8),"734636","plaster")
	if clinic: clinic_room(p)
	# Low fences leave a gap between neighbouring yards.
	for s in [-1,1]:
		var f := p+Vector3(-side*1.8,0,s*5.25)
		world.collider(f+Vector3.UP*.46,Vector3(4,.92,.16),"boards")
		for j in 17:
			var height := rng.randf_range(.8,1.12)
			piece(f+Vector3(j*.235-1.88,height*.5,0),Vector3(.18,height,.08),"796b54","boards",Vector3(0,0,rng.randf_range(-.04,.04)))
		for y in [.21,.66]: piece(f+Vector3(0,y,.07),Vector3(4,.11,.08),"554e41")

func pine(p:Vector3,h:float):
	var tree="pine_sapling_small" if int(absf(p.x+p.z))%4 else "tree_small_02"
	var width=h*(.39 if tree=="pine_sapling_small" else .62)
	art.place(tree,p-Vector3.UP*.1,Vector3(width,h,width),p.z,115)
	if int(absf(p.z))%3==0:
		art.place("fern_02",p+Vector3.RIGHT*.7,Vector3.UP*.65,p.x,32)

func orchard(p:Vector3):
	art.place("tree_small_02",p,Vector3(3.2,4.7,3.2),p.z,95)
	world.collider(p+Vector3.UP*1.1,Vector3(.28,2.2,.28),"boards")

func verge(p:Vector3,i:int,h:float):
	var plants=["grass_medium_01","grass_medium_02","grass_bermuda_01","nettle_plant","weed_plant_02","celandine_01","dandelion_01","periwinkle_plant"]
	var id=plants[i%3] if i%7 else plants[3+i%5]
	art.place(id,p,Vector3.UP*h,i*2.39,29)

func build():
	terrain("VIL")
	broken_perimeter("VIL")
	for side in [-1,1]:
		for i in range(-3,4):
			section = floori(i/3.0)+3
			house(side,i)
		section = 11+side
		for i in 29:
			var p := Vector3(side*rng.randf_range(16,54),0,rng.randf_range(-82,82))
			p.y=ground_height(p.x,p.z,"VIL")
			pine(p,rng.randf_range(6,14))
			world.collider(p+Vector3.UP*2,Vector3(.4,4,.4),"boards")
		for i in 12:
			pine(Vector3(rng.randf_range(-24,24),0,side*rng.randf_range(62,90)),rng.randf_range(8,15))
		section = 6+side
		for i in 460:
			var p := Vector3(side*rng.randf_range(3.38,6),0,rng.randf_range(-52,50))
			var h := rng.randf_range(.09,.38)
			if absf(fmod(absf(p.z)+8,16)-8)>1.3: verge(p,i,h)
		for i in 35:
			var z:=rng.randf_range(-48,48)
			art.place("sand_rocks_small_01",Vector3(side*3.35,.005,z),Vector3(.65,.055,.5),z,26)
		for i in 12:
			var edge:=Vector3(side*14,0,i*8-44)
			art.place(["shrub_01","shrub_02","shrub_03","shrub_04","tree_stump_01","dead_tree_trunk","dry_branches_medium_01"][i%7],edge,Vector3.UP*rng.randf_range(.55,1.1),i,55)
	section = 10
	for i in 36:
		var angle := TAU*i/36
		art.place("rock_face_02",Vector3(cos(angle)*124,-12,sin(angle)*124),Vector3(91,rng.randf_range(32,55),55),-angle,220)
	section = 8
	for z in [-19,-16,-13]: orchard(Vector3(5,0,z))
	section = 8
	for i in range(-3,4):
		var base := Vector3(4.35,0,i*16+6)
		solid(base+Vector3.UP*3.4,Vector3(.21,6.8,.21),"635747","boards")
		piece(base+Vector3.UP*6.45,Vector3(1.65,.14,.14),"433f38")
		for x in [-.67,.67]:
			var start := base+Vector3(x,6.65,0)
			piece(start,Vector3(.11,.3,.11),"445450")
			if i==3: continue
			for j in 8:
				var a := start+Vector3(0,-sin(j*PI/8)*.62,j*2)
				var b := start+Vector3(0,-sin((j+1)*PI/8)*.62,(j+1)*2)
				beam(a,b,.025,"312f2d")
	flush()

func building(p:Vector3,floors:int,skin:String,color:String):
	var h:=floors*3.1
	if floors>1: solid(p+Vector3.UP*(h+3)*.5,Vector3(8,h-3,9),color,skin)
	piece(p+Vector3.UP*2.99,Vector3(8,.1,9),"5e574c","boards")
	piece(p+Vector3.UP*.021,Vector3(8,.04,9),"6f6455","boards")
	for sign_x in [-1,1]:
		solid(p+Vector3(0,1.5,sign_x*4.4),Vector3(8,3,.2),color,skin)
		for s in [-1,1]:
			solid(p+Vector3(sign_x*3.89,1.5,s*2.8),Vector3(.22,3,3.4),color,skin)
		solid(p+Vector3(sign_x*3.89,2.7,0),Vector3(.22,.6,2.2),color,skin)
		for y in [.3,1.15,2.0]:
			piece(p+Vector3(0,y,sign_x*3.94),Vector3(4,.09,.65),"6d5542","boards")
		for x in [-1.94,1.94]: piece(p+Vector3(x,1.05,sign_x*3.94),Vector3(.08,2.1,.64),"32373a")
		world.collider(p+Vector3(0,1,sign_x*3.95),Vector3(4,2,.6))
	piece(p+Vector3.UP*h,Vector3(8.5,.26,9.5),"4b5355","zinc")
	for side in [-1,1]:
		for floor_index in floors:
			for j in [-1,0,1]:
				if floor_index==0 and j==0:
					piece(p+Vector3(side*4.55,2.6,0),Vector3(1.45,.12,2.8),"666359","zinc")
					continue
				var w:=p+Vector3(side*4.02,1.7+floor_index*3.1,j*2.7)
				piece(w,Vector3(.13,1.6,1.7),["354348","526164","32393a","4d504b"][posmod(j+floor_index,4)])
				piece(w+Vector3.UP*.24,Vector3(.18,.06,1.69),"878878")
				piece(w+Vector3.DOWN*.81,Vector3(.37,.1,1.88),"978977")
				piece(w+Vector3.UP*.75,Vector3(.24,.14,1.92),"a79d88")
				piece(w,Vector3(.17,1.52,.07),"9d9180")
		piece(p+Vector3(0,.27,side*4.51),Vector3(8,.54,.12),"514e47","plaster")

func gantry(z:float,width:float,h:float,col:String):
	for side in [-1,1]:
		solid(Vector3(side*width,h*.5,z),Vector3(.52,h,.52),col,"zinc")
		beam(Vector3(side*width,h-2,z),Vector3(side*(width-2),h,z),.23,col)
	piece(Vector3(0,h,z),Vector3(width*2+.6,.62,.65),col,"zinc")

func region(code:String):
	rng.seed=code.hash()
	var rural:=code in ["FOR","PAS","QUA"]
	terrain(code)
	broken_perimeter(code)
	for side in [-1,1]:
		section=11+side
		for i in 19:
			var x:=rng.randf_range(14 if code=="FOR" else 29,53)
			var p:=Vector3(side*x,0,rng.randf_range(-63,63))
			p.y=ground_height(p.x,p.z,code)
			pine(p,rng.randf_range(6,16))
			world.collider(p+Vector3.UP*2,Vector3(.4,4,.4),"boards")
		for i in 7:
			pine(Vector3(rng.randf_range(-27,27),0,side*rng.randf_range(52,68)),rng.randf_range(8,16))
		section=side+3
		for i in range(-4,3):
			var z:=float(i*13)
			var p:=Vector3(side*(16+posmod(i,3)),0,z)
			match code:
				"FOR":
					if i%2==0: building(p,1,"boards","846749")
					for j in 5:
						var t:=Vector3(side*(7+j*.5),.3+.46*(j%2),z+6)
						piece(t,Vector3(.53,5,.53),"674932","boards",Vector3(0,0,PI/2),"pole")
					solid(Vector3(side*8,.51,z+6),Vector3(6,1,1),"67543e","boards")
				"PAS","QUA":
					for j in 4:
						var rock:=p+Vector3(side*j*5,0,0)
						var h:=rng.randf_range(5,15)+j*3
						if code=="PAS":
							art.place("rock_face_01",rock-Vector3.UP*h*.5,Vector3(10,h*1.5,18),0,145)
							world.collider(rock,Vector3(9,h,13))
						else:
							solid(rock,Vector3(7,5+j*5,13),"b4a891","plaster")
				"SUB":
					building(p,1,"plaster","aea087")
					for j in [-1,1]:
						piece(p+Vector3(-side*4.13,1.27,j*2),Vector3(.2,2.54,3.6),"53625d","zinc")
				"EST","MIL":
					building(p,2 if code=="EST" else 3,"zinc","486477" if code=="EST" else "824e39")
					piece(p+Vector3(0,7,0),Vector3(1.8,20,1.8),"775342","brick",Vector3.ZERO,"pole")
					piece(p+Vector3(-side*5,4,0),Vector3(.8,13,.8),"805840","zinc",Vector3(PI/2,0,0),"pole")
				"CTY":
					if i!=-1: building(p,3+posmod(i,3),"brick","9f7158")
					else:
						for j in [-1,1]: orchard(p+Vector3(0,0,j*4))
				"RAI":
					building(p,1,"zinc","73756d")
					if i%2==0:
						solid(Vector3(side*7,2,z),Vector3(.32,4,.32),"464d4b")
						piece(Vector3(side*7,4,z),Vector3(7,.18,25),"636e76","zinc")
				"DAM":
					if side<0:
						solid(Vector3(-10,.53,z),Vector3(.6,1.06,13),"666c6d","plaster")
						piece(Vector3(-23,.06,z),Vector3(25,.05,13),"436778","soil")
					else:
						solid(p+Vector3.UP*4,Vector3(7,8,13),"898980","plaster")
						piece(p+Vector3(-4,4,0),Vector3(2,9,2),"587074","zinc",Vector3.ZERO,"pole")
	section=6
	for i in 12:
		var s:=1 if i%2 else -1
		var point:=Vector3(s*(5.6+posmod(i*7,4)),0,15-i*5.7)
		if code in ["FOR","PAS"]:
			if i%2==0: pine(point,8.5)
			else: orchard(point)
		elif code=="CTY":
			var post:=point+Vector3.UP*2.25
			solid(post,Vector3(.12,4.5,.12),"3e4749")
			beam(post+Vector3.UP*2.25,post+Vector3(-s,2.38,0),.12,"3e4749")
			piece(post+Vector3(-s,2.31,0),Vector3(.75,.18,.4),"b5aba0")
		elif code in ["EST","MIL","SUB","QUA"]:
			var height:=1.0+i%3*.35
			solid(point+Vector3.UP*height*.5,Vector3(2,height,1.4),"665746","boards")
			for dx in [-.76,.76]:
				piece(point+Vector3(dx,height*.5,0),Vector3(.11,height+.03,1.45),"333939")
	for j in 290:
		var grass:=Vector3((1 if j%2 else -1)*rng.randf_range(3.55,10),0,rng.randf_range(-55,35))
		if code=="RAI": grass.x*=1.32
		verge(grass,j,.22+.18*sin(j*.7))
	match code:
		"PAS":
			for z in [-22,-17,-12]:
				gantry(z,5,4,"666c6c")
				piece(Vector3(0,4.35,z),Vector3(11,.4,5),"737272","plaster")
		"QUA":
			gantry(-18,8,9,"a57332")
			beam(Vector3(-9,1,-29),Vector3(9,8,-20),.82,"76654a")
		"EST","MIL":
			for z in [-42,-28,-14,0,14]: gantry(z,10,7,"814534" if code=="MIL" else "516472")
		"RAI":
			for x in [-2,2]:
				for s in [-1,1]: piece(Vector3(x+s*.74,.1,0),Vector3(.12,.16,120),"424347")
				for j in range(-60,60): piece(Vector3(x,.035,j),Vector3(2.35,.07,.29),"53483a","boards")
		"CTY":
			for x in [-6,6]:
				solid(Vector3(x,1,-20),Vector3(2,2,2),"99948b","plaster")
				piece(Vector3(x,3,-20),Vector3(1.2,3,1.2),"576164","plain",Vector3.ZERO,"pole")
		"DAM": gantry(-13,9,6,"888c8a")
		"SUB": gantry(-6,10,3.8,"567265")
		"FOR": gantry(4,5,4,"6e553d")
	flush()

func shelter(rooms:Array):
	solid(Vector3(0,-.12,0),Vector3(34,.24,22),"746659","boards")
	solid(Vector3(0,4.2,0),Vector3(34,.26,22),"716254","plaster")
	for side in [-1,1]:
		solid(Vector3(side*17,2,0),Vector3(.32,4,22),"906350","brick")
		solid(Vector3(0,2,side*11),Vector3(34,4,.32),"977965","brick")
	for i in range(-4,5):
		piece(Vector3(i*4,3.8,0),Vector3(.28,.5,22),"463e36","zinc")
		for z in [-6,0,6]:
			piece(Vector3(i*4,3.52,z),Vector3(.45,.1,2.4),"ecbd78")
	solid(Vector3(0,1.5,0),Vector3(4,3,7),"45514e","zinc")
	for i in 8:
		var x:float=(i-3.5)*3.65
		solid(Vector3(x,.48,-7.75),Vector3(3.2,.96,.8),"805738","boards")
		piece(Vector3(x,.99,-7.75),Vector3(3.43,.12,1),"b48d62","boards")
		piece(Vector3(x,2.65,-9),Vector3(3.32,.68,.14),"2b3935")
		var goods=["wooden_crate_01","all_purpose_cleaner","bench_vice_01","binder_notebook","cardboard_box_01","Drill_01","binoculars","ammo_box"]
		art.place(goods[i],Vector3(x,1.05,-7.69),Vector3.UP*.24,0,30)
	for i in 16:
		var side:=1 if i%2 else -1
		var pos:=Vector3(side*(9 if i%4<2 else 15),0,-3+floori(i/4.0)*3.45)
		var stations=["worn_metal_rack","portable_generator","portable_searchlight","ventilation_grille","wooden_bucket_01","barrel_stove","drawer_cabinet","Sofa_01","tool_cart","drill_press_01","steel_locker","Barrel_01","wooden_bookshelf_worn","wooden_stool_01","wooden_military_crate","Television_01"]
		var height:float=[1.9,1,.9,1,.6,1.2,1.1,.95,1,1.5,1.9,1,1.85,.58,.68,.85][i]
		art.place(stations[i],pos,Vector3.UP*height,0,55)
		world.collider(pos+Vector3.UP*height*.5,Vector3(1.1,height,.85))
		for j in rooms[i]:
			art.place("wooden_crate_01",pos+Vector3(1.35,.36*j,0),Vector3(.52,.36,.48),0,35)
	for i in 7:
		art.place("caged_hanging_light",Vector3(i*4-12,3.16,0),Vector3.UP*.36)
	for i in 5:
		art.place("cable_tray",Vector3(-3,3.51,i*2-4),Vector3(.36,.14,2))
	art.place("electrical_cabinet",Vector3(-13,0,10),Vector3(.72,1.1,.35),0,50,true)
	art.place("workshop_shelf",Vector3(-10,0,10),Vector3(1.2,1.8,.5),0,50,true)
	flush()

func ground_height(x:float,z:float,code:String) -> float:
	var valley := 17.0 if code=="VIL" else 23.0
	var edge := smoothstep(valley,valley+25,absf(x+sin(z*.054)*5))
	var hill := 3.5+2.7*sin(z*.061+x*.039)+2.1*cos(x*.14-z*.037)
	if code=="PAS": hill*=2.0
	if code=="QUA": hill*=1.45
	return edge*hill+smoothstep(54,73,absf(z))*(2.5+1.6*cos(x*.07))

func terrain(code:String):
	var rural := code in ["VIL","FOR","QUA","PAS"]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(-130,130,2):
		for x in range(-130,130,2):
			for point in [Vector2(x,z),Vector2(x+2,z),Vector2(x,z+2),Vector2(x+2,z),Vector2(x+2,z+2),Vector2(x,z+2)]:
				surface.add_vertex(Vector3(point.x,ground_height(point.x,point.y,code),point.y))
	surface.generate_normals()
	var terrain_mesh := MeshInstance3D.new()
	terrain_mesh.mesh=surface.commit()
	var mat := ShaderMaterial.new()
	mat.shader=preload("res://ground.gdshader")
	mat.set_shader_parameter("wet_lane",code=="VIL")
	mat.set_shader_parameter("dirt",load("res://art/soil.png"))
	mat.set_shader_parameter("gravel",load("res://art/road.png"))
	mat.set_shader_parameter("soil_color",Color("9d9272" if rural else "92918b"))
	mat.set_shader_parameter("winding",1.3 if rural else .45)
	if code=="RAI": mat.set_shader_parameter("road_width",-1.0)
	terrain_mesh.material_override=mat
	terrain_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(terrain_mesh)
	terrain_mesh.create_trimesh_collision()
	terrain_mesh.get_child(0).set_meta("skin","soil" if rural else "plain")

func broken_perimeter(code:String):
	var base_radius:=64.0 if code=="VIL" else 57.0
	for i in 36:
		var angle:=TAU*i/36
		var distance:=base_radius+7*sin(angle*3.0)+5*cos(angle*5.0)
		var p:=Vector3(cos(angle)*distance,0,sin(angle)*distance)
		p.y=ground_height(p.x,p.z,code)
		var dim:=Vector3(14,7+2*sin(angle*4),10)
		art.place(["rock_07","rock_09","boulder_01"][i%3],p-Vector3.UP*1.5,dim,-angle,160)
		world.collider(p+Vector3.UP*1.6,Vector3(10,4.2,9))

func clinic_room(origin:Vector3):
	# A waist-high enamel band follows the inside walls, leaving the doorway open.
	piece(origin+Vector3(-2.831,.64,0),Vector3(.028,1.22,7.6),"658579","plaster")
	for side in [-1,1]:
		piece(origin+Vector3(0,.41,side*3.834),Vector3(5.68,.78,.024),"658579","plaster")
	var bed:=origin+Vector3(1.48,0,-2.36)
	world.collider(bed+Vector3.UP*.43,Vector3(.91,.86,2.0))
	for x in [-.39,.39]:
		for z in [-.91,.91]:
			piece(bed+Vector3(x,.41,z),Vector3(.045,.82,.045),"616a65","plain",Vector3.ZERO,"pole")
		beam(bed+Vector3(x,.33,-.91),bed+Vector3(x,.33,.91),.045,"616a65")
	piece(bed+Vector3.UP*.75,Vector3(.91,.14,2),"888477")
	piece(bed+Vector3.UP*.85,Vector3(.89,.08,1.98),"7e9588")
	piece(bed+Vector3(0,.93,-.7),Vector3(.65,.12,.43),"d4ccb9")
	var cabinet:=origin+Vector3(-2.47,1.86,-1.7)
	solid(cabinet,Vector3(.43,.88,1.28),"b3b8a8")
	for side in [-1,1]:
		piece(cabinet+Vector3(.229,0,side*.305),Vector3(.035,.68,.55),"536b68")
		piece(cabinet+Vector3(.255,-.12,side*.1),Vector3(.05,.13,.025),"d0ccc2")
	for j in 4:
		var bottle:=origin+Vector3(-1.9,.99,-2.18+j*.14)
		piece(bottle,Vector3(.09,.18,.09),"77523a","plain",Vector3.ZERO,"pole")
		piece(bottle+Vector3.UP*.105,Vector3(.064,.046,.064),"c7c1ad","plain",Vector3.ZERO,"pole")
	piece(origin+Vector3(0,2.77,-1),Vector3(.48,.12,1.03),"505952")
	piece(origin+Vector3(0,2.696,-1),Vector3(.42,.035,.94),"e6dfc7")
	var light:=OmniLight3D.new()
	world.add_child(light)
	light.position=origin+Vector3(0,2.54,-1)
	light.light_color=Color("f7e6cb")
	light.light_energy=1.1
	light.omni_range=4
	light.distance_fade_enabled=true
	light.distance_fade_begin=12
	light.distance_fade_length=6
	piece(origin+Vector3(3.21,2.17,-2.45),Vector3(.1,.47,1.83),"334d4a")
	var plaque:=Label3D.new()
	world.add_child(plaque)
	plaque.position=origin+Vector3(3.27,2.17,-2.45)
	plaque.rotation.y=PI/2
	plaque.text="МЕДПУНКТ"
	plaque.font_size=52
	plaque.pixel_size=.0046
	plaque.outline_size=0
	plaque.modulate=Color("f3ead4")
	plaque.visibility_range_end=35
