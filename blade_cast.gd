extends RefCounted
# One visible blade per scheduled flight. Keep the ward and status events independent.
const Paint=preload("res://weapon_finish.gd")
const Art=preload("res://weapon_art.gd")
const Brush=preload("res://combat_brush.gd")
const IDS=["hunt","halo","silence","seasons","evo_phase_rift"]
const COLORS={"hunt":Color("ff5c95"),"halo":Color("70ffc4"),"silence":Color("c58aff"),"seasons":Color("71dbff"),"evo_phase_rift":Color("57f3ff")}
const KEYS={"hunt":"hunt","halo":"halo","silence":"fork","seasons":"ice","evo_phase_rift":"evo_phase_rift"}

static func tint(id:String,k:int)->Color:
	return Color("ff842d") if id=="seasons" and k%2 else COLORS[id]

static func path(id:String,k:int,a:Vector2,b:Vector2,t:float)->Vector2:
	match id:
		"hunt":
			return a.bezier_interpolate(a+Vector2(58,-250),b+Vector2(135,-275),b,t)
		"halo":
			var turn:=minf(1.,t/.47)*TAU
			return a.lerp(b,smoothstep(.37,1.,t))+Vector2(86.*sin(turn),58.*(1.-cos(turn)))
		"seasons":
			return a.lerp(b,t)+Vector2(0.,(-140. if k%2==0 else 104.)*sin(t*PI))
		"evo_phase_rift":
			if t<.45:return a+Vector2(185.*t/.45,0.)
			return b+Vector2(-190.,-128. if k%2==0 else 128.)*(1.-smoothstep(.45,1.,t))
	return a.lerp(b,t*t)

static func flight(c,id:String,k:int,a:Vector2,b:Vector2,t:float,g:float,detail:bool):
	var col:=tint(id,k)
	var p:=path(id,k,a,b,t)
	var before:=maxf(0.,t-.18)
	var size:float=(86.+70.*smoothstep(0.,.5,t))*(.73+.27*g)
	var rot:=p.angle_to_point(path(id,k,a,b,t+.002))
	if id=="evo_phase_rift":
		var entry:=a+Vector2(185.,0.)
		var exit:=path(id,k,a,b,.45)
		for gate in [entry,exit]:
			var alpha:=1.-smoothstep(.48,.9,t) if gate==entry else smoothstep(.16,.48,t)
			Paint.paint(c,Paint.FILM,gate,-.3+k*.6,Vector2(62.,228.),col,g*alpha)
			Paint.paint(c,Paint.SIGIL,gate,.2,Vector2(44.,196.),Color.WHITE,g*alpha)
		size*=smoothstep(0.,.13,absf(t-.45))
		if t>=.45:before=maxf(.45,before)
		else:rot=0.
	elif id=="halo":
		rot=TAU*t*2.
		for j in 2:Paint.paint(c,Paint.EDGE,p,rot+j*PI,Vector2.ONE*size*1.28,col,g)
	elif id=="hunt":
		Paint.paint(c,Paint.SIGIL,b,-t*2.,Vector2.ONE*(174.-78.*t),col,g*t)
	elif id=="silence":
		size*=1.28
		Paint.paint(c,Paint.SIGIL,b,t,Vector2.ONE*146.,col,g*smoothstep(0.,.28,t))
	var prev:=path(id,k,a,b,before)
	Paint.wake(c,prev,p,28.,col,t,g)
	if detail and id=="seasons":
		Brush.fragment(c,"ice" if k%2==0 else "flame",prev,rot-PI*.5,105.,Color(col,g))
	c.glow(p,size*.61,Color(col,.51*g))
	Art.sprite(c,"fire" if id=="seasons" and k%2 else KEYS[id],p,rot,size,Color(1.,1.,1.,.6+.4*g))

static func contact(c,id:String,k:int,p:Vector2,u:float,g:float,detail:bool):
	var col:=tint(id,k)
	var spread:=1.-pow(1.-u,4.)
	var alpha:=g*(1.-smoothstep(.22,1.,u))
	var rot:=0.
	match id:
		"halo":
			for j in 3:Paint.paint(c,Paint.EDGE,p,u*3.+j*TAU/3.,Vector2.ONE*(86.+158.*spread),col,alpha)
		"silence":
			for side in [-1.,1.]:
				Paint.paint(c,Paint.EDGE,p+Vector2(0.,side*63.*spread),side*PI*.5,Vector2(142.,160.),col,alpha)
			Paint.paint(c,Paint.TRAIL,p,0.,Vector2(356.,68.),Color.WHITE,alpha)
		"hunt":
			rot=1.98
			for j in 3:Paint.paint(c,Paint.TRAIL,p+Vector2(25.*(j-1),0.),rot+.19*(j-1),Vector2(280.,48.),col,alpha)
		"seasons","evo_phase_rift":
			rot=.61 if k%2==0 else -.61
			Paint.paint(c,Paint.TRAIL,p,rot,Vector2(340.,81.),col,alpha)
			if id=="seasons":
				Brush.fragment(c,"ice" if k%2==0 else "flame",p,rot,186.,Color(col,alpha))
			else:Paint.paint(c,Paint.FILM,p,rot,Vector2(260.,71.),col,alpha)
	c.glow(p,108.,Color(col,alpha*.74))
	Paint.paint(c,Paint.RAYS,p,rot,Vector2(230.,154.),col.lightened(.45),alpha*(1.-u))
	if detail:Brush.fragment(c,"sparks",p,rot,184.,Color(col,alpha))
