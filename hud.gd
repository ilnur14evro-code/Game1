extends Control
const INK=Color("101a20b8")
const WHITE=Color("f1f0df")
const AMBER=Color("ffc267")
const GREEN=Color("7ed6b3")
var game
var scene
var conflicts:={}
var controls := {}
var icons := {}
var defaults := {
	"fire":[-165,-205,57],"aim":[-84,-341,41],"reload":[-279,-155,37],
	"jump":[-65,-115,40],"crouch":[-183,-75,37],"run":[126,366,39],
	"bag":[88,158,36],"heal":[-360,-75,36],"action":[-305,-295,44],
	"pause":[-54,52,29],"secondary":[78,263,36]}
var radius_scale:=1.0
var alpha:=.85

var damage:=0.0
var marker:=0.0

func _ready():
	for id in defaults: icons[id]=load("res://assets/icons/"+id+".svg")
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func location(k:String) -> Vector2:
	var margin=Vector2.ONE*(maxf(radius(k),touch_radius(k))+6)
	var area=scene.safe_bounds()
	if controls.has(k): return (controls[k]*size).clamp(area.position+margin,area.end-margin)
	var d=defaults[k]
	return Vector2(d[0]+(size.x if d[0]<0 else 0),d[1]+(size.y if d[1]<0 else 0)).clamp(area.position+margin,area.end-margin)

func radius(k:String) -> float:
	return defaults[k][2]*radius_scale*scene.options.sizes.get(k,1.0)

func touch_radius(k:String) -> float:
	return maxf(32,(radius(k)+4)*scene.options.touch.get(k,1.0))

func enabled(k:String) -> bool:
	return k!="secondary" or scene.options.secondary

func pick(p:Vector2) -> String:
	var nearest=""
	var distance=INF
	for k in defaults:
		if not enabled(k): continue
		if scene.screen=="hall" and not k in ["action","pause"]: continue
		if k=="action" and scene.near<0 and not scene.editing: continue
		var d=p.distance_to(location(k))
		if d<=touch_radius(k) and d<distance:
			distance=d
			nearest=k
	return nearest

func draw_zone(key,pos,extent):
	var color=WHITE
	if scene.selected_control==key: color=AMBER
	if conflicts.has(key): color=Color("ff6552")
	draw_circle(pos,extent,Color(color,.12))
	ring(pos,extent,color,3 if scene.selected_control==key else 1.5)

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
	label(Vector2(148,41),"Здоровье   %d" %roundi(r.hp),20)
	bar(Vector2(40,60),218,r.hp,GREEN if r.hp>30 else Color.SALMON,10)
	bar(Vector2(40,79),218,r.stamina,AMBER)
	if scene.options.fps: label(Vector2(155,118),"%d FPS"%Engine.get_frames_per_second(),15)
	if scene.editing:
		draw_rect(scene.safe_bounds().grow(-3),Color(AMBER,.65),false,2)
		draw_zone("stick",scene.center(),scene.stick_radius())
	for k in defaults:
		if not enabled(k): continue
		var p=location(k)
		var rad=radius(k)
		if k=="action" and scene.near<0 and not scene.editing: continue
		var active:bool=(k=="run" and (scene.sprint or scene.runner.locked or (scene.runner.automatic(scene.options,scene.stick) and not scene.aiming and not scene.crouch and not scene.fatigue_stop))) or (k=="aim" and scene.aiming) or (k=="crouch" and scene.crouch) or k=="action"
		var c=AMBER if active or scene.editing else WHITE
		var opacity=scene.options.opacity.get(k,1.0)
		var bg=Color("805324bc") if active else Color("17191ba8")
		bg.a*=opacity
		var rect=Rect2(p-Vector2.ONE*rad*.83,Vector2.ONE*rad*1.66)
		if k=="fire": draw_circle(p,rad,bg)
		else: draw_rect(rect,bg)
		if scene.editing: draw_zone(k,p,touch_radius(k))
		var tint=Color(AMBER if active else WHITE,opacity)
		draw_texture_rect(icons[k],Rect2(p-Vector2.ONE*rad*.56,Vector2.ONE*rad*1.12),false,tint)
		if k=="heal": label(p+Vector2(rad*.7,rad*.66),str(r.bag.get("U05",0)+r.pockets.med.get("U05",0)),16)
	if damage>0:
		draw_rect(Rect2(Vector2.ZERO,size),Color(1,.12,.04,damage),false,24)
