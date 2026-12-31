extends RefCounted
const Trio=preload("res://trio_ink.gd")
const Art=preload("res://weapon_art.gd")
const Paint=preload("res://weapon_finish.gd")
const Brush=preload("res://combat_brush.gd")
const SHAPES=["orbit","union","tempest","cross","solstice","stalk","reap","fang","blood_moon"]
const RUBY=Color("ff4473")
const ICE=Color("74e4ff")
const FIRE=Color("ff902e")

static func seat(hero:Vector2,slot:int)->Vector2:
	return hero+Vector2(66+slot*8,-113+([0,1,4].find(slot)-1)*32)

static func quiver(center:Vector2,k:int)->Vector2:
	return center+Vector2((k-2)*43,-68+11*(k-2)*(k-2))

static func reserve(c,state:Dictionary,now:int,hero:Vector2,slot:int,g:float):
	var age:int=now-state.born
	var count:int=5 if state.burst else state.count
	var center:=seat(hero,slot)
	for j in count:
		if state.burst and (age>=35+j*5 or (state.snapshot.weapon_level>=15 and age>=35)):continue
		var born:=smoothstep(0.,16.,age) if j==count-1 else 1.
		var p:=quiver(center,j)+Vector2(0.,4.*sin(now*.07+j)+48.*(1.-born))
		var rot:=(j-2)*.19+PI*.5
		if state.burst:
			var f:=smoothstep(9.,35.,age)
			rot=lerp_angle(rot,0.,f)
			if state.snapshot.weapon_level>=15:
				p=p.lerp(center,f)
				born*=1.-f
		c.glow(p,45.,Color(RUBY,.6*g*born))
		Art.sprite(c,"hunt",p,rot,92.,Color(1.,1.,1.,born*(.58+.42*g)))

static func rain(c,m:Dictionary,dst:Vector2,now:int,g:float,rich:bool):
	var a:Dictionary=m.mastery
	var k:int=m.index
	var frost:bool=k%2==0
	var sacred:bool=m.weapon=="swords"
	var col:Color=(Trio.GOLD if a.awake else Trio.JADE) if sacred else (ICE if frost else FIRE)
	var age:float=now-a.start
	var t:=clampf(float(now-m.start)/(32. if sacred else 38.),0.,1.)
	var angle:=1.21 if sacred else (1.05 if frost else 2.08)
	var top:=Vector2(clampf(dst.x-(dst.y-267.)/tan(angle)+(k%5-2)*79.,550.,1480.),266.+28.*(k%3))
	var rise:=smoothstep(0.,13.,age)
	var drop:=smoothstep(.29,1.,t)
	var p:=top.lerp(dst,drop)
	var axis:=top.direction_to(dst)
	var len_px:float=(177. if a.awake else 131.)*(.8+.2*g)
	if m.final_shot:
		var crown:=Vector2(clampf(dst.x-55.,630.,1180.),222.)
		rise*=1.-smoothstep(.36,.98,t)
		Paint.paint(c,Paint.SIGIL,crown,0.,Vector2(700.,132.)*rise,col,g*.85)
		Paint.paint(c,Paint.FILM,crown,0.,Vector2(740.,93.)*rise,col,g*.63)
	var spawn:=rise*(.67+.33*g)
	if a.awake and rich:
		# Echoes disappear above the target. Only the scheduled blade lands.
		for j in [-2,-1,1,2]:
			var ripple:=fposmod(age*.022+.18*j+.137*k,1.)
			var q:=p+Vector2(j*62.,-62.)+axis*(ripple*127.-48.)
			var alpha:=spawn*.76*(1.-smoothstep(.36,.91,drop))*sin(PI*ripple)
			Art.sprite(c,"mint" if sacred else ("ice" if frost else "fire"),q,axis.angle(),107.,Color(col.lightened(.45),alpha))
	if drop>0.:Paint.wake(c,p-axis*164.,p,31.,col,t,g)
	if sacred:
		Trio.sword(c,p,axis.angle(),len_px,col,spawn,a.awake,t)
	else:
		Art.sprite(c,"ice" if frost else "fire",p-axis*len_px*.43,axis.angle(),len_px,Color(1.,1.,1.,spawn))
		if rich:Brush.fragment(c,"ice" if frost else "flame",p-axis*len_px*.8,angle-PI*.5,79.,Color(col,g*rise))

static func draw(c,m:Dictionary,hero:Vector2,slot:int,dst:Vector2,now:int,end:int,g:float,rich:bool):
	var a:Dictionary=m.mastery
	var k:int=m.index
	var center:=seat(hero,slot)
	if m.shape in ["tempest","orbit"]:
		rain(c,m,dst,now,g,rich)
		return
	if now<m.start:return
	var t:=clampf(float(now-m.start)/(end-m.start),0.,1.)
	var size:=.73+.27*g
	var alpha:=.56+.44*g
	if m.shape=="union":
		var root:=center+Vector2(170.,0.)
		var rot:=root.angle_to_point(dst)
		var f:=smoothstep(.04,.54,t)
		var n:=5 if a.extra else 3
		var col:=Trio.GOLD if a.awake else Trio.JADE
		Paint.paint(c,Paint.SIGIL,root,t*2.,Vector2.ONE*(275.+90.*f),col,g*(1.-t))
		for j in n:
			var ang:=TAU*j/n+t*2.
			Trio.sword(c,root+Vector2.from_angle(ang)*127.*(1.-f),lerp_angle(ang+PI,rot,f),112.,col,alpha*(1.-f*f))
		var u:=pow(smoothstep(.52,1.,t),2.)
		var tip:Vector2=root.lerp(dst,u)+Vector2.from_angle(rot)*173.*(1.-u)
		var extent:float=(465. if a.awake else 323.)*size*f
		Paint.wake(c,tip-Vector2.from_angle(rot)*extent*1.2,tip,68.,col,t,g*f)
		Trio.sword(c,tip,rot,extent,col,alpha*f,a.awake,t)
		return
	var origin:=center
	var col:=RUBY
	var key:="hunt"
	var length:=125.
	var lift:=-94.
	if m.shape in ["cross","solstice"]:
		var frost:bool=m.element%2==0
		col=ICE if frost else FIRE
		key="ice" if frost else "fire"
		var sign_y:float=-1. if frost else 1.
		origin=Vector2(dst.x-332.,dst.y+sign_y*136.)
		lift=sign_y*39.
		if k==2:
			origin=dst+Vector2(-453.,0.)
			lift=0.
		length=199.
		if m.shape=="solstice":
			origin=Vector2(center.x+72.,dst.y+sign_y*55.)
			length=312.
			lift=sign_y*35.
			Paint.paint(c,Paint.EDGE,origin.lerp(dst,t),0.,Vector2(308.,345.),col,g)
	elif m.shape=="fang":
		origin=quiver(center,k-1)
		lift=(k-3)*39.
		length=100.
	elif m.shape in ["reap","blood_moon"]:
		var radius:=238. if a.awake else 149.
		var moon:=dst+Vector2(-143.,-144.)
		Paint.paint(c,Paint.FILM,moon,t,Vector2.ONE*radius,RUBY,g*(1.-t))
		Paint.paint(c,Paint.EDGE,moon,2.*t,Vector2.ONE*radius*1.18,RUBY,g)
		origin=moon if m.shape=="reap" else center
		length=337. if a.awake else 207.
		lift=-30.
	var travel:=smoothstep(.08,1.,t)
	var p:=origin.lerp(dst,travel)+Vector2(0.,lift*sin(PI*travel))
	var dir:=(dst-origin+Vector2(0.,lift*PI*cos(PI*travel))).normalized()
	var span:=length*size*smoothstep(0.,.24,t)
	Paint.wake(c,p-dir*span*1.34,p,span*.21,col,t,g)
	c.glow(p-dir*span*.5,span*.52,Color(col,.6*g))
	Art.sprite(c,key,p-dir*span*.44,dir.angle(),span,Color(1.,1.,1.,alpha))
