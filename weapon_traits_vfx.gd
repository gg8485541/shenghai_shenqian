extends RefCounted
const Raven=preload("res://storm_raven.gd")
const Paint=preload("res://weapon_finish.gd")
const Brush=preload("res://combat_brush.gd")
const Art=preload("res://weapon_art.gd")
const Trio=preload("res://trio_ink.gd")
const Traits=preload("res://weapon_traits.gd")
const TINT={"volley":Color("9addff"),"gun":Color("ff983e"),"cleaver":Color("ffc678"),"seasons":Color("95edff"),"aegis":Color("ffdb86"),"swords":Color("80ffcf"),"hunt":Color("ff528e"),"venom":Color("b4f879")}
const FEATHERS={"blood":Color("ff3149"),"arc":Color("26baff"),"rot":Color("86ff32"),"guard":Color("ffd24b")}
static var motion=preload("res://combat_motion.gd").new()

static func mouth(hero:Vector2,seat:int,clock:int)->Vector2:
	var phase:=clock*.044+seat*2.3
	var shift:Vector2=[Vector2(-45,-144),Vector2(94,-195),Vector2(200,-119)][seat]
	return hero+shift+Vector2(16.*sin(phase*.6),12.*cos(phase))

static func sockets(c,p:Vector2,n:int,cap:int,hue:Color,g:float):
	for j in cap:
		var q:=p+Vector2((j-(cap-1)*.5)*15.,0.)
		c.draw_circle(q,6.,Color("101728",.92))
		if j<n:
			c.glow(q,15.,Color(hue,.68*g))
			Brush.fragment(c,"relic",q,0.,15.,Color(hue,.95))
			c.draw_circle(q,3.1,Color(hue,.98))
		else:c.draw_arc(q,4.6,0.,TAU,12,Color(hue,.51),1.4,true)

# Draw only the wind-up until the real strike confirms its target.
static func bubble(c,q:Vector2,r:float,phase:float,g:float,detail:bool):
	if r<1.:return
	var lime:=Color("baff59")
	c.glow(q,r*2.1,Color(lime,.54*g))
	c.draw_circle(q,r,Color("163527",.85*g))
	c.draw_circle(q+Vector2(0.,r*.09),r*.89,Color("71cf36",.66*g))
	c.draw_circle(q+Vector2(.09,-.21)*r,r*.71,Color("254f22",.64*g))
	c.draw_arc(q,r,0.,TAU,28,Color(lime,.95*g),maxf(1.,r*.084),true)
	c.draw_arc(q,r*.79,3.58,4.73,10,Color("f1ffcd",g),maxf(1.,r*.16),true)
	c.draw_circle(q+Vector2(.33,-.5)*r,.105*r,Color("f6ffd5",g))
	if detail:
		Brush.fragment(c,"spores",q,phase*3.,r*1.48,Color(lime,.84*g))
		c.draw_circle(q+Vector2.from_angle(phase*4.+1.)*r*1.41,r*.2,Color(lime,.74*g))

static func spit(c,src:Vector2,dst:Vector2,dt:float,g:float,detail:bool):
	for k in 5:
		var u:=(dt+25.-k*4.)/25.
		if u<=0. or u>=1.:continue
		var height:=102.+29.*sin(4.*k)
		var q:=src.lerp(dst,u)-Vector2(0.,4.*u*(1.-u)*height)
		var r:=(27.-k*2.5)*smoothstep(0.,.14,u)*(1.+.12*sin(u*TAU+k))
		bubble(c,q,r,u+k,g,detail)

static func burst(c,p:Vector2,t:float,g:float,detail:bool):
	var a:=g*(1.-smoothstep(.45,1.,t))
	var col:=Color("c2ff63")
	var size:=smoothstep(0.,.36,t)
	for k in 3:
		var q:=p+Vector2((k-1)*43.*size,-64.*t+19.*sin(k*4.))
		Paint.paint(c,Paint.MIST,q,t+k,Vector2.ONE*(64.+128.*size),Color("93de32"),a*.84)
	Brush.fragment(c,"spores",p,2.*t,118.+132.*size,Color(col,a))
	if detail:
		for k in 8:
			var v:=Vector2.from_angle(k*2.4)*(65.+26.*sin(k))
			var q:=p+v*(1.-pow(1.-t,4.))+Vector2(0.,78.*t*t-55.*t)
			bubble(c,q,(5.+3.*sin(k*5.))*(1.-t),t,a,false)

static func rend(c,p:Vector2,t:float,a:float,detail:bool):
	for side in [-1.,1.]:
		var u:=clampf((t-(.09 if side>0 else 0.))/.91,0.,1.)
		var spread:=1.-pow(1.-u,5.)
		var angle:float=side*.78
		for k in 3:
			var q:=p+Vector2(0.,(k-1)*19.).rotated(angle)
			var axis:=Vector2.from_angle(angle)
			var length:float=(121.-absf(k-1)*24.+10.*sin(4.*k+side))*spread
			var points:=PackedVector2Array()
			for j in 18:
				var f:=j/17.
				points.append(q+axis*length*(2.*f-1.)+axis.orthogonal()*sin(PI*f)*21.)
			if length>1.:
				c.draw_polyline(points,Color("670928",a*.84),11.*(1.-u)+1.,true)
				c.draw_polyline(points,Color("ff3358",a),6.*(1.-u)+1.,true)
				c.draw_polyline(points.slice(2,15),Color("ffdbbb",a),2.2,true)
	if detail:Brush.fragment(c,"drops",p,t*2.,130.+170.*t,Color("ff345b",a))

static func reaction(c,e:Dictionary,p:Vector2,t:float,g:float,detail:bool):
	var a:=g*(1.-smoothstep(.45,1.,t))
	var u:=1.-pow(1.-t,4.)
	match e.reaction:
		"exploit":
			for k in 4:
				var angle:=k*PI*.5+.63
				var tip:=p+Vector2.from_angle(angle)*(42.+107.*u)
				Paint.wake(c,p,tip,23.,TINT.gun,t,a)
				if detail:Brush.fragment(c,"metal",tip,angle+t,69.,Color(TINT.cleaver,a))
			Paint.paint(c,Paint.RAYS,p,-t,Vector2.ONE*264.*u,TINT.gun,a)
		"pierce":
			Paint.paint(c,Paint.TRAIL,p,-.83,Vector2(242.*u,41.),TINT.swords,a)
			if detail:Brush.fragment(c,"relic",p,t,153.*u,Color(TINT.swords,a))
		"bash":
			Paint.paint(c,Paint.FILM,p,t,Vector2.ONE*327.*u,TINT.aegis,a)
			Brush.fragment(c,"metal",p,t,236.*u,Color(TINT.aegis,a))
			for k in 3:
				Paint.paint(c,Paint.EDGE,p+Vector2(41.*k*u,0.),.12,Vector2(146.,281.)*u,TINT.aegis,a)
		"thermal":
			for k in (9 if detail else 5):
				var angle:=k*2.4
				var q:=p+Vector2.from_angle(angle)*u*(90.+42.*sin(k*5.))
				Art.sprite(c,"ice",q,angle+t*3.,(103.-k*4.)*(1.-t),Color(1.,1.,1.,a))
			Paint.paint(c,Paint.FILM,p,t,Vector2.ONE*330.*u,TINT.seasons,a)
			Brush.fragment(c,"flame",p,-t,227.*u,Color(1.,.65,.27,a))
			Paint.paint(c,Paint.TRAIL,p,-.17,Vector2(374.*u,55.),TINT.gun,a)
		"toxic":
			for k in 5:
				var q:=p+Vector2.from_angle(TAU*k/5.-t)*u*82.-Vector2(0.,55.*t)
				Paint.paint(c,Paint.MIST,q,t+k,Vector2.ONE*(86.+100.*u),Color("acde31"),a)
				if detail:bubble(c,q,14.*(1.-t),t,a,true)
			Brush.fragment(c,"flame",p-Vector2(0.,t*98.),t*.4,256.*u,Color(1.,.8,.38,a))
			Paint.paint(c,Paint.EDGE,p,t*2.,Vector2.ONE*277.*u,TINT.gun,a)
		"spread":
			var start:Vector2=c.point(e.host)+Vector2(-55.,31.)
			var v:=smoothstep(0.,.77,t)
			var q:=start.lerp(p,v)-Vector2(0.,112.*sin(v*PI))
			bubble(c,q,20.*(1.-smoothstep(.68,.88,t)),t,g,detail)
			if t>.6:Brush.fragment(c,"spores",p,t,172.*smoothstep(.6,.95,t),Color(TINT.venom,a))
		"brood":
			Brush.fragment(c,"spores",p,t*3.,226.*u,Color(TINT.venom,a))
			if detail:Brush.fragment(c,"drops",p,t,176.*u,Color("fc784b",a))

static func perch(hero:Vector2,k:int,now:int)->Vector2:
	return hero+Vector2(85.+40.*k,-206.+57.*k+6.*sin(.053*now+k))

static func counters(c,sim,hero:Vector2,now:int,g:float,detail:bool):
	var counter=sim.mastery.traits.counter
	for j in counter.gaps:
		if not counter.available(sim,j):continue
		var p:Vector2=c.point(j)
		var remain:float=(counter.gaps[j].end-now)/float(counter.LIFE)
		var radius:=61.+3.*sin(now*.13)
		for k in 4:
			var n:=Vector2.from_angle(k*PI*.5+.65)
			var q:=p+n*radius
			var pts:=PackedVector2Array([q+n.orthogonal()*11.,q-n*14.,q-n.orthogonal()*11.])
			c.draw_polyline(pts,Color("371b19",.9*g),8.,true)
			c.draw_polyline(pts,Color("ffb946",g),4.,true)
		c.draw_arc(p,radius+6.,-PI*.5,TAU*remain-PI*.5,48,Color("ffb946",.76*g),2.,true)
		Brush.fragment(c,"metal",p,.51,128.,Color(TINT.gun,.71*g))
	for a in sim.mastery.timed:
		if a.snapshot.weapon!="aegis" or a.get("reformed",false) or not counter.ready(sim,a):continue
		var n:int=counter.count(a)
		if n==0 or sim.WardLayers.source_total(sim.ward_ledger,a.source,now)<=0.:continue
		var blades:bool=not a.peer.is_empty() and counter.ready(sim,a.peer)
		for k in n:
			var tip:=perch(hero,k,now)
			if blades:
				var fan:bool=a.peer.snapshot.weapon_picks["10"]=="a"
				var hue:Color=TINT.swords if fan else TINT.aegis
				Trio.sword(c,tip,.43-.24*k if fan else .05,137.,hue,g,not fan,fposmod(now*.025+k*.23,1.))
			else:
				Trio.gem(c,tip,23.,TINT.aegis,g)
				Paint.paint(c,Paint.FILM,tip,now*.023,Vector2.ONE*70.,TINT.aegis,g)
	for e in counter.shots:
		if not counter.live(sim,e) or not counter.ready(sim,e.guard):continue
		var dst:Vector2=c.point(e.target)
		var t:=clampf(1.-(e.end-now)/34.,0.,1.)
		if e.blade:
			var src:=perch(hero,e.index,now)
			var u:=t*t
			var fan:bool=e.snapshot.weapon_picks["10"]=="a"
			var lift:float=118.-e.index*96. if fan else -44.+e.index*7.
			var tip:=src.lerp(dst,u)-Vector2(0.,lift*sin(PI*u))
			var angle:float=(dst-src-Vector2(0.,lift*PI*cos(PI*u))).angle()
			var col:Color=TINT.swords if fan else TINT.aegis
			var axis:=Vector2.from_angle(angle)
			if detail:Paint.wake(c,tip-axis*(100.+158.*u),tip,27.,col,t,g)
			Trio.sword(c,tip,angle,137.+96.*u,col,g,not fan,t)
		else:
			var u:=smoothstep(.08,1.,t)
			var q:Vector2=(hero+Vector2(120.,0.)).lerp(dst,u)
			var col:Color=TINT.aegis
			c.glow(q,142.,Color(col,.65*g))
			Paint.paint(c,Paint.FILM,q,t,Vector2.ONE*222.,col,.86*g)
			if detail:
				for k in 6:
					var offset:=Vector2(-51.-40.*sin(k*3.+t*7.),(k-2.5)*32.)
					Paint.paint(c,Paint.TRAIL,q+offset,0.,Vector2(152.+61.*sin(k*4.),17.),col,g*.82)
			for k in 3:Paint.paint(c,Paint.EDGE,q-Vector2(k*43.,0.),0.,Vector2(144.,229.),col,g*(1.-k*.22))
			Art.sprite(c,"aegis",q,.14*sin(PI*t),144.+19.*e.n,Color(1.,1.,1.,g))

static func draw(c,sim,opts:Dictionary):
	var state=sim.mastery.traits
	if sim.mastery.finale.casts.is_empty() and state.counter.gaps.is_empty() and state.counter.shots.is_empty() and sim.mastery.timed.is_empty() and state.links.is_empty() and state.flashes.is_empty() and state.feathers.is_empty() and state.marks.is_empty():return
	var hero:Vector2=opts.get("hero_mid",Vector2(295,514))
	var now:int=sim.clock
	var quiet:bool=opts.get("warning",false) or not opts.get("flash_on",true)
	var g:=.35 if quiet else 1.
	var detail:bool=not quiet and opts.get("debris_on",true) and not opts.get("crowded",false)
	sim.mastery.finale.draw(c,sim,hero,g,detail)
	counters(c,sim,hero,now,g,detail)
	for slot in state.feathers:
		var s:Dictionary=state.feathers[slot]
		if not state.valid(sim,s):continue
		var pos:=hero+Vector2(-66.,66.+17.*[0,1,4].find(slot))
		sockets(c,pos,s.points,5,Raven.VIOLET,g)
	for b in state.flock:
		if not state.valid(sim,b):continue
		var age:int=now-b.born
		var born:=smoothstep(0.,28.,age)
		var leave:=smoothstep(b.life-48.,b.life,age)
		var p:=hero.lerp(mouth(hero,b.seat,now),born)+Vector2(42.,-105.)*leave
		var aim:=.29+.1*sin(age*.05)
		var fade:=born*(1.-leave)
		var hue:Color=FEATHERS.get(b.role,Raven.VIOLET)
		var reverse:=false
		var away:=0.
		var scale:=1.
		var action: String=b.role
		var target:=-1
		var dt:float=now-b.next
		if dt>=-25. and b.adapt and b.next<b.born+b.life and state.guard_end<=b.next and state.links.get("volley",{}).get("peer",{}).get("slot",-1)!=b.slot:
			if action=="":
				var choice:int=state.prospective_role(sim)
				if choice>=0:action=Traits.ROLES[choice]
			if action in ["blood","rot"]:target=state.prey(sim,action)
		for hit in state.flashes:
			if hit.get("skill","") not in ["blood","rot"] or hit.seat!=b.seat or hit.birth!=b.born or not state.attached(sim,hit):continue
			dt=now-hit.born
			target=hit.target
			action=hit.skill
		if target>=0:
			var dst:Vector2=c.point(target)
			hue=FEATHERS[action]
			if action=="rot":
				p.x-=14.*sin(PI*smoothstep(-25.,0.,dt))
				aim=p.angle_to_point(dst)-.45*(1.-smoothstep(-6.,12.,dt))
				spit(c,p,dst,dt,g,detail)
			else:
				var home:=p
				var u:=smoothstep(-22.,0.,dt)
				var back:=smoothstep(5.,43.,dt)
				var phase:=u*(1.-back)
				var lift:=(92. if dt<=0 else 174.)*sin(PI*phase)
				p=home.lerp(dst,phase)-Vector2(0.,lift)
				p+=Vector2(66.,26.)*smoothstep(0.,5.,dt)*(1.-back)
				reverse=dt>5. and dt<39.
				away=phase
				aim=home.angle_to_point(dst)+.87*(u-.5) if dt<=5. else (.85-back*1.8 if reverse else .29)
				scale=1.+.68*phase
				# Mirror around the body instead of jumping a full wingspan at the turn.
				if reverse:p.x-=152.*scale*(1.-smoothstep(7.,18.,dt))+139.*smoothstep(29.,39.,dt)
				scale*=.65+.35*smoothstep(0.,4.,minf(absf(dt-5.),absf(dt-39.)))
				if detail and phase>.05:
					for k in 3:
						var trail:=p+Vector2((1. if reverse else -1.)*(63.+k*30.),22.*sin(k+dt*.25))
						Paint.paint(c,Paint.MIST,trail,aim,Vector2(92.,56.),hue,fade*g*.51)

		for hit in state.flashes:
			if hit.get("skill","")!="guard" or hit.seat!=b.seat or hit.birth!=b.born or not state.attached(sim,hit):continue
			var u:=clampf((now-hit.born)/46.,0.,1.)
			var dst:Vector2=c.point(hit.target)
			var dive:=smoothstep(0.,.27,u)*(1.-smoothstep(.32,1.,u))
			var origin:=p
			p=p.lerp(dst,dive)-Vector2(0.,83.*sin(PI*dive))
			aim=origin.angle_to_point(dst)+.65*dive
			hue=FEATHERS.guard
			Paint.wake(c,origin,p,19.,hue,u,fade*g)
		Raven.bird(c,p,aim,age*.01+b.seat*.14,114.*(.72+.28*born)*scale,fade,g,hue,reverse)
		if b.role!="" and away<.12:
			var badge:=mouth(hero,b.seat,now)+Vector2(-43.,37.)
			c.draw_circle(badge,12.,Color("0c1426",fade))
			if b.role=="rot":
				for k in 3:c.draw_circle(badge+Vector2.from_angle(k*TAU/3.)*4.,3.,Color(hue,fade))
			elif b.role=="blood":
				for k in 3:c.draw_line(badge+Vector2(k*4.,-5.),badge+Vector2(k*4.-7.,5.),Color(hue,fade),2.,true)
			else:c.draw_polyline(PackedVector2Array([badge+Vector2(3,-7),badge+Vector2(-4,0),badge+Vector2(4,0),badge+Vector2(-3,7)]),Color(hue,fade),2.5,true)
		c.glow(p,27.,Color(hue,g*fade*(1.-smoothstep(0.,28.,b.next-now))))
		var q:=mouth(hero,b.seat,now)+Vector2(-43.,37.)
		c.draw_arc(q,10.,-PI*.5,-PI*.5+TAU*(1.-age/float(b.life)),24,Color(hue,.95*fade),2.,true)
	for id in state.links:
		var link:Dictionary=state.links[id]
		if not state.live(sim,link):continue
		var q:Vector2=hero+Vector2(97.,-76.) if link.target<0 else c.point(link.target)+Vector2(78.,-56.)
		var remaining:float=(link.until_tick-now)/float(Traits.WINDOW)
		c.draw_circle(q,26.,Color("091322",.96))
		c.draw_circle(q,22.,Color(TINT[id],.18))
		c.draw_arc(q,24.,-PI*.5,TAU*remaining-PI*.5,32,Color(TINT[link.snapshot.weapon],.9),3.,true)
		Art.sprite(c,id,q,-.64,40.,Color(1.65,1.65,1.65))
	for m in state.marks:
		if not state.attached(sim,m) or not sim.active(m.target) or not state.valid(sim,m):continue
		var p:Vector2=c.point(m.target)
		var hue:Color=TINT[m.id]
		if m.element==1:hue=TINT.gun
		var side:float=[-1.,1.,0.][[0,1,4].find(m.slot)]
		var marker:=p+Vector2(57.*side,74.+(19. if side==0. else 0.))
		sockets(c,marker,m.count,Traits.THRESHOLD[m.id],hue,g)
		for j in m.count:
			var angle:float=TAU*j/Traits.THRESHOLD[m.id]+.35
			var point:=p+Vector2.from_angle(angle)*(51.+4.*sin(now*.08+j))
			if m.id=="gun":
				Art.sprite(c,"ember",point,angle+PI,32.,Color(1.,.87,.67,.87))
			elif m.id=="cleaver":
				Paint.paint(c,Paint.TRAIL,p+Vector2(16.*j,0.),-.95,Vector2(92.,17.),hue,.84*g)
			else:
				Art.sprite(c,"ice" if (m.element+m.count-1-j)%2==0 else "fire",point,angle+PI*.5,57.,Color(1.,1.,1.,.9))
	for e in state.flashes:
		if not state.attached(sim,e):continue
		var t:=clampf((now-e.born)/46.,0.,1.)
		var a:float=(1.-smoothstep(.18,1.,t))*g
		var spread:=1.-pow(1.-t,4.)
		var p:Vector2=hero if e.target<0 else c.point(e.target)
		var col:Color=TINT[e.kind]
		if e.has("reaction"):
			reaction(c,e,p,t,g,detail)
			continue
		if e.get("paired",false):
			var accent:Color=TINT[Traits.PAIRS.find_key(e.kind)]
			var size:=85.+68.*spread
			for k in 2:
				var angle:=k*PI+t*2.
				Paint.paint(c,Paint.EDGE,p,angle,Vector2.ONE*size*2.,accent if k==0 else col,a)
			if e.kind=="gun":
				Paint.paint(c,Paint.TRAIL,p,-.95,Vector2(410.*spread,54.),accent,a)
			elif e.kind=="aegis":
				for k in 5:
					var angle:=k*TAU/5.-t
					Art.sprite(c,"mint",p+Vector2.from_angle(angle)*size,angle+PI*.5,105.,Color(accent,a))
			elif e.kind=="venom":
				Brush.fragment(c,"spores",p,t,260.*spread,Color(col,a))
				continue
			else:col=accent
		match e.kind:
			"volley":
				var from:=mouth(hero,e.seat,now)
				var energy:=a*(1.-smoothstep(.09,.43,t))
				var skill:String=e.get("skill","")
				col=FEATHERS.get(skill,col)
				if skill=="guard":
					Paint.paint(c,Paint.FILM,p,-t,Vector2.ONE*245.*spread,col,a)
					Brush.fragment(c,"relic",p,t,210.*spread,Color(col,a))
				elif skill=="blood":
					rend(c,p,t,a,detail)
					continue
				elif skill=="rot":
					burst(c,p,t,g,detail)
					if e.dst>=0 and e.dst<sim.targets.size():
						var dst:Vector2=c.point(e.dst)
						var u:=smoothstep(.16,.88,t)
						if u>0. and u<1.:
							var q:=p.lerp(dst,u)-Vector2(0.,106.*sin(PI*u))
							bubble(c,q,16.*sin(PI*u),t,g,detail)
						if t>.7:Brush.fragment(c,"spores",dst,t,126.*smoothstep(.7,1.,t),Color(col,a))
					continue
				else:
					motion.bolt(c,from,p,now*.01,energy,1.45 if e.get("paired",false) or skill=="arc" else .82,e.seat+1.,detail,col)
					for k in e.get("arcs",[]):
						if k<sim.targets.size():motion.bolt(c,p,c.point(k),now*.01,a,1.,k+4.,detail,col)
				c.glow(from,42.,Color(Raven.VIOLET,energy))
				Paint.paint(c,Paint.RAYS,p,t,Vector2.ONE*(70.+116.*spread),col,a)
			"gun":
				c.glow(p,134.,Color(col,a*.76))
				Paint.paint(c,Paint.FILM,p,-t,Vector2.ONE*240.*spread,col,a)
				for j in 6:
					var ang:=j*TAU/6.+.35
					var n:=Vector2.from_angle(ang)
					var tip:=p+n*116.*spread
					Paint.wake(c,p+n*22.,tip,12.,col,t,a)
					if detail:Art.sprite(c,"ember",tip,ang,32.*(1.-t),Color(1.,.95,.73,a))
				Brush.fragment(c,"flame",p,2.*t,192.*spread,Color(1.,.78,.52,a))
				Paint.paint(c,Paint.RAYS,p,-t,Vector2.ONE*(96.+204.*spread),col,a)
				if detail:Brush.fragment(c,"metal",p,4.*t,230.*spread,Color(col,a))
			"cleaver":
				for j in 3:
					Paint.paint(c,Paint.TRAIL,p+Vector2((j-1)*37.*spread,0.),-.92,Vector2(282.*spread,38.),col,a)
				if detail:Brush.fragment(c,"metal",p,.9,248.*spread,Color(1.,1.,1.,a))
			"seasons":
				for sign_y in [-1.,1.]:
					var hue:Color=col if sign_y<0 else TINT.gun
					Paint.paint(c,Paint.EDGE,p,t*3.+sign_y*PI*.5,Vector2.ONE*(130.+169.*spread),hue,a)
					Brush.fragment(c,"ice" if sign_y<0 else "flame",p+Vector2(0.,sign_y*49.*spread),sign_y*1.8,151.,Color(hue,a))
			"hunt","venom":
				for k in 3:
					var u:=smoothstep(k*.08,.8+k*.08,t)
					var q:=p.lerp(hero,u)+Vector2(0.,-(84.+38.*k)*sin(PI*u))
					c.glow(q,34.,Color(col,a))
					Brush.fragment(c,"drops" if e.kind=="hunt" else "spores",q,t*4.,68.,Color(col,a))
			"aegis","swords":
				Paint.paint(c,Paint.FILM,p,-t*2.,Vector2.ONE*295.*spread,col,a)
				for j in 5:
					var ang:=TAU*j/5+t
					var q:=p+Vector2.from_angle(ang)*(170.-66.*spread)
					if e.kind=="swords":Art.sprite(c,"mint",q,ang+PI*.5,79.,Color(col,a))
					else:Brush.fragment(c,"relic",q,ang,68.,Color(col,a))
