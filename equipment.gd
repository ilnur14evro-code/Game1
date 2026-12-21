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
	piece(Vector3(0,.077,-.79),Vector3(.007,.019,.008),"e0a854")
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
	if optic or index>=6:
		piece(Vector3(0,.096,-.3),Vector3(.038,.06,.12),steel)
		tube(Vector3(0,.13,-.31),Vector3(.07,.17,.07),"1e2426",axis)
		tube(Vector3(0,.13,-.222),Vector3(.051,.008,.051),"39525b",axis)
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
