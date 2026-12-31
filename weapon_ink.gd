extends RefCounted
# Rendering only. Do not retain the simulation plan or roll the combat RNG.
const Art=preload("res://weapon_art.gd")
const B=preload("res://combat_brush.gd")
const Finish=preload("res://weapon_finish.gd")
const Trio=preload("res://trio_ink.gd")
const IDS=["gun","cleaver","volley","venom","swords","aegis"]
const GOLD=Color("ffc354")
const PEARL=Color("fff8d5")
const VIOLET=Color("b88bff")
const JADE=Color("4ce7cf")
const HOT=Color("ff702b")

static func signature(m:Dictionary,fx:Dictionary)->Dictionary:
	var a:Dictionary=m.get("mastery",{})
	var awake:bool=a.get("awake",false)
	var picks=fx.get("weapon_picks",{})
	var rank:=15 if awake else (10 if not a.is_empty() else 0)
	if rank==0 and picks is Dictionary:
		for level in [3,5]:
			if fx.get("weapon_level",0)>=level and picks.get(str(level),"") in ["a","b"]:rank=level
	var shape:String=m.get("shape",m.weapon)
	var last:bool=m.get("final_shot",false)
	var heavy:bool=shape in ["chop","raven"] or (m.weapon=="gun" and a.get("branch","")=="b") or (shape=="hunter" and awake and last)
	return {"id":m.weapon,"shape":shape,"rank":rank,"k":int(m.get("index",0)),"heavy":heavy,
		"last":last,"feathers":a.get("extra",0)>0,"accent":awake and (last or heavy or int(m.get("index",0))==0)}

static func tint(s:Dictionary)->Color:
	if s.rank==0:return Color("dcbb8f")
	if s.id=="cleaver":return GOLD if s.rank==15 else JADE
	if s.id=="volley":return GOLD if s.heavy else VIOLET
	return GOLD if s.rank==15 else HOT

static func arc(c,p:Vector2,r:float,rot:float,width:float,col:Color,a:float,span:=1.28):
	for i in 3:
		B.sweep_crescent(c,p,r,rot-span,rot+span,width*[1.22,1.0,0.32][i],Color([B.dark_edge_for(col),col,B.core_for(col)][i],a),0.58)

static func wing(c,p:Vector2,axis:Vector2,size:float,flap:float,col:Color,a:float):
	var side:=axis.orthogonal()
	for direction in [-1.0,1.0]:
		var normal:Vector2=side*direction
		var wrist:=p+(normal*0.51+axis*(0.22+flap*0.22))*size
		var tip:=wrist+(normal*0.54-axis*(0.43-flap*0.24))*size
		B.ribbon(c,p-axis*size*0.18,wrist,direction*size*0.12,size*0.19,Color("25193e"),a,10,false)
		for k in 5:
			var f:=k/5.0
			var root:=wrist.lerp(p,f*0.91)
			var end:=tip.lerp(p-axis*size*0.52,f)+normal*size*0.05*sin(f*PI)
			B.shard(c,root,end,size*0.142,Color("211432",a))
			B.shard(c,root,end,size*0.092,Color(col.lerp(Color("482b74"),f),a))
		B.ribbon(c,p,wrist,direction*size*0.07,size*0.062,col,a,9)
		B.stroke3(c,wrist,tip,size*0.04,col,a)

static func flight(c,s:Dictionary,src:Vector2,dst:Vector2,t:float,compact:bool,flash:bool,debris:=true):
	if s.id in ["venom","swords","aegis"]:
		Trio.flight(c,s,src,dst,t,compact)
		return
	var col:=tint(s)
	var size:float=(0.66 if compact else 1.0)*(0.65 if s.rank==0 else (0.82 if s.rank<10 else 1.0))
	var alpha:=smoothstep(0.0,0.105,t)
	var angle:=(dst-src).angle()
	var axis:=Vector2.from_angle(angle)
	if s.id=="gun":
		if s.rank<10:src+=axis*minf(44.0,src.distance_to(dst)*0.18)
		var p:=src.lerp(dst,t)
		var side:=axis.orthogonal()
		var hot:bool=s.rank==15
		var length:=minf(src.distance_to(p),size*(240 if s.heavy else (190 if hot else 132)))
		var tail:=p-axis*length
		var width:=size*(12 if s.heavy else (7 if hot else 5))
		var flare:float=1.0-smoothstep(0.0,0.48,t)
		if flare>0 and flash and not compact:
			B.fragment(c,"flame",src+axis*28,angle+PI/2,84*size,Color(col,flare*0.75))
			B.stroke3(c,src,src+axis*72*size,11*size,col,flare)
		if s.rank>=10 and (s.k==0 or hot) and not compact:
			if debris:B.fragment(c,"steam",src+Vector2(18,-25*t),0.12,55,Color(col,0.3*sin(PI*t)))
			for j in 3:
				var turn:float=angle+j*TAU/3+t*1.4+s.k*0.5
				B.rim(c,src,26+t*9,turn,turn+1.16,4.5,col*Color(1,1,1,sin(PI*t)*0.8))
		if not compact:
			Finish.wake(c,tail,p,width*4.2,HOT,t,alpha)
			if hot and debris:
				for j in 3:
					var v:=fposmod(t*1.5+j*0.33,1)
					var chip:=p-axis*length*v+side*sin(6*s.k+j*2.4)*v*22
					B.shard(c,chip,chip-axis*24,2.3,Color(GOLD,alpha*sin(PI*v)))
		if s.heavy and not compact:
			for k in 3:
				var ring:=p-axis*minf(length*0.82,26.0+k*26)
				var r:float=(22+5*k)*size
				Finish.paint(c,Finish.FILM,ring,angle,Vector2(r*0.52,r*2.34),HOT,alpha*(0.94-k*0.2))
			B.stroke3(c,p-axis*minf(length,53),p,width*1.18,PEARL,alpha)
		B.stroke3(c,tail,p,width*0.81,col,alpha)
		B.shard(c,p-axis*minf(length,34),p+axis*7,width*0.83,Color(PEARL,alpha))
		if s.rank>=5 and not compact:
			for signum in [-1,1]:
				var offset:Vector2=side*signum*width
				B.shard(c,p-axis*12+offset,tail+offset*1.9,2.4,Color(HOT,alpha*0.83))
		if s.rank>=10:
			var span:=minf(length,(139. if s.heavy else 62.)*size)
			var body:=p-axis*span*.48
			if hot and s.heavy:
				Finish.paint(c,Finish.TRAIL,body,angle,Vector2(span*1.8,62.*size),GOLD,alpha*.87)
			Art.sprite(c,"bolt" if s.heavy else "ember",body,angle,span,Color(1.,.93,.78,alpha))
		if s.heavy or (hot and s.last):
			arc(c,p-axis*25,28*size,angle,5*size,GOLD,alpha,1.55)
			B.rim(c,p-axis*34,32*size,angle-1.1,angle+1.1,2.5,Color(PEARL,alpha))
		return
	if s.id=="cleaver":
		var back:bool=s.shape=="return"
		var wind:=smoothstep(0,0.48,t) if s.heavy else 0.0
		if s.heavy and t<0.65:
			var power:=wind*(1.0-smoothstep(0.48,0.65,t))
			arc(c,src,68-26*wind,-0.55,8*size,col,power)
			for j in 5:
				var ray:=Vector2.from_angle(-1.75+j*0.56)
				B.shard(c,src+ray*(114-57*wind),src+ray*24,3.5,Color(col,power))
		var u:=clampf((t-0.46)/0.54,0,1) if s.heavy else t
		if u<=0:return
		var begin:=dst+Vector2(142,-64) if back else src+Vector2(0,-68*wind)
		var lift:float=-171 if s.heavy else (56 if back else -58)
		var f:=u*(0.76+0.24*u)
		var p:=begin.lerp(dst,f)+Vector2(0,lift*sin(f*PI))
		angle=(dst-begin+Vector2(0,lift*PI*cos(PI*f))).angle()
		axis=Vector2.from_angle(angle)
		var r:float=(118 if s.heavy else (64 if back else 81))*size
		var center:=p-axis*r
		alpha=smoothstep(0,0.16,u)*(0.8 if back or s.k>0 else 1.0)
		var ghost:=maxf(0,f-(0.48 if s.heavy else 0.32))
		var past:=begin.lerp(dst,ghost)+Vector2(0,lift*sin(PI*ghost))
		B.ribbon(c,past,p,18 if s.heavy else 6,12*size,col,alpha*0.59,16)
		if not compact:
			Finish.paint(c,Finish.EDGE,center,angle,Vector2.ONE*r*2.56,col,alpha)
			Finish.paint(c,Finish.EDGE,center-axis*r*0.31,angle-0.17,Vector2.ONE*r*2.86,col,alpha*0.54)
			Finish.wake(c,past,p,44*size,col,u,alpha*0.8)
		if s.rank>=5 and not compact:
			B.rim(c,center,r*1.19,angle-1.22,angle+0.83,4,Color(col,alpha))
			B.rim(c,center,r*0.72,angle-0.84,angle+1.32,4.5,Color(col,alpha))
		if s.rank==15 and not compact:
			for j in 7:
				var n:=Vector2.from_angle(angle+(j-3)*0.31)
				B.stroke3(c,center+n*r*0.92,center+n*r*0.72-axis*(42+24*cos(j)),6,GOLD,alpha)
			arc(c,center,r*0.68,angle,6,JADE,alpha,1.03)
		arc(c,center,r,angle,(20 if s.heavy else 13)*size,col,alpha)
		if s.rank>=10:
			Finish.paint(c,Finish.EDGE,center,angle,Vector2.ONE*r*2.15,col,alpha*.92)
			if s.heavy:
				# The advancing edge follows the actual downswing.
				var tilt:=lerp_angle(-1.3,1.02,smoothstep(.0,.94,u))
				var span:float=r*(2.12 if s.rank==15 else 1.62)
				Art.sprite(c,"cleaver",p-Vector2.from_angle(tilt)*span*.43,tilt,span,Color(1.,.98,.84,alpha))
		return
	var rain:bool=s.shape in ["rain","raven"]
	var offset:=Vector2(-156+42*sin(s.k*2.1) if dst.y<400 else 146+72*sin(s.k*2.1),-minf(dst.y-196,345))
	var start:=dst+offset if rain else src
	var bow:float=0 if rain else -46+24*sin(s.k*2.3)
	var f:=t*(0.65+0.35*t) if rain else t
	var p:=start.lerp(dst,f)+Vector2(0,bow*sin(PI*f))
	axis=(dst-start+Vector2(0,bow*PI*cos(PI*f))).normalized()
	var length:=minf(start.distance_to(p)+12,size*(145 if s.heavy else 105))
	var tail:=p-axis*length
	if rain and s.k==0 and not compact:
		var gate:=src+Vector2(45,-t*105)
		B.ribbon(c,src,gate,22,6,VIOLET,sin(t*PI),14)
		if s.rank==15:wing(c,gate,Vector2.UP,75,sin(PI*t),VIOLET,sin(PI*t))
	if s.heavy or (s.rank>=10 and not compact):
		wing(c,p-axis*minf(40,length*0.55),axis,(78 if s.heavy else (32 if s.feathers else 24))*size,sin(TAU*t),col,alpha)
	if s.rank>=5 and not compact:
		Finish.wake(c,tail,p,33*size,VIOLET,t,alpha)
		B.ribbon(c,tail,p,7,9,Color("532290"),alpha*0.8,12,false)
		if s.heavy:
			for j in 4:
				var v:=fposmod(t+j*0.25,1.0)
				var q:=p-axis*length*v+axis.orthogonal()*sin(j*2.2+t*4)*v*58
				B.ribbon(c,q,q-axis*34,6,5,VIOLET,alpha*sin(v*PI),8)
	if s.rank>=10:
		var span:=minf(length,(128. if s.heavy else 91.)*size)
		Finish.wake(c,tail,p,18.*size,VIOLET,t,alpha)
		Art.sprite(c,"arrow",p-axis*span*.48,axis.angle(),span,Color(1.,.91,1.,alpha))
		return
	B.stroke3(c,tail,p,(9 if s.heavy else 5.8)*size,col,alpha)
	B.shard(c,p-axis*24,p+axis*7,8*size,Color(PEARL,alpha))
	for signum in [-1,1]:
		var edge:Vector2=axis.orthogonal()*signum*14*size
		B.shard(c,p-axis*22+edge,p,4,Color(col,alpha))
		B.shard(c,tail+edge,tail+axis*25,4,Color(col,alpha))

static func impact(c,s:Dictionary,src:Vector2,p:Vector2,u:float,compact:bool,debris:bool,flash:bool,strength:float):
	if s.id in ["venom","swords","aegis"]:
		Trio.impact(c,s,p,u,compact,debris,strength)
		return
	var col:=tint(s)
	var size:float=(0.66 if compact else 1.0)*(1.28 if s.accent else (1.0 if s.rank>=10 else (0.82 if s.rank>=5 else 0.63)))
	var alpha:=strength*(1.0-smoothstep(0.05,0.98,u))
	var hit:=strength*(1.0-smoothstep(0.0,0.36,u))
	var f:=1.0-pow(1-u,3.0)
	var angle:float=(p-src).angle()
	match s.shape:
		"chop":angle=1.03
		"return":angle=2.5
		"rain","raven":angle=0.68 if p.y<400 else 1.96
	var axis:=Vector2.from_angle(angle)
	var side:=axis.orthogonal()
	var r:=size*(22+f*65)
	var edge:=p-axis*r*0.3
	if flash and c.has_method("glow"):c.glow(p,52*size,Color(col,0.44*hit*hit))
	# Keep an ink cut and a directional shock edge even at minimum FX.
	B.stroke3(c,p-axis*(130*hit+14)*size,p+axis*41*size,9*size,col,hit)
	B.stroke3(c,p-side*36*size,p+side*32*size,5*size,PEARL,hit)
	arc(c,edge,r*0.84,angle,8*size,col,alpha,1.32)
	if s.id=="cleaver":
		var slash:=Vector2.from_angle(1.15 if s.heavy else (-0.64 if s.shape=="return" else 0.26))
		var dist:float=(125 if s.heavy else 97)*size
		B.ribbon(c,p-slash*dist,p+slash*dist,10,10*size,col,alpha)
		if s.rank>=10 and p.y>410 and not compact and s.k==0:
			var ground:=p+Vector2(0,clampf(677-p.y,0,91))
			for d in [-1,1]:
				var tip:=ground+Vector2(d*(40+96*f),-f*16)*size
				B.ribbon(c,ground,tip,d*9,4*size,col,alpha*0.79)
			if debris and not compact:B.fragment(c,"steam",ground,0,125*size,Color(col,0.58*alpha))
	elif s.id=="gun":
		if s.heavy or s.accent:
			B.stroke3(c,p,p+axis*(62+76*f)*size,6*size,GOLD,alpha)
			arc(c,p,r*1.14,angle,5*size,HOT,alpha,1.62)
		if debris and not compact:B.fragment(c,"sparks",p+axis*14,angle+PI/2,135*size,Color(col,alpha))
	else:
		arc(c,p,r*0.76,angle+PI,5*size,VIOLET,alpha,1.12)
		if s.heavy and not compact:
			wing(c,p-axis*22,axis,(60+48*f)*size,1-u,VIOLET,hit*0.9)
	if not debris or compact:return
	for j in (12 if s.accent else 7):
		var spin:float=j*2.4+s.k*0.81
		var n:=Vector2.from_angle(spin)
		var pos:=p+(n*(25+f*(54+28*sin(j*7.1)))+axis*26*f+Vector2.DOWN*u*u*48)*size
		if s.id=="volley":
			var tip:=pos+Vector2.from_angle(spin+u*2.6)*size*31
			B.ribbon(c,pos,tip,6,5*size,VIOLET,alpha,7)
		else:
			B.shard(c,pos,pos+n*(28-14*u)*size,3.6*size,Color(PEARL if j%3==0 else col,alpha))
			if j%3==1:B.fragment(c,"metal",pos,spin+u*5,26*size,Color(col,alpha))

