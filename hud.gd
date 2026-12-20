extends Control
const INK=Color("101a20b8")
const WHITE=Color("f1f0df")
const AMBER=Color("ffc267")
const GREEN=Color("7ed6b3")
var game
var scene
var controls := {}
var defaults := {
	"fire":[-165,-205,57],"aim":[-84,-341,41],"reload":[-279,-155,37],
	"jump":[-65,-115,40],"crouch":[-183,-75,37],"run":[126,-333,39],
	"bag":[88,158,36],"heal":[-360,-75,36],"action":[-305,-295,44],
	"pause":[-54,52,29],"secondary":[78,-437,36]}
var radius_scale:=1.0
var alpha:=.85

var damage:=0.0
var marker:=0.0

func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func location(k:String) -> Vector2:
	if controls.has(k): return controls[k]*size
	var d=defaults[k]
	return Vector2(d[0]+(size.x if d[0]<0 else 0),d[1]+(size.y if d[1]<0 else 0))

func radius(k:String) -> float:
	return defaults[k][2]*radius_scale

func pick(p:Vector2) -> String:
	for k in defaults:
		if scene.screen=="hall" and not k in ["action","pause"]: continue
		if k=="action" and scene.near<0 and not scene.editing: continue
		if p.distance_to(location(k))<=radius(k)+4: return k
	return ""

func label(p:Vector2,t:String,s:int,c:=WHITE):
	var f=ThemeDB.fallback_font
	draw_string(f,p-Vector2(f.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,s).x*.5,-s*.34),t,HORIZONTAL_ALIGNMENT_LEFT,-1,s,c)

func ring(p:Vector2,r:float,c:Color,w:=2.0):
	draw_arc(p,r,0,TAU,48,c,w,true)

func bar(p:Vector2,w:float,value:float,c:Color,h:=6.0):
	draw_rect(Rect2(p,Vector2(w,h)),INK)
	draw_rect(Rect2(p,Vector2(w*clampf(value*.01,0,1),h)),c)

func _draw():
	if scene.screen=="hall":
		for k in ["pause","action"]:
			if k=="action" and scene.station<0: continue
			draw_circle(location(k),radius(k),INK)
			ring(location(k),radius(k),AMBER)
			label(location(k),"Дом" if k=="pause" else "Войти",16)
		return
	if not game or game.raid.is_empty(): return
	var r=game.raid
	var mid=size.x*.5
	draw_rect(Rect2(24,22,251,79),INK)
	label(Vector2(148,41),"%s   /   %d" %[game.zone,roundi(r.hp)],20)
	bar(Vector2(40,60),218,r.hp,GREEN if r.hp>30 else Color.SALMON,10)
	bar(Vector2(40,79),218,r.stamina,AMBER)
	if scene.options.fps: label(Vector2(155,118),"%d FPS"%Engine.get_frames_per_second(),15)
	for k in defaults:
		var p=location(k)
		var rad=radius(k)
		if k=="action" and scene.near<0 and not scene.editing: continue
		var active:bool=(k=="run" and scene.sprint) or (k=="aim" and scene.aiming) or (k=="crouch" and scene.crouch) or k=="action"
		var c=AMBER if active or scene.editing else WHITE
		draw_circle(p,rad,Color("573c27be") if active else INK)
		ring(p,rad,c,1.6)
		match k:
			"fire","secondary","aim":
				ring(p,rad*.48,c)
				if k!="aim": draw_circle(p,rad*.19,c)
				for i in 4:
					var v=Vector2.RIGHT.rotated(i*PI/2)
					draw_line(p+v*rad*.28,p+v*rad*.72,c,3,true)
			"pause":
				for x in [-7,7]: draw_line(p+Vector2(x,-11),p+Vector2(x,11),c,5)
			"reload":
				draw_arc(p,rad*.52,-PI*.45,PI*1.35,32,c,3,true)
				label(p,"R",16)
			"heal": label(p,"+ %d"%r.bag.get("U05",0),20)
			"bag":
				draw_rect(Rect2(p-Vector2(14,13),Vector2(28,30)),c,false,2)
				draw_rect(Rect2(p-Vector2(7,19),Vector2(14,6)),c,false,2)
				draw_line(p+Vector2(-12,1),p+Vector2(12,1),c,2)
			"action": label(p,"ВЗЯТЬ",16,AMBER)
			_:
				var d=1 if k=="crouch" else -1
				for y in [-5,6]:
					draw_polyline(PackedVector2Array([p+Vector2(-14,y-d*5),p+Vector2(0,y+d*6),p+Vector2(14,y-d*5)]),c,3,true)
				if k=="jump": draw_line(p+Vector2(-16,18),p+Vector2(16,18),c,2)
