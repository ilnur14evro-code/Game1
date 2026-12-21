extends "res://scenery.gd"

func oval(p:Vector3,s:Vector3,c:String,angle:=Vector3.ZERO):
	piece(p,s,c,"plain",angle,"ball")

func tube(p:Vector3,s:Vector3,c:String,angle:=Vector3.ZERO):
	piece(p,s,c,"plain",angle,"pole")

func arm(a:Vector3,b:Vector3,r:float,c:String):
	var d := b-a
	var rot := Quaternion(Vector3.UP,d.normalized()).get_euler()
	tube((a+b)*.5,Vector3(r,d.length(),r),c,rot)
	oval(a,Vector3.ONE*r,c)
	oval(b,Vector3.ONE*r,c)

const POST=Vector3(0,.0865,-.79)
const DOT=Vector3(0,.15,-.31)

static func has_optic(index:int,attachment:bool) -> bool:
	return attachment or index>=6

static func muzzle(index:int) -> Vector3:
	return Vector3(0,0,-1.07 if index>=6 else (-.965 if index%3==0 else -.9225))

# Lathe the annular housing from radius/depth pairs. The centre stays open.
func housing():
	var profile=[Vector2(.039,-.244),Vector2(.042,-.251),Vector2(.042,-.359),
		Vector2(.039,-.376),Vector2(.048,-.376),Vector2(.05,-.372),
		Vector2(.05,-.35),Vector2(.046,-.346),Vector2(.046,-.272),
		Vector2(.052,-.267),Vector2(.052,-.248),Vector2(.048,-.244)]
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material("plain"))
	for j in profile.size():
		var a:Vector2=profile[j]
		var b:Vector2=profile[(j+1)%profile.size()]
		var normal:Vector2=Vector2(b.y-a.y,a.x-b.x).normalized()
		surface.set_color(Color("16191b" if j<3 else ("44494a" if j in [3,5,10] else "262a2b")))
		for i in 40:
			for corner in [0,1,2,2,1,3]:
				var p:Vector2=a if corner<2 else b
				var angle:float=TAU*(i+corner%2)/40
				var radial:=Vector3(cos(angle),sin(angle),0)
				surface.set_normal(radial*normal.x+Vector3.BACK*normal.y)
				surface.add_vertex(radial*p.x+Vector3(0,DOT.y,p.y))
	var body:=MeshInstance3D.new()
	body.mesh=surface.commit()
	world.add_child(body)
	var mark:=MeshInstance3D.new()
	mark.name="LensDot"
	var disc:=CylinderMesh.new()
	disc.height=.0004
	disc.top_radius=.00125
	disc.bottom_radius=disc.top_radius
	disc.radial_segments=16
	var tint:=StandardMaterial3D.new()
	tint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	tint.albedo_color=Color("ff4924")
	disc.material=tint
	mark.mesh=disc
	mark.rotation.x=PI*.5
	mark.position=DOT
	world.add_child(mark)
	piece(Vector3(0,.09,-.31),Vector3(.044,.045,.086),"252a2c")
	for side in [-1,1]:
		piece(Vector3(.023*side,.093,-.31),Vector3(.009,.028,.09),"44494b")
	tube(Vector3(0,.2,-.31),Vector3(.033,.016,.033),"262829")
	tube(Vector3(.048,.15,-.31),Vector3(.029,.015,.029),"35393a",Vector3(0,0,PI/2))

func rifle(index:=0,optic:=false,preview:=false):
	var axis := Vector3(PI*.5,0,0)
	var steel := "2a3033"
	var edge := "4b5357"
	# Barrel, front post, wooden handguard and receiver.
	tube(Vector3(0,0,-.76),Vector3(.026,.29,.026),steel,axis)
	tube(Vector3(0,0,-.89),Vector3(.04,.065,.04),"1d2325",axis)
	tube(Vector3(0,.026,-.661),Vector3(.021,.19,.021),edge,axis)
	for z in [-.79,-.67,-.56]:
		tube(Vector3(0,0,z),Vector3(.048,.025,.048),steel,axis)
	piece(Vector3(0,.036,-.79),Vector3(.021,.075,.025),steel)
	piece(POST-Vector3.UP*.0095,Vector3(.007,.019,.008),"e0a854")
	for side in [-1,1]:
		piece(Vector3(side*.016,.07,-.79),Vector3(.005,.032,.012),steel)
		piece(Vector3(side*.029,0,-.485),Vector3(.022,.069,.195),["714226","965334","613623","34434b","324949","47504b","78513d","4c4438","403d32"][index],"boards")
		for i in 4:
			piece(Vector3(side*.04,.018,-.53+i*.032),Vector3(.003,.012,.02),"35281f")
	tube(Vector3(0,.02,-.48),Vector3(.065,.195,.065),"754028",axis)
	piece(Vector3(0,-.018,-.265),Vector3(.082,.097,.25),steel)
	tube(Vector3(0,.026,-.27),Vector3(.079,.249,.079),"384146",axis)
	piece(Vector3(0,.061,-.276),Vector3(.044,.014,.206),"181d20")
	for i in 10:
		piece(Vector3(0,.07,-.36+i*.018),Vector3(.055,.007,.011),edge)
	for x in [-.023,.023]:
		piece(Vector3(x,.083,-.317),Vector3(.026,.023,.023),steel)
		piece(Vector3(x,.09,-.304),Vector3(.009,.007,.002),"c9bb8c")
	for i in 3:
		tube(Vector3(-.043,-.004,-.354+i*.063),Vector3(.013,.006,.013),edge,Vector3(0,0,PI/2))
	piece(Vector3(0,-.115,-.338),Vector3(.061,.154,.09),"1b2022","plain",Vector3(.18,0,0))
	# Distinct silhouettes on the inspection bench and in first person.
	var trim=["765032","965334","613623","34434b","324949","47504b","78513d","4c4438","403d32"][index]
	var pattern=index%3
	if pattern==0:
		tube(Vector3(0,0,-.87),Vector3(.066,.19,.066),edge,axis)
	elif pattern==1:
		for j in 6:
			tube(Vector3(0,0,-.66-j*.021),Vector3(.058,.013,.058),steel,axis)
	else:
		tube(Vector3(0,-.042,-.68),Vector3(.055,.32,.055),trim,axis)
		piece(Vector3(0,-.043,-.7),Vector3(.06,.046,.16),steel)
	if preview:
		piece(Vector3(0,-.105,-.2),Vector3(.06,.165,.075),trim,"boards",Vector3(-.29,0,0))
		piece(Vector3(0,-.01,-.025),Vector3(.058,.064,.26),steel)
		piece(Vector3(0,-.042,.082),Vector3(.066,.14,.045),edge)
		if index<3 or index>=6:
			piece(Vector3(0,-.042,.015),Vector3(.064,.102,.17),trim,"boards",Vector3(.16,0,0))
	else:
		arm(Vector3(-.194,-.235,-.19),Vector3(-.075,-.081,-.457),.108,"424b40")
		arm(Vector3(-.078,-.08,-.457),Vector3(-.036,-.036,-.476),.089,"302e29")
		for j in 4:
			arm(Vector3(-.046,-.014,-.51+j*.021),Vector3(-.05,-.049,-.51+j*.021),.021,"514b3d")
	if index>=6:
		tube(Vector3(0,0,-.97),Vector3(.056,.2,.056),steel,axis)
	if has_optic(index,optic): housing()
	flush()
	for mesh in world.get_children():
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func chest():
	piece(Vector3(0,.39,0),Vector3(1.25,.78,.74),"946b44","boards")
	piece(Vector3(0,.8,0),Vector3(1.3,.09,.8),"be9057","boards")
	for side in [-1,1]:
		for y in [.08,.69]:
			piece(Vector3(0,y,side*.38),Vector3(1.26,.083,.045),"5c4733")
		piece(Vector3(side*.48,.43,0),Vector3(.079,.87,.827),"e6aa43")
		piece(Vector3(0,.55,side*.391),Vector3(.16,.27,.046),"343635")
		piece(Vector3(0,.61,side*.413),Vector3(.07,.1,.036),"aba592")
	flush()
