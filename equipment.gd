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

func rifle(index:=0,optic:=false):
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

func guard(boss:bool):
	var root := world
	world = Node3D.new()
	world.name = "UpperBody"
	root.add_child(world)
	var coat := "9d693a" if boss else "594c41"
	var dark := "292c29"
	var olive := "454b3f"
	var gloves := "312c27"
	oval(Vector3(0,.06,0),Vector3(.57,.85,.39),coat)
	tube(Vector3(0,-.16,0),Vector3(.5,.28,.37),coat)
	tube(Vector3(0,-.16,0),Vector3(.53,.09,.39),dark)
	for side in [-1,1]:
		piece(Vector3(side*.22,-.13,-.15),Vector3(.13,.25,.16),"6b6454","boards",Vector3(.08,0,side*.1))
		oval(Vector3(side*.205,.38,-.035),Vector3(.25,.2,.29),coat)
	oval(Vector3(0,.25,0),Vector3(.57,.48,.42),olive)
	piece(Vector3(0,.15,-.184),Vector3(.365,.36,.078),olive)
	piece(Vector3(0,.27,-.23),Vector3(.17,.043,.012),"d1a353")
	for j in 3:
		piece(Vector3((j-1)*.119,.07,-.24),Vector3(.107,.164,.061),dark)
		piece(Vector3((j-1)*.119,.116,-.27),Vector3(.109,.055,.02),"6e6c52")
	piece(Vector3(0,.18,.229),Vector3(.39,.5,.195),"494837")
	tube(Vector3(0,.475,0),Vector3(.34,.18,.33),"764333" if not boss else "d09942")
	oval(Vector3(0,.661,-.02),Vector3(.322,.417,.33),"a3785c")
	oval(Vector3(0,.608,-.066),Vector3(.317,.252,.32),dark)
	piece(Vector3(0,.708,-.171),Vector3(.26,.061,.033),"191e21")
	oval(Vector3(0,.81,.005),Vector3(.419,.3,.43),olive if not boss else "754c32")
	tube(Vector3(0,.757,0),Vector3(.431,.042,.46),dark)
	if boss:
		oval(Vector3(0,.91,0),Vector3(.45,.17,.46),"a17440")
	for side in [-1,1]:
		piece(Vector3(side*.162,.331,-.171),Vector3(.052,.198,.04),dark)
		var elbow := Vector3(side*.333,.031,.01)
		arm(Vector3(side*.255,.34,0),elbow,.177,coat)
		var palm := Vector3(side*.078,.231,-.43-side*.108)
		arm(elbow,palm,.144,coat)
		oval(palm,Vector3(.135,.15,.13),gloves)
	tube(Vector3(0,.276,-.493),Vector3(.052,.68,.052),dark,Vector3(PI*.5,0,0))
	piece(Vector3(0,.279,-.37),Vector3(.102,.12,.333),"242526")
	piece(Vector3(0,.181,-.42),Vector3(.064,.2,.08),olive)
	flush()
	var torso := root
	for side in [-1,1]:
		world = Node3D.new()
		world.name = "LeftLeg" if side<0 else "RightLeg"
		torso.add_child(world)
		world.position = Vector3(side*.142,-.226,0)
		arm(Vector3.ZERO,Vector3(0,-.335,-.04),.213,olive)
		arm(Vector3(0,-.336,-.04),Vector3(0,-.638,0),.17,"383e37")
		oval(Vector3(0,-.353,-.103),Vector3(.19,.2,.112),dark)
		piece(Vector3(0,-.694,-.048),Vector3(.182,.147,.31),"2a2623")
		flush()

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
