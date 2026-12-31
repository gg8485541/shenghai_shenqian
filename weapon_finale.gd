extends RefCounted
# One short, clock-driven silhouette per awakened cast. No simulated projectiles.
const Paint=preload("res://weapon_finish.gd")
const Brush=preload("res://combat_brush.gd")
const Art=preload("res://weapon_art.gd")
const Raven=preload("res://storm_raven.gd")
const Trio=preload("res://trio_ink.gd")
const DUR={"swords":105,"seasons":108,"hunt":91,"gun":89,"cleaver":72,"volley":111,"venom":126,"aegis":135}
const GOLD=Color("ffcd72")
const ICE=Color("70eaff")
const FIRE=Color("ff7431")
const ROSE=Color("ff3365")
const MINT=Color("70ffdc")
const SPORE=Color("b6fe57")
const HUES={"blood":ROSE,"rot":SPORE,"arc":ICE,"":Raven.VIOLET}
var casts:Array=[]

func add(sim,a:Dictionary):
	var id:String=a.snapshot.weapon
	var j:int=-1 if id=="aegis" else a.main
	var hues:=[]
	if id=="volley":
		for b in sim.mastery.traits.flock:
			if sim.mastery.traits.valid(sim,b) and b.role!="":hues.append(HUES[b.role])
	casts.append({"slot":a.slot,"snapshot":a.snapshot,"target":j,"unit":sim.targets[j] if j>=0 else null,
		"id":id,"born":sim.clock,"duration":DUR[id],"hues":hues,"b":a.branch=="b"})

func live(sim,e:Dictionary)->bool:
	return sim.clock-e.born<e.duration and sim.mastery.traits.valid(sim,e) and sim.mastery.traits.attached(sim,e)

func step(sim):
	for k in range(casts.size()-1,-1,-1):
		if not live(sim,casts[k]):casts.remove_at(k)

static func vortex(c,src:Vector2,p:Vector2,t:float,a:float,rich:bool):
	var u:=smoothstep(.04,.78,t)
	var at:=src.lerp(p,u)-Vector2(0.,37.+49.*sin(u*PI))
	var size:=(.26+.74*smoothstep(0.,.27,t))*(1.-.55*smoothstep(.77,1.,t))
	var count:=96 if rich else 38
	for layer in 2:
		for k in count:
			var h:=fposmod(float(k)*.618034+t*.84,1.)
			var angle:=k*1.746+t*17.+h*5.5
			var front:=sin(angle)>0
			if front!=(layer==1):continue
			var r:=(28.+129.*pow(h,1.4))*size
			var q:=at+Vector2(cos(angle)*r+sin(h*4.+t*6.)*18.,size*(144.-337.*h)+sin(angle)*r*.28)
			var tilt:=Vector2(-sin(angle),.28*cos(angle)-.26).angle()
			var hue:=ICE if k%2==0 else FIRE
			var fade:=a*(1. if front else .53)*smoothstep(0.,.1,h)
			if rich and k%3==0:Paint.paint(c,Paint.TRAIL,q,tilt,Vector2(112.,13.)*size,hue,fade)
			Art.sprite(c,"ice" if k%2==0 else "fire",q,tilt,(55.+h*32.)*size,Color(1.,1.,1.,fade))
		if layer==0:
			for k in 4:
				var h:=(k+.5)/4.
				var q:=at+Vector2(0.,size*(144.-337.*h))
				Paint.paint(c,Paint.FILM,q,0.,Vector2(89.+259.*h*h,48.+55.*h)*size,ICE if k%2==0 else FIRE,a*.68)
			Paint.paint(c,Paint.MIST,at,t,Vector2(160.,351.)*size,ICE,a*.65)
			Paint.paint(c,Paint.FILM,at+Vector2(0.,135.*size),0.,Vector2(203.,52.)*size,FIRE,a)

static func cage(c,p:Vector2,t:float,a:float,rich:bool):
	var radius:=177.*smoothstep(0.,.24,t)*(1.-.41*smoothstep(.78,1.,t))
	if radius<2.:return
	var mid:=p-Vector2(0.,16.)
	c.draw_circle(mid,radius,Color(MINT,a*.085))
	c.draw_arc(mid,radius,0.,TAU,80,Color(MINT,a*.79),2.5,true)
	Paint.paint(c,Paint.FILM,mid,t*.6,Vector2.ONE*radius*2.29,MINT,a*.94)
	for k in (4 if rich else 2):
		var ang:=t*2.1+k*PI*.5
		var q:=mid+Vector2.from_angle(ang)*radius
		Trio.gem(c,q,11.,GOLD,a)
	for k in (9 if rich else 4):
		var v:=fposmod(t*2.3+k*.317,1.)
		var ang:=k*2.4+t*.62
		var axis:=Vector2.from_angle(ang)
		var tip:=mid+axis*radius*(1.76*v-.82)+axis.orthogonal()*radius*.23*sin(k*4.)
		var length:=minf(101.,v*radius*1.66)
		if length<6.:continue
		Paint.paint(c,Paint.TRAIL,tip-axis*length*.6,ang,Vector2(length*1.5,17.),MINT,a)
		Trio.sword(c,tip,ang,length,GOLD,a*sin(PI*v),true)
	Paint.paint(c,Paint.SIGIL,mid+Vector2(0.,radius*.79),0.,Vector2(2.29,.55)*radius,GOLD,a)

static func flock(c,e:Dictionary,hero:Vector2,p:Vector2,t:float,a:float,rich:bool):
	var u:=smoothstep(.20,.83,t)
	var q:=hero.lerp(p,u)+Vector2(176.-u*60.,-146.-58.*sin(u*PI)+120.*u)
	var hues:Array=e.hues
	var col:Color=hues[0] if hues.size()>0 else Raven.VIOLET
	var scale:=smoothstep(.0,.29,t)
	if rich:
		for k in 10:
			var v:=fposmod(k*.618+t*.7,1.)
			var shade:Color=hues[k%hues.size()] if hues.size()>0 else col
			var pos:=q+Vector2(-284.+v*270.,sin(k*7.+t*6.)*(115.-69.*v))
			Raven.bird(c,pos,.24,t+k*.14,68.+29.*v,a*.77,a,shade)
	Raven.bird(c,q,.15+.46*u,t*.59,320.*scale,a,a,col)
	Brush.fragment(c,"smoke",q-Vector2(122.,0.),t,184.*scale,Color(col,a*.51))

func draw(c,sim,hero:Vector2,g:float,detail:bool):
	for e in casts:
		if not live(sim,e):continue
		var t:=clampf(float(sim.clock-e.born)/e.duration,0.,1.)
		var a:=g*smoothstep(0.,.1,t)*(1.-smoothstep(.71,1.,t))
		var rich:=detail and casts.size()==1
		var p:Vector2=hero if e.target<0 else c.point(e.target)
		var u:=smoothstep(.05,.53,t)
		match e.id:
			"seasons":vortex(c,hero+Vector2(123.,0.),p,t,a,rich)
			"swords":cage(c,p,t,a,rich)
			"volley":flock(c,e,hero,p,t,a,rich)
			"hunt":
				var q:=p-Vector2(65.,141.)
				var r:=109.*smoothstep(0.,.35,t)
				c.glow(q,r*1.8,Color(ROSE,.8*a))
				c.draw_circle(q,r,Color("891336",.76*a))
				c.draw_circle(q+Vector2(-.68+.92*t,-.22)*r,r*.91,Color("190e20",a*.62))
				Paint.paint(c,Paint.SIGIL,q,-t,Vector2.ONE*r*1.97,ROSE,a)
				Paint.paint(c,Paint.FILM,q,t,Vector2.ONE*r*2.34,ROSE,a)
				for k in 5:
					var angle:=k*TAU/5.+t*3.
					var tip:=q+Vector2.from_angle(angle)*r*1.08
					Art.sprite(c,"rose",tip,angle+PI*.5,103.,Color(1.,1.,1.,a))
			"gun":
				for k in 8:
					var ang:=k*PI/4.+t*2.
					var n:=Vector2.from_angle(ang)
					var r:=141.-54.*u+13.*sin(t*31.+k)
					var q:=p+n*r
					Art.sprite(c,"ember",q,ang+PI,69.,Color(1.,.85,.55,a))
					c.draw_arc(p,r-18.,ang-.21,ang+.21,12,Color(GOLD,a),3.,true)
					if rich:Brush.fragment(c,"sparks",q,ang,84.,Color(FIRE,a))
			"cleaver":
				for sign_y in [-1.,1.]:
					var angle:float=sign_y*(1.26-2.03*smoothstep(.15,.68,t))
					var pivot:=p-Vector2(214.,0.)
					Art.sprite(c,"cleaver",pivot+Vector2.from_angle(angle)*177.,angle,398.,Color(1.,.72,.51,a))
					Paint.paint(c,Paint.EDGE,pivot+Vector2(159.,0.),angle,Vector2.ONE*428.,FIRE,a)
			"venom":
				for k in (9 if rich else 5):
					var ang:=k*2.4+t*1.6
					var q:=p+Vector2.from_angle(ang)*(68.+84.*sin(t*PI))*u
					Brush.fragment(c,"spores",q,ang,109.,Color(SPORE,a))
					Trio.gem(c,q,17.+7.*sin(k+t*8.),SPORE,a)
					if rich:Brush.ribbon(c,p,q,40.,6.,SPORE,a*.79,12)
			"aegis":
				for side in [-1.,1.]:
					for k in (7 if rich else 4):
						var dir:=Vector2(side*(1.+k*.14),-1.22+k*.23).normalized()
						var tip:=hero+dir*u*(202.+49.*sin(.51*k))
						Trio.sword(c,tip,dir.angle(),maxf(1.,tip.distance_to(hero)-61.),GOLD,a,true,t)
				Paint.paint(c,Paint.SIGIL,hero-Vector2(0.,183.),0.,Vector2(363.,83.),GOLD,a)

