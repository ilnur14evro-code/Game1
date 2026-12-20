extends RefCounted

# Batch opaque pieces by material and street section. UVs follow local face axes in metres.
var chunks := {}
var materials := {}
var shapes := {}
var rng := RandomNumberGenerator.new()
var world: Node3D
var section := 0

func _init(parent:Node3D):
	world = parent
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
		if key != "plain":
			m.albedo_texture = load("res://art/"+key+".png")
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
			if skin=="road": uv.x += 3.5
			st.set_uv(uv/tile)
		st.set_color(tint)
		st.set_normal(rot*n)
		st.add_vertex(rot*v+pos)

func flush():
	for key in chunks:
		var node := MeshInstance3D.new()
		if key in ["plain10","plain11","plain12"]:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.mesh = chunks[key].commit()
		world.add_child(node)
	chunks.clear()

func solid(p:Vector3,s:Vector3,c:String,skin:="plain"):
	piece(p,s,c,skin)
	world.collider(p,s)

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
	# Low fences leave a gap between neighbouring yards.
	for s in [-1,1]:
		var f := p+Vector3(-side*1.8,0,s*5.25)
		world.collider(f+Vector3.UP*.46,Vector3(4,.92,.16))
		for j in 17:
			var height := rng.randf_range(.8,1.12)
			piece(f+Vector3(j*.235-1.88,height*.5,0),Vector3(.18,height,.08),"796b54","boards",Vector3(0,0,rng.randf_range(-.04,.04)))
		for y in [.21,.66]: piece(f+Vector3(0,y,.07),Vector3(4,.11,.08),"554e41")

func pine(p:Vector3,h:float):
	piece(p+Vector3.UP*h*.35,Vector3(.36,h*.7,.36),"514237","plain",Vector3.ZERO,"pole")
	for i in 6:
		var d := h*(.43-i*.056)*rng.randf_range(.83,1.1)
		var lean := Vector3(rng.randf_range(-.1,.1),i,rng.randf_range(-.13,.13))
		piece(p+Vector3.UP*h*(.28+i*.115),Vector3(d,h*.36,d),["152d29","21362c","233e35","29443b","395448","476153"][i],"plain",lean,"cone")

func orchard(p:Vector3):
	solid(p+Vector3.UP*1.1,Vector3(.24,2.2,.24),"594739")
	for i in 10:
		var branch := Vector3(cos(i*2.4),rng.randf_range(2.1,3.6),sin(i*2.4))
		beam(p+Vector3.UP*1.25,p+branch,.1,"514539")
		piece(p+branch,Vector3(1.5,1.42,1.5),["854523","ae6528","b78935","9c843a"][i%4],"plain",Vector3(.32,i,.7),"ball")

func build():
	solid(Vector3(0,-.5,0),Vector3(250,1,250),"a29b6d","soil")
	solid(Vector3.ZERO,Vector3(7,.04,250),"a6967e","road")
	for side in [-1,1]:
		solid(Vector3(side*124,1,0),Vector3(1,2,250),"615d53")
		solid(Vector3(0,1,side*124),Vector3(250,2,1),"615d53")
		for i in range(-3,4):
			section = floori(i/3.0)+3
			house(side,i)
		section = 11+side
		for i in 72:
			var p := Vector3(side*rng.randf_range(16,54),0,rng.randf_range(-82,82))
			pine(p,rng.randf_range(6,14))
			world.collider(p+Vector3.UP*2,Vector3(.4,4,.4))
		for i in 30:
			pine(Vector3(rng.randf_range(-24,24),0,side*rng.randf_range(62,90)),rng.randf_range(8,15))
		section = 6+side
		for i in 460:
			var p := Vector3(side*rng.randf_range(3.38,6),0,rng.randf_range(-52,50))
			var h := rng.randf_range(.09,.38)
			for j in 3:
				piece(p+Vector3(j*.06,h*.43,0),Vector3(.024,h,.016),["796134","a79559","847641"][j],"plain",Vector3(.12,j+i,j*.62-.62))
		for i in 340:
			var p := Vector3(side*rng.randf_range(1.1,3.65),.027,rng.randf_range(-52,50))
			piece(p,Vector3(.042,.008,.087),["82582c","ad7838","77694c"][i%3],"plain",Vector3(0,i,0))
	section = 10
	for i in 36:
		var angle := TAU*i/36
		piece(Vector3(cos(angle)*124,-7,sin(angle)*124),Vector3(91,rng.randf_range(42,85),55),"667a7c","plain",Vector3(.12,-angle,.21),"ball")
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
