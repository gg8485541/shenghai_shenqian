extends RefCounted
# Timed weapons: previews are drawn from live flights, contacts from resolved hits only.
const Paint=preload("res://weapon_finish.gd")
const Art=preload("res://weapon_art.gd")
const Brush=preload("res://combat_brush.gd")
const FILE="res://art/vfx/ritual_cast.png"
const CELLS=[Rect2(5,1,612,535),Rect2(644,5,607,527),Rect2(12,545,600,708),Rect2(771,541,337,705)]
const Blades=preload("res://blade_cast.gd")
const IDS=["disc","sun","split","frost","evo_singularity"]
const FIRE=Color("ff9031")
const ICE=Color("69dfff")
const VOID_COL=Color("ba7bff")
const STEEL=Color("ffba54")
const THROW=8
const PUSH=12
static var atlas:Texture2D

static func applies(m:Dictionary)->bool:
	return (m.get("weapon","") in IDS or m.get("weapon","") in Blades.IDS) and not m.has("mastery") and not m.has("evolution")

static func stamp(c,cell:int,at:Vector2,rot:float,dims:Vector2,alpha:float,pivot:=Vector2(.5,.5),tint:=Color.WHITE):
	if alpha<.01 or dims.x<1. or dims.y<1.:return
	if atlas==null:
		var img:=Image.new()
		if img.load_png_from_buffer(FileAccess.get_file_as_bytes(FILE))!=OK:
			push_error("Missing ritual sprites")
			return
		img.fix_alpha_edges()
		img.generate_mipmaps()
		atlas=ImageTexture.create_from_image(img)
	c.draw_set_transform(at,rot,Vector2.ONE)
	c.draw_texture_rect_region(atlas,Rect2(-dims*pivot,dims),CELLS[cell],Color(tint,clampf(alpha,0.,1.)))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

static func gain(f:Dictionary,opts:Dictionary)->float:
	var g:=maxf(.45,float(f.get("vfx_gain",1.)))
	return g*(.38 if opts.get("warning",false) or not opts.get("flash_on",true) else 1.)

static func disc_pos(start:Vector2,end:Vector2,t:float,wave:int)->Vector2:
	if wave==0:return start.lerp(end,t)+Vector2(0.,-86.*sin(PI*t))
	# Loop out past the first enemy, even when both hits resolve on the same dummy.
	var radius:=clampf((1530.-maxf(start.x,end.x))*.5,0.,106.)
	return start.lerp(end,t)+Vector2(radius*(1.-cos(TAU*t)),-78.*sin(TAU*t))

static func wheel(c,p:Vector2,angle:float,size:float,g:float):
	c.glow(p,size*.77,Color(FIRE,.37*g))
	for side in [0.,PI]:
		Paint.paint(c,Paint.EDGE,p,angle*.55+side,Vector2.ONE*size*1.4,STEEL,.95*g)
	Art.sprite(c,"disc",p,angle,size)
	Paint.paint(c,Paint.FILM,p,angle*.7,Vector2.ONE*size*.86,FIRE,.59*g)

static func retrieve(c,from:Vector2,hand:Vector2,t:float,g:float):
	var p:=from.lerp(hand,t)+Vector2(0.,66.*sin(t*PI))
	var tail:=p+Vector2.RIGHT*minf(110.,p.distance_to(from))
	Paint.wake(c,tail,p,14.,STEEL,t,g*.71)
	wheel(c,p,21.7+t*7.,lerpf(106.,75.,t),g)

static func well(c,at:Vector2,size:float,phase:float,g:float,detail:bool):
	c.glow(at,size*.69,Color(VOID_COL,.38*g))
	if detail:
		for j in 7:
			var u:=fposmod(phase*1.25+j*.377,1.)
			var a:=j*2.4+phase*4.+u*1.4
			var chip:=at+Vector2.from_angle(a)*size*(.86-.68*u)*Vector2(1.,.76)
			Brush.fragment(c,"metal",chip,a,24.+19.*u,Color(VOID_COL,g*sin(u*PI)))
	stamp(c,1,at,phase*1.25-.6,Vector2.ONE*size,minf(1.,.40+g))

static func floor_at(to:Vector2)->Vector2:
	return Vector2(to.x,minf(652.,to.y+154.))

static func blade(c,tip:Vector2,k:int,height:float,alpha:float):
	var sign_x:=1. if k%2==0 else -1.
	var tint:=Color(1.,1.5,1.68) if k%2==0 else Color(1.85,1.19,.65)
	c.glow(tip-Vector2(0.,height*.48),height*.35,Color(ICE if k%2==0 else STEEL,alpha*.38),1.64)
	stamp(c,3,tip,-.15*sign_x,Vector2(.48,1.)*height,alpha,Vector2(.5,.995),tint)
	c.glow(tip,30.,Color(tint,alpha*.7))

static func flight(c,id:String,k:int,origin:Vector2,to:Vector2,t:float,elapsed:int,g:float,detail:bool):
	var s:=.76+.24*g
	if id in Blades.IDS:
		Blades.flight(c,id,k,origin,to,t,g,detail)
		return
	match id:
		"sun":
			var wind:=smoothstep(0.,PUSH,elapsed)
			var p:=origin.lerp(to,t)+Vector2(69.*wind*(1.-t),-25.*sin(t*PI))
			var size:=s*(20.+100.*wind+54.*sin(t*PI))
			if t>0.:
				var dist:=minf(162.,p.distance_to(origin)*.65)
				var axis:=origin.angle_to_point(to)
				for j in (5 if detail else 2):
					var lag:=fposmod(t*2.6+j*.38,1.)
					var tail:=p+Vector2(-dist*(.36+.64*lag),sin(j*4.+t*9.)*size*.2).rotated(axis)
					Brush.fragment(c,"flame",tail,axis-PI*.5+.28*sin(j+t*8.),size*(1.-.58*lag),Color(1.,.9,.62,g*(1.-lag)))
				if detail:Brush.fragment(c,"sparks",p-Vector2.from_angle(axis)*dist*.8,axis+PI,size,Color(FIRE,g*.85))
			c.glow(p,size*.96,Color(FIRE,.67*g))
			stamp(c,0,p,elapsed*.085,Vector2.ONE*size,.48+.52*g)
		"evo_singularity":
			well(c,to,238.*s*smoothstep(.02,.85,t),t,g,detail)
		"frost":
			var floor_p:=floor_at(to)
			var charge:=smoothstep(0.,.62,t)
			Paint.paint(c,Paint.SIGIL,floor_p,0.,Vector2(218.,52.)*charge,ICE,.88*g)
			Brush.fragment(c,"steam",floor_p-Vector2(0.,22.),t*.28,115.*charge,Color(ICE,charge*g*.76))
			stamp(c,2,floor_p,0.,Vector2(130.,50.)*smoothstep(.52,1.,t),g,Vector2(.5,.98))
		"split":
			var sign_x:=1. if k%2==0 else -1.
			var rise:=smoothstep(.0,.28,t)
			var drop:=pow(smoothstep(.38,1.,t),2.)
			var start:=Vector2(to.x-sign_x*48.,maxf(302.,to.y-192.))
			var tip:=start.lerp(to,drop)
			var height:=minf(210.,tip.y-140.)*s
			var col:=ICE if k%2==0 else STEEL
			Paint.paint(c,Paint.FILM,start-Vector2(0.,height*.62),0.,Vector2(168.,46.)*rise,col,g*(1.-drop))
			blade(c,tip,k,height*rise,rise*(.48+.52*g))
		"disc":
			var p:=disc_pos(origin,to,t,k)
			var prev:=disc_pos(origin,to,maxf(0.,t-.16),k)
			Paint.wake(c,prev,p,18.,STEEL,t,g)
			wheel(c,p,elapsed*.35,78.+28.*smoothstep(0.,.32,t),g)

static func contact(c,m:Dictionary,p:Vector2,u:float,g:float,detail:bool):
	if m.get("awake",false) and m.has("sword_shape"):
		var hue:=Blades.tint(m.weapon,m.wave)
		Paint.paint(c,Paint.EDGE,p,u*3.,Vector2.ONE*(180.+190.*u),hue,g*(1.-u))
	if m.weapon in Blades.IDS:
		Blades.contact(c,m.weapon,m.wave,p,u,g,detail)
		return
	var fade:=1.-smoothstep(.34,1.,u)
	var peak:float=(1.-smoothstep(.0,.53,u))*g
	var spread:=1.-pow(1.-u,3.)
	var s:=.76+.24*g
	match m.weapon:
		"sun":
			c.glow(p,146.,Color(FIRE,.88*peak))
			Paint.paint(c,Paint.FILM,p,2.*u,Vector2.ONE*(98.+186.*spread),Color("ffdb71"),peak)
			stamp(c,0,p,2.55+u,Vector2.ONE*s*(120.+125.*spread),peak)
			for j in 5:
				var a:=TAU*j/5.+.63
				var fire:=p+Vector2.from_angle(a)*spread*84.
				Brush.fragment(c,"flame",fire,a+PI*.5,105.*s,Color(1.,.82,.6,g*fade))
			Paint.paint(c,Paint.RAYS,p,u,Vector2.ONE*235.,Color("fff4c2"),peak)
			if detail:Brush.fragment(c,"sparks",p,-1.,228.,Color(FIRE,g*fade))
		"evo_singularity":
			var collapse:=smoothstep(.08,.65,u)
			if collapse<1.:well(c,p,238.*s*(1.-collapse),1.+u,g,detail)
			var flash:=smoothstep(.33,.58,u)*fade*g
			Paint.paint(c,Paint.RAYS,p,u,Vector2(296.,104.),Color("ffcff6"),flash)
			c.glow(p,74.,Color(VOID_COL,flash))
		"frost":
			var floor_p:=floor_at(p)
			var rise:=1.-pow(1.-minf(1.,u*3.4),3.)
			var dims:=Vector2(130.+86.*rise,50.+220.*rise)*s
			stamp(c,2,floor_p,0.,dims,fade*(.33+.67*g),Vector2(.5,.98))
			Paint.paint(c,Paint.MIST,floor_p-Vector2(0.,30.),0.,Vector2(320.,118.),ICE,fade*g)
			if detail:Brush.fragment(c,"ice",floor_p-Vector2(0.,180.*spread),u,220.,Color(ICE,g*fade))
		"split":
			var col:=ICE if m.wave%2==0 else STEEL
			blade(c,p+Vector2(0.,spread*65.),m.wave,210.*s,fade*(.46+.54*g))
			Paint.paint(c,Paint.FILM,p,0.,Vector2(220.,56.)*spread,col,fade*g)
			Paint.paint(c,Paint.RAYS,p,u,Vector2.ONE*182.,col,peak)
			if detail:Brush.fragment(c,"sparks",p,-1.5,156.,Color(col,fade*g))
		"disc":
			Paint.paint(c,Paint.EDGE,p,PI*m.wave+u*3.,Vector2.ONE*(116.+82.*spread),STEEL,peak)
			if detail:Brush.fragment(c,"sparks",p,PI*m.wave,146.,Color(STEEL,fade*g))
