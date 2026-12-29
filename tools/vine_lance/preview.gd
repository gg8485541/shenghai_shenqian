extends "res://ink.gd"

const LOOP:=2.4
const HIT:=.74
const STOP:=.065
const EXIT:=.765
const EXIT_POINT:=Vector2(1266.,352.)
const EMPTY=[-1,-1,-1,-1,-1,-1]
const CUES=[
	[.40,"wound",-12.,.75,-.55],[.63,"claw",-7.,.84,-.26],
	[HIT,"pierce",-5.,.95,.25],[EXIT+STOP,"limb_break_mech",-6.,1.18,.55],
	[1.13+STOP,"limb_break_flesh",-10.,1.25,.16],[1.34+STOP,"reverse",-13.,1.38,-.36]]
@export var swallow_blade:=false
var hunter
var duration:=LOOP
var lead:=0.
var title:="圣骸深潜    /    肉藤贯枪"
var cues:=CUES.duplicate()
var hero=preload("res://diver.gd").new()
var enemy=preload("res://enemy_draw.gd").new()
var sfx=preload("res://sound.gd").new()
var layers:=[]
var guard:=preload("res://ink.gd").new()
var sparks:=preload("res://ink.gd").new()
var elapsed:=0.
var paused:=false
var slow:=false
var camera_fx:=true
var font:=SystemFont.new()
var capture:="--take" in OS.get_cmdline_user_args()
var frame:=0
var hud:=Node2D.new()

func configure_loadout():
	if swallow_blade:
		hunter=preload("res://tools/vine_lance/cleaver.gd").new()
		title="圣骸深潜    /    吞刃 · 螺旋骨锥"
		duration=3.2
		lead=.40
		cues.append_array([[.24,"limb_break_flesh",-14.,.86,-.39],[1.91+STOP,"pin",-15.,1.26,-.42]])
	else:
		hunter=preload("res://tools/vine_lance/tendril.gd").new()

func _ready():
	configure_loadout()
	get_window().title=title
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	hunter.prepare()
	add_child(sfx)
	add_child(guard)
	add_child(sparks)
	guard.draw.connect(draw_guard)
	sparks.draw.connect(draw_impact)
	font.font_names=PackedStringArray(["Microsoft YaHei","SimHei"])
	for key in ["far","mid","front"]:
		var im:=Image.new()
		im.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/bell/depth/"+key+".png"))
		im.generate_mipmaps()
		layers.append(ImageTexture.create_from_image(im))
	var overlay:=CanvasLayer.new()
	add_child(overlay)
	overlay.add_child(hud)
	hud.draw.connect(draw_hud)

func _unhandled_input(e):
	if capture:return
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		replay()
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE:get_tree().quit()
			KEY_SPACE:paused=not paused
			KEY_ENTER,KEY_R:replay()
			KEY_S:slow=not slow
			KEY_M:sfx.muted=not sfx.muted
			KEY_F:camera_fx=not camera_fx
			KEY_LEFT,KEY_RIGHT:
				paused=true
				elapsed=wrapf(elapsed+(1. if e.keycode==KEY_RIGHT else -1.)/60.,0.,duration)
	if paused or sfx.muted:sfx.stop_all()
	queue_redraw()
	hud.queue_redraw()

func replay():
	sfx.stop_all()
	elapsed=.24
	paused=false

func _process(dt):
	if paused:return
	var old:=elapsed
	if capture:
		var frames:=roundi(duration*60.)
		slow=frame>=2*frames
		elapsed=.25+(frame-2*frames)/180. if slow else (frame%frames)/60.
		frame+=1
	else:
		elapsed=fposmod(elapsed+minf(dt,.05)/(3. if slow else 1.),duration)
	for cue in cues:
		if old<cue[0]+lead and elapsed>=cue[0]+lead:
			# The timeline already emits each cue once, even when offline rendering runs faster than real time.
			sfx.play(cue[1],cue[2]-(4. if slow else 0.),cue[3]*(.76 if slow else 1.),cue[4],2)
	queue_redraw()
	hud.queue_redraw()

func draw_hud():
	hud.draw_rect(Rect2(0,0,1600,58),Color("040c10"))
	hud.draw_rect(Rect2(0,842,1600,58),Color("040c10"))
	hud.draw_string(font,Vector2(50,37),title,HORIZONTAL_ALIGNMENT_LEFT,-1,22,Color("efcc96"))
	var rate:="慢放   × 0.33" if slow else "原速   × 1"
	if paused:rate="暂停   /   %03d"%roundi(elapsed*60.)
	hud.draw_string(font,Vector2(1310,37),rate,HORIZONTAL_ALIGNMENT_RIGHT,238,20,Color("9cdacb"))
	if not capture:
		hud.draw_string(font,Vector2(0,878),"单击重放        空格暂停        ←  →  逐帧        S  慢放        F  震屏        M  静音        Esc  退出",HORIZONTAL_ALIGNMENT_CENTER,1600,18,Color("a5b6b3"))

# Keep breathing periodic across the loop without rewinding the attack or motor.
func idle_time(t:float)->float:
	return .48+.49*sin(TAU*(t+lead)/(duration-STOP))

func backdrop(t:float,ext:float,feet_x:float):
	for tex in layers:
		draw_texture_rect(tex,Rect2(0,0,1600,900),false,Color(.72,.92,.99))
	rect(0,0,1600,900,Color(.006,.056,.089,.33+ext*.33))
	glow(Vector2(700,360),720,Color(.15,.68,.76,.115),.57)
	var cycle:=TAU*(t+lead)/(duration-STOP)
	for j in 64:
		var q:=Vector2(fposmod(j*213.97+22.*sin(cycle+j),1600.),fposmod(820.-j*86.47-21.*sin(cycle-.3*j),850.))
		disk(q,.7+fmod(j*1.57,1.6),Color(.68,.9,.88,.18+.14*cos(cycle+j)))
	glow(Vector2(feet_x+28.,733),234,Color(0,.01,.02,.93),.125)
	glow(Vector2(1100,739),250,Color(0,.01,.02,.9),.12)

func _draw():
	var t:=action_time()
	var ext:=smoothstep(.667,.837,t)*(1.-smoothstep(1.08,1.395,t))
	var wind:=smoothstep(.29,.62,t)*(1.-smoothstep(.615,.69,t))
	var pull:=sin(PI*smoothstep(1.11,1.49,t))
	var hit:=maxf(0.,t-HIT)
	var recoil:=smoothstep(HIT,.90,t)*(1.-smoothstep(1.13,1.57,t))
	var force:=(1.-smoothstep(0.,.22,hit)) if t>=HIT else 0.
	var zoom:=1.025+.075*wind+.029*ext
	var kick:=1.-smoothstep(EXIT,EXIT+.155,t) if t>=EXIT else 0.
	var shake:=Vector2(10.*cos(hit*125.),6.*sin(hit*155.))*force+Vector2(12.,-6.)*kick*cos((t-EXIT)*114.)
	if not camera_fx:shake=Vector2.ZERO
	scale=Vector2.ONE*zoom
	position=Vector2(800,450)*(1.-zoom)+shake+Vector2(34.*wind-23.*ext,0)
	backdrop(t,ext,236.)
	var surge:=smoothstep(.64,.735,t)*(1.-smoothstep(.79,1.03,t))
	if surge>.01:
		for j in 38:
			var k:=fposmod(17.331*j,1.)
			var x:=370.+fposmod(192.*j+(t-.64)*2150.,935.)
			var y:=394.+(1. if j%2 else -1.)*(31.+187.*k)
			var col:=Color("ff9060") if j%3 else Color("aff9ff")
			ln(Vector2(x-85.-160.*k,y+3.),Vector2(x,y),Color(col,.38*surge*(1.-k)),1.+2.*k)
	var age:=-1.
	if t>.29 and t<1.72:
		age=.043*smoothstep(.29,.62,t)+.101*smoothstep(.62,.755,t)+.13*smoothstep(1.07,1.39,t)+.206*smoothstep(1.39,1.72,t)
	hunter.launch=ext
	hunter.tension=wind
	hunter.pull=pull
	hunter.clock_s=t
	hunter.beat=lerpf(-.25,1.35,smoothstep(.57,.99,t)) if t<1.07 else lerpf(1.35,-.25,smoothstep(1.07,1.41,t))
	var pose={"hunter":hunter,"human_head":true,"human_legs":true,"hunter_knife":true,
		"grip_preview":null,"combat":true,"slot0_age":age,"depth_25d":true}
	hero.draw(self,EMPTY,Vector2(236,736),1.31,idle_time(t),Vector2(1120,400),pose,{})
	draw_set_transform_matrix(Transform2D.IDENTITY)
	guard.position=Vector2(1103.+20.*recoil-13.*pull,742.-29.*recoil-15.*sin(PI*recoil))
	guard.rotation=.225*recoil-.05*pull
	guard.queue_redraw()
	sparks.queue_redraw()

func action_time()->float:
	var age:=elapsed-lead
	return age-clampf(age-HIT,0.,STOP)

func draw_guard():
	var t:=action_time()
	var force:=1.-smoothstep(HIT,HIT+.19,t) if t>=HIT else 0.
	enemy.draw_sentinel(guard,{"shell":10},Vector2(0,-290),1.51,idle_time(t),force,0.)

func draw_impact():
	var t:=action_time()
	if t>=HIT:burst(Vector2(1010,410),t-HIT,false)
	if t>=EXIT:burst(EXIT_POINT,t-EXIT,true)
	# Vapor and metal chips follow the direction of extraction.
	if t>1.13 and t<1.48:
		var a:=t-1.13
		for i in 21:
			var k:=fposmod(i*15.674,1.)
			var v:=Vector2(-270.-k*926.,sin(i*7.)*409.)
			var q:=Vector2(1085,421)+v*a+Vector2(0,a*a*1160.)
			sparks.ln(q,q-v*.023,Color(1.,.44,.15,.8*(1.-a/.35)),1.+k*3.)
	if t>=EXIT and t<1.48:
		# Dark shards cross the bright edge of the pressure cone.
		var age:=t-EXIT
		for i in 13:
			var k:=fposmod(6.48*i+.16,1.)
			var pos:=EXIT_POINT+Vector2(198.+442.*k,784.*sin(i*46.2))*age+Vector2(0.,980.*age*age)
			var d:=Vector2.from_angle(i*21.+age*(15.+k*12.))*(7.+13.*k)*(1.-smoothstep(.21,.67,age))
			if d.length()<1.:continue
			var v:=d.orthogonal()*.49
			sparks.draw_colored_polygon(PackedVector2Array([pos-d,pos+v,pos+d,pos-v*.7]),Color("331c24"))
			sparks.ln(pos-d,pos+v,Color("f8ac61"),1.7)
	if t>HIT and t<1.73:
		for i in 14:
			var k:=fposmod(i*19.572,1.)
			var a:float=t-HIT-.038*i
			if a<0.:continue
			var q:=Vector2(1150.+k*155.+a*60.,730.-a*(64.+102.*k))
			sparks.glow(q,32.+a*92.,Color(.49,.82,.93,.21*(1.-smoothstep(0.,.58,a))),.67)

func burst(p:Vector2,age:float,exit_side:bool):
	if age>.56:return
	var power:=1.-smoothstep(.01,.18,age)
	var dir:=1. if exit_side else -1.
	sparks.glow(p,174.*power,Color(1.,.17,.035,.68*power),.79)
	sparks.glow(p,108.*power,Color(1.,.86,.46,.93*power),.36)
	for j in 44:
		var k:=fposmod(13.733*j,1.)
		var theta:=sin(j*71.32)*1.22
		var v:=Vector2(dir*cos(theta),sin(theta))*(350.+970.*k)
		var u:=age+.016
		var pos:=p+v*u+Vector2(0,725.*u*u)
		var amp:=1.-smoothstep(.025,.2+.35*k,age)
		var color:=Color("ffd57e") if j%3 else Color("ff6647")
		var d:=(v+Vector2(0,1450.*u)).normalized()
		var width:=(1.7+3.4*k)*amp
		if width<.62:continue
		var reach:=2.+(7.+111.*power)*k
		sparks.draw_colored_polygon(PackedVector2Array([pos-d*reach,pos+d.orthogonal()*width,pos+d*width*2.,pos-d.orthogonal()*width]),Color(color,amp))
		if j%2==0:sparks.glow(pos,width*5.,Color(1.,.3,.02,.6*amp))
	if power>.01:
		sparks.draw_set_transform(p,-.08,Vector2(.27,1.))
		sparks.arc(Vector2.ZERO,47.+142.*(1.-power),-.7,4.5,Color(1.,.84,.53,power),7.*power)
		sparks.draw_set_transform_matrix(Transform2D.IDENTITY)
