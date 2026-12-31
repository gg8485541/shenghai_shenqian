extends RefCounted
# Short-lived familiars. No timers, damage, extra targets or simulation RNG.
const Paint=preload("res://weapon_finish.gd")
const Parts=preload("res://part_vfx.gd")
const Brush=preload("res://combat_brush.gd")
const FILE="res://art/vfx/storm_raven.png"
const WINGS=[0,1,2,3,2,1]
# Open beak in each cell of the 1280 square sheet.
const MOUTHS=[Vector2(556,418),Vector2(545,418),Vector2(556,210),Vector2(545,210)]
const VIOLET=Color("b588ff")
const ICE=Color("7af3ff")
const LIFE=.42
static var atlas:Texture2D

static func applies(m:Dictionary)->bool:
	return m.get("weapon","")=="volley" and not m.has("evolution") and (not m.has("mastery") or m.get("shape","")=="raven")

static func perch(to:Vector2,k:int)->Vector2:
	var offset:Vector2=[Vector2(-172,-104),Vector2(-154,-16),Vector2(-130,-128)][posmod(k,3)]
	return Vector2(to.x+offset.x,maxf(274.,to.y+offset.y))

static func bird(c,mouth:Vector2,angle:float,beat:float,size:float,alpha:float,light:float,hue:=VIOLET,reverse:=false):
	if size<.01 or alpha<.01:return
	if atlas==null:
		var img:=Image.new()
		if img.load_png_from_buffer(FileAccess.get_file_as_bytes(FILE))!=OK:
			push_error("Cannot load storm raven sheet")
			return
		img.fix_alpha_edges()
		img.generate_mipmaps()
		atlas=ImageTexture.create_from_image(img)
	var frame:int=WINGS[posmod(floori(beat*26.),WINGS.size())]
	var unit:=size/550.
	var cell:=atlas.get_size()*.5
	var src:=Rect2(Vector2(frame%2,frame/2)*cell,cell)
	var eye:=mouth+Vector2(45. if reverse else -45.,-20.).rotated(angle)*unit
	c.glow(mouth-Vector2.from_angle(angle)*size*.44,size*.76,Color(hue,.42*alpha*light))
	c.draw_set_transform(mouth,angle,Vector2(-unit if reverse else unit,unit))
	c.draw_texture_rect_region(atlas,Rect2(-MOUTHS[frame],Vector2.ONE*640.),src,Color(1.34,1.32,1.48,alpha) if hue==VIOLET else Color(hue.r*3.4,hue.g*2.65,hue.b*1.92,alpha))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	c.glow(eye,11.,Color(ICE,.86*light*alpha))

static func approach(c,origin:Vector2,to:Vector2,k:int,t:float,duration:float,gain:float):
	var goal:=perch(to,k)
	var u:=1.-pow(1.-t,1.64)
	var lift:float=[-76.,36.,-96.][posmod(k,3)]
	var p:=origin.lerp(goal,u)+Vector2(0.,lift*sin(PI*u))
	var face:float=goal.angle_to_point(to)
	var a:=lerp_angle((goal-origin+Vector2(0.,lift*PI*cos(PI*u))).angle(),face,smoothstep(.48,1.,t))
	var span:=smoothstep(0.,.32,t)
	var wake:float=gain*(1.-smoothstep(.18,.84,t))
	Paint.paint(c,Paint.MIST,origin,t,Vector2.ONE*(70.+85.*t),VIOLET,wake)
	if t>.1:
		var tail:=p-Vector2.from_angle(a)*span*106.
		Paint.paint(c,Paint.MIST,tail,-t,Vector2(120.,73.),VIOLET,wake*.72)
	bird(c,p,a,(t-1.)*duration+k*.05,125.*(.24+.76*span),1.,gain)
	c.glow(p,23.,Color(ICE,gain*smoothstep(.60,1.,t)*.84))

static func strike(c,motion,to:Vector2,k:int,age:float,gain:float,detail:bool):
	var u:=clampf(age/LIFE,0.,1.)
	var fade:=1.-smoothstep(.51,1.,u)
	var flee:=smoothstep(.4,1.,u)
	var goal:=perch(to,k)
	var mouth:=goal+Vector2(-13.*sin(PI*minf(u*3.,1.))+40.*flee,-104.*flee-6.*sin(u*TAU))
	var angle:=mouth.angle_to_point(to)
	var axis:=to-mouth
	var energy:float=(1.-smoothstep(.22,.54,u))*gain
	var beat:=age+k*.05
	bird(c,mouth,lerp_angle(angle,-.77,flee),beat,125.-34.*flee,fade,gain)
	if energy>.01:
		var tint:=ICE.lerp(VIOLET,.37+.25*sin(beat*44.))
		Parts._blit_vfx(c,Transform2D.IDENTITY,"arc_bolt",mouth.lerp(to,.5),angle,axis.length()*1.14,88.,Vector2(.5,.5),Color(tint,.86*energy))
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		motion.bolt(c,mouth,to,age,energy,1.06,float(k)+2.37,detail,tint)
		c.glow(mouth,33.,Color(ICE,.84*energy))
		Paint.paint(c,Paint.RAYS,mouth,angle,Vector2(70.,58.),Color.WHITE,energy)
		c.glow(to,72.,Color(tint,.73*energy))
		Paint.paint(c,Paint.RAYS,to,angle+u,Vector2.ONE*(126.+185.*u),Color.WHITE,energy)
	Paint.paint(c,Paint.FILM,to,u*2.,Vector2.ONE*(54.+160.*u),VIOLET,gain*fade*.76)
	if detail:
		Brush.fragment(c,"sparks",to,angle+PI,105.+70.*u,Color(ICE,fade*gain))
	Paint.paint(c,Paint.MIST,mouth-Vector2(52.,0.),beat,Vector2.ONE*(108.+50.*u),VIOLET,gain*fade*flee)
