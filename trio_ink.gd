extends RefCounted
const Finish=preload("res://weapon_finish.gd")
const B=preload("res://combat_brush.gd")
const JADE=Color("78f5ea")
const GOLD=Color("ffd171")
const SPORE=Color("b5ed59")
const DARK=Color("182334")
const LIGHT=Color("fff9d8")

static func gem(c,p:Vector2,r:float,col:Color,a:float):
	for k in 3:
		var d:float=r*[1.24,1.0,0.54][k]
		c.draw_colored_polygon(PackedVector2Array([p+Vector2(0,-d),p+Vector2(d*0.58,0),p+Vector2(0,d),p-Vector2(d*0.58,0)]),Color([DARK,col,LIGHT][k],a))

# Raw atlas is also used in the standalone PCK. Coordinates are in source pixels.
static var relics: Texture2D

static func atlas() -> Texture2D:
	if relics == null:
		var img := Image.new()
		if img.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/vfx/relic_v4.png")) != OK:
			return null
		img.generate_mipmaps()
		relics = ImageTexture.create_from_image(img)
	return relics

static func sword(c,p:Vector2,angle:float,length:float,col:Color,alpha:float,royal:=false,shine:=0.0):
	if alpha<0.01:return
	var rect:=Rect2(6,774,1244,436) if royal else Rect2(40,410,1168,360)
	var height:=length*rect.size.y/rect.size.x
	var axis:=Vector2.from_angle(angle)
	var guard:=p-axis*length*0.747
	Finish.paint(c,Finish.MIST,guard,angle,Vector2(length*1.25,height*1.7),col,alpha*0.56)
	c.draw_set_transform(p,angle,Vector2.ONE)
	var tint:=Color.WHITE.lerp(col,0.19 if not royal else 0.04)
	c.draw_texture_rect_region(atlas(),Rect2(-length,-height/2,length,height),rect,Color(tint,alpha))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	var start:=guard+axis*length*0.11
	B.shard(c,start,p,length*0.019,Color(col,alpha*0.82))
	if shine>0 and shine<1:
		var spot:=start.lerp(p,shine)
		var power:=sin(shine*PI)*alpha
		for d in [-1,1]:
			B.shard(c,spot,spot+axis.orthogonal()*d*height*0.28,2.8,Color(LIGHT,power))
		B.shard(c,spot-axis*length*0.17,spot+axis*length*0.17,2.7,Color(Color.WHITE,power))

static func orbit(c,m:Dictionary,src:Vector2,dst:Vector2,now:float,compact:bool):
	var a:Dictionary=m.mastery
	var t:=clampf((now-m.start)/32,0,1)
	var phase:float=TAU*m.index/a.n+(minf(now,m.start)-a.start)*0.034
	var center:=src+Vector2(18,-76)
	var root:=center+Vector2(130*cos(phase),63*sin(phase))
	var angle:=lerp_angle(phase+PI/2,(dst-root).angle(),smoothstep(-13,0,now-m.start))
	var p:=root.lerp(dst,t)+Vector2(0,-44*sin(PI*t))
	if t>0:
		angle=(dst-root+Vector2(0,-44*PI*cos(t*PI))).angle()
	var col:=GOLD if a.awake and m.index>=a.n-2 else JADE
	var opacity:=smoothstep(0,11,now-a.start)
	if t==0 and not compact:
		B.rim(c,root-Vector2.from_angle(phase)*32,32,phase-1.22,phase,3,Color(col,opacity*0.72))
	var length:=(146.0 if a.awake and m.final_shot else 104.0)*(0.76 if compact else 1.0)
	if t>0:
		var f:=maxf(0,t-0.41)
		var tail:=root.lerp(dst,f)+Vector2(0,-44*sin(PI*f))
		var guard:=p-Vector2.from_angle(angle)*length*0.76
		if (guard-tail).dot(Vector2.from_angle(angle))>4:
			if not compact or m.final_shot:Finish.wake(c,tail,guard,30,col,t,opacity)
			B.ribbon(c,tail,guard,5,4.5 if not compact else 3,col,0.62)
	sword(c,p,angle,length,col,opacity,a.awake and m.final_shot,t)

# u=0 at the mouth. Clip the UV interval at the bite plane as the body tunnels in.
static func larva(c,p:Vector2,age:float,size:float,alpha:float,awake:bool,buried:=0.0,angle:=0.0):
	if alpha<0.01 or buried>=0.999:return
	var length:=(176.0 if awake else 144.0)*size
	var axis:=Vector2.from_angle(angle)
	var side:=axis.orthogonal()
	var points:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var colors:=PackedColorArray()
	var indices:=PackedInt32Array()
	var steps:=24
	for i in steps+1:
		var u:=lerpf(buried,1.0,float(i)/steps)
		var bend:=sin(9*u-11*age)*smoothstep(0.08,0.88,u)
		var center:=p-axis*length*(u-buried)+side*length*0.113*bend*smoothstep(0,0.16,u-buried)
		var jaw:=(1.0-smoothstep(0.08,0.24,u))*(0.08*sin(age*15)+0.12)
		var pulse:=0.5+0.5*cos(age*9+u*11)
		for d in [-1,1]:
			points.append(center+side*(d*length*0.13*(1+jaw)))
			uv.append(Vector2(1228-1208*u,207+d*139)/atlas().get_size())
			colors.append(Color(1.14+pulse*0.24,1.15+pulse*0.32,1.02,alpha))
		if i>0:
			var k:=i*2
			indices.append_array(PackedInt32Array([k-2,k-1,k,k,k-1,k+1]))
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),indices,points,colors,uv,PackedInt32Array(),PackedFloat32Array(),atlas().get_rid())

static func bug_pos(dst:Vector2,age:float)->Vector2:
	return dst+Vector2(-201+16*sin(age*4),6+16*cos(age*6))

static func flight(c,s:Dictionary,src:Vector2,dst:Vector2,t:float,compact:bool):
	var awake:bool=s.rank==15
	var size:float=(0.72 if compact else 1.0)*(0.67 if s.rank<3 else (0.82 if s.rank<10 else 1.0))
	var opacity:=smoothstep(0,0.13,t)
	if s.id=="venom":
		if s.shape=="bite":
			var age:float=0.8+(s.k-1)*1.2+t*0.32
			var base:=bug_pos(dst,age)
			var surge:=smoothstep(0.14,1,t)
			var p:=base.lerp(dst,surge)+Vector2(-18*sin(PI*t),36*sin(PI*surge))
			if not compact:Finish.wake(c,base,p,24,SPORE,t,0.51)
			larva(c,p,age,1.0,1,awake,0,0.39*sin(TAU*surge))
			return
		var p:=src.lerp(dst,t)-Vector2(0,99*sin(t*PI))
		if not compact:
			Finish.paint(c,Finish.MIST,p,t*2.2,Vector2.ONE*158*size,SPORE,opacity*0.79)
			Finish.paint(c,Finish.FILM,p,-t*2.4,Vector2.ONE*75*size,SPORE,opacity)
		for k in (3 if compact else 7):
			var f:=maxf(0,t-0.04*k)
			var q:=src.lerp(dst,f)-Vector2(0,99*sin(f*PI))
			B.fragment(c,"spores",q,f*4,(103-k*9)*size,Color(SPORE,opacity*0.67))
			c.draw_circle(q+Vector2.from_angle(k*2.4+t*4)*21*size,4*size,Color(SPORE,opacity*(1-k*0.1)))
		for j in 3:
			var ang:=t*4+j*TAU/3
			B.sweep_crescent(c,p,24*size,ang,ang+1.85,6*size,Color(GOLD if awake else SPORE,opacity))
		gem(c,p,16*size,SPORE,opacity)
		return
	if s.shape=="union":
		var f:=smoothstep(0.0,0.55,t)
		var root:=src+Vector2(185,-136)
		if f<1:
			var n:=5 if s.feathers else 3
			for k in n:
				var angle:=TAU*k/n+f*1.1
				var q:=root+Vector2.from_angle(angle)*90*(1-f)
				sword(c,q,lerp_angle(angle+PI,0.25,f),92*size,JADE,opacity*(1-f*f))
		var u:=maxf(0,(t-0.48)/0.52)
		var tip:=(root+(dst-root).normalized()*96*size).lerp(dst,u*u)
		var rot:float=(dst-root).angle()
		var col:=GOLD if awake else JADE
		if not compact:
			for j in 5:
				var ang:=j*TAU/5+t*1.62
				gem(c,root+Vector2.from_angle(ang)*(88+16*f),9,col,opacity*(1-u))
			Finish.paint(c,Finish.SIGIL,root,t*1.62,Vector2.ONE*(214+48*f)*size,col,opacity*(1-u))
		var grip:=tip-Vector2.from_angle(rot)*(201 if awake else 146)*size
		var trail:=smoothstep(0.48,0.85,t)
		var rear:=root-Vector2.from_angle(rot)*148*size
		if not compact:Finish.wake(c,rear,grip,54*size,col,t,trail)
		if awake:
			for d in [-1,1]:
				B.sweep_crescent(c,root,94*size,rot+d*0.18,rot+d*2.81,10*size,Color(GOLD,f*(1-u)))
		B.ribbon(c,rear,grip,5,8*size,col,0.59*trail)
		if awake and not compact:
			for d in [-1,1]:
				var base:=tip-Vector2.from_angle(rot)*191*size
				var edge:=base+Vector2.from_angle(rot+d*2.52)*94*size
				B.ribbon(c,base,edge,d*18,3*size,JADE,trail*0.78,13)
				B.shard(c,base,edge,1.8*size,Color(GOLD,trail*0.81))
		sword(c,tip,rot,(268 if awake else 195)*size,col,smoothstep(0.24,0.55,t),awake,smoothstep(0.39,0.93,t))
		return
	var p:=src.lerp(dst,t)+Vector2(0,-(62+16*s.k)*sin(t*PI))
	var axis:=(dst-src+Vector2(0,-(62+16*s.k)*PI*cos(t*PI))).normalized()
	if s.id=="swords":
		B.stroke3(c,p-axis*132*size,p,5*size,JADE,opacity*0.63)
		sword(c,p,axis.angle(),122*size,JADE,opacity,false,t)
	else:
		if not compact:Finish.wake(c,src.lerp(p,0.44),p,47,GOLD,t,opacity)
		B.ribbon(c,src.lerp(p,0.44),p,20,10,GOLD,opacity)
		for j in 4:
			var ang:=t*4+j*PI/2
			B.rim(c,p,34*size,ang,ang+1.13,5,Color(GOLD,opacity))
		if not compact:
			Finish.paint(c,Finish.SIGIL,p,t*4.,Vector2.ONE*(167. if awake else 108.)*size,GOLD,opacity)
			Finish.paint(c,Finish.FILM,p,-t*6.,Vector2.ONE*110.*size,JADE,opacity*.82)
		gem(c,p,31*size,GOLD,opacity)
		B.fragment(c,"relic",p,-.18,61.*size,Color(1.,.96,.77,opacity))

static func aura(c,p:Vector2,t:float,size:float,col:Color,alpha:float,awake:bool,compact:bool):
	if not compact:
		Finish.paint(c,Finish.FILM,p,t*0.6,Vector2.ONE*size*2.5,col,alpha*0.85)
	for d in [-1,1]:
		var ang:=0.0 if d==1 else PI
		B.sweep_crescent(c,p,size,ang-1.07,ang+1.07,8,Color(col,alpha*0.76))
		B.rim(c,p,size+8,ang-0.88,ang+0.88,2,Color(LIGHT,alpha))
		if not compact:
			for k in 4:
				var phi:=ang-0.82+0.49*k+0.13*sin(t*3.5)
				gem(c,p+Vector2.from_angle(phi)*size,9,col,alpha)
	if awake:
		for k in 7:
			var ang:=PI*1.5+(k-3)*0.26
			var ray:=Vector2.from_angle(ang)
			B.stroke3(c,p+ray*size,p+ray*(size+38-6*abs(k-3)),5,GOLD,alpha)
			gem(c,p+ray*size,10,JADE,alpha)

static func behind(c,sim,feet:Vector2,compact:bool):
	if compact:return
	var hero:=feet-Vector2(0,145)
	for a in sim.mastery.timed:
		var age:float=(sim.clock-a.born)*0.01
		var opacity:=smoothstep(0,0.26,age)*(1-smoothstep(2.54,3,age))
		if a.snapshot.weapon=="aegis":
			var col:=GOLD if a.awake else JADE
			Finish.paint(c,Finish.MIST,feet,0,Vector2(532,121),col,opacity*0.62)
			if a.branch=="a":
				Finish.paint(c,Finish.SIGIL,feet,0,Vector2(415,89),col,opacity)
				if a.awake:Finish.paint(c,Finish.SIGIL,hero,-age*0.33,Vector2.ONE*367,col,opacity*0.68)
		elif a.branch=="a" and sim.active(a.main):
			var target:Vector2=c.point(a.main)
			for j in 3:
				var pos:=target+Vector2(-68+45*cos(age*2.8+j*2.1),29+30*sin(j+age*2.3))
				Finish.paint(c,Finish.MIST,pos,age*0.8+j,Vector2.ONE*(163+age*39),SPORE,opacity*0.64)
	for row in sim.flights:
		if row.size()<5 or not row[4] is Dictionary or not row[4].has("mastery") or row[4].has("evolution"):continue
		var m:Dictionary=row[4]
		if m.index!=0 or not m.mastery.awake or not sim.active(row[1]):continue
		var age:float=(sim.clock-m.start)*0.01
		var opacity:=sin(PI*clampf(age*100/maxf(1,row[0]-m.start),0,1))
		if m.weapon=="swords":
			Finish.paint(c,Finish.SIGIL,hero+Vector2(84,-54),age,Vector2.ONE*283,JADE,opacity*0.81)
		elif m.weapon in ["cleaver","gun","volley"]:
			var col:Color=Finish.COLORS[m.weapon]
			Finish.paint(c,Finish.MIST,feet,0,Vector2(440,103),col,opacity*0.81)

static func active(c,sim,hero:Vector2,compact:bool):
	for a in sim.mastery.timed:
		var age:float=(sim.clock-a.born)*0.01
		var opacity:=smoothstep(0,0.18,age)
		if a.snapshot.weapon=="aegis":
			opacity*=1-smoothstep(2.58,3,age)
			var col:=GOLD if a.awake else JADE
			var field:bool=a.branch=="a"
			if field and sim.WardLayers.source_total(sim.ward_ledger,a.source,sim.clock)>0:
				aura(c,hero,age,132+3*sin(age*4),col,opacity*0.87,a.awake,compact)
			if field:
				var floor_p:=hero+Vector2(0,145)
				c.draw_set_transform(floor_p,0,Vector2(1,0.21))
				for j in 4:
					var ang:=age*0.75+PI/2*j
					B.rim(c,Vector2.ZERO,162,ang,ang+1.40,8,Color(col,opacity))
				c.draw_set_transform_matrix(Transform2D.IDENTITY)
			else:
				for k in a.state.count:
					var q:=hero+Vector2(103+22*sin(k*1.5),-64+k*50+sin(age*4+k)*5)
					gem(c,q,21,GOLD,opacity)
			continue
		var j:int=a.main
		if not sim.active(j):j=sim.mastery.weakest(sim)
		if j<0:continue
		var dst:Vector2=c.point(j)
		if a.branch=="a":
			var p:=dst+Vector2(-55,31)
			if a.awake and not compact:
				for bud in 3:
					var turn:=age*1.9+TAU*bud/3.
					var q:=p+Vector2.from_angle(turn)*(46.+age*10.)
					B.fragment(c,"spores",q,turn,57.,Color(SPORE,opacity*.92))
			var r:=19+age*4+sin(age*8)*2
			var col:=GOLD if a.awake else SPORE
			if not compact:
				Finish.paint(c,Finish.MIST,p,-age*0.44,Vector2.ONE*(117+age*31),SPORE,opacity*0.75)
				for k in 6:
					var dir:=Vector2.from_angle(k*TAU/6+0.45*age)
					B.ribbon(c,p+dir*r*0.56,p+dir*(r*1.72+7*sin(k+age*4)),7*sin(k+age*4),3,col,opacity*0.75,9)
			B.fragment(c,"spores",p,age*0.8,126,Color(SPORE,opacity*0.62))
			for k in 5:
				var ray:=Vector2.from_angle(k*TAU/5+age*0.7)
				var q:=p+ray*r*0.61
				c.draw_circle(q,0.48*r,Color(DARK,opacity))
				c.draw_circle(q,0.39*r,Color(col.darkened(0.35),opacity))
				c.draw_circle(q+ray*r*0.17,0.13*r,Color(LIGHT,opacity))
			B.rim(c,p,r*1.34,-PI/2,-PI/2+TAU*age/3,3.2,Color(col,opacity))
			gem(c,p,r*0.53,col,opacity)
		else:
			if (age>=0.80 and age<1.12) or (age>=2.0 and age<2.32):continue
			var q:=bug_pos(dst,age)
			if age>=2.32:continue
			var scale:=1.0
			if age<0.8:
				var hatch:=smoothstep(0,0.58,age)
				q=dst.lerp(q,hatch)-Vector2(0,54*sin(PI*hatch))
				scale*=lerpf(0.21,1,hatch)
			elif age<1.66:
				var f:=smoothstep(1.22,1.66,age)
				q=dst.lerp(q,f)+Vector2(0,42*sin(PI*f))
			larva(c,q,age,scale,opacity,a.awake)

static func impact(c,s:Dictionary,p:Vector2,t:float,compact:bool,debris:bool,strength:float):
	var f:=1-pow(1-t,3)
	var a:=strength*(1-smoothstep(0.15,1,t))
	var size:float=(0.68 if compact else 1.0)*(1.25 if s.accent else 1.0)
	var col:=GOLD if s.rank==15 else JADE
	if s.id=="aegis" and s.shape!="seal":
		if s.shape=="pulse":
			for d in [-1,1]:
				B.rim(c,p,94+80*f,PI/2*d-1.05,PI/2*d+1.05,6,Color(col,a))
		else:aura(c,p,t,78+68*f,col,a,false,compact)
		return
	if s.id=="venom":
		if s.shape=="bite":
			var scale:=0.72 if compact else 1.0
			if s.last and s.get("surface","")!="shield":
				# The eel is an opaque actor even when simultaneous status hits dim the particles.
				var tunnel:=smoothstep(0.015,0.69,t)
				larva(c,p,2.32+t*0.49,1.0,1.0,s.rank==15,tunnel)
				Finish.paint(c,Finish.MIST,p,0,Vector2.ONE*(65+48*t),SPORE,a*tunnel)

			Finish.paint(c,Finish.FILM,p,t*1.5,Vector2.ONE*94*scale,SPORE,a)
			for j in 5:
				var dir:=Vector2.from_angle(-1.21+j*0.56)
				var q:=p+dir*(14+f*37)*scale
				B.ribbon(c,p,q,7*sin(j+t*4),4*scale,SPORE,a,8)
				if debris:c.draw_circle(q,3*scale,Color(LIGHT,a))
			return
		var r:float=(38+f*55)*size
		if s.shape=="spore":r*=0.54
		B.fragment(c,"spores",p,t*1.4,r*2,Color(SPORE,a*0.85))
		for k in (5 if not debris else 10):
			var ray:=Vector2.from_angle(2.4*k+t*0.4)
			var q:=p+ray*r*(0.64+0.23*sin(k*4))+Vector2.DOWN*t*t*31
			B.shard(c,q,q-ray*28,6,Color(SPORE,a))
			c.draw_circle(q,5,Color(GOLD if s.accent else LIGHT,a))
		return
	if s.id=="swords":
		var joined:bool=s.shape=="union"
		var hue:=GOLD if s.rank==15 and (joined or s.last) else JADE
		var dir:=Vector2.from_angle(0.36 if joined else (0.58 if s.k%2==0 else -0.56))
		var reach:float=(84 if joined else 44)*size
		var head:=p+dir*reach*(0.45+f)
		B.shard(c,p-dir*reach*(1-f*0.72),head,(4.6 if joined else 2.9)*size,Color(hue,a))
		B.shard(c,p-dir*reach*0.42,head,1.6*size,Color(LIGHT,a*(1-t)))
		if joined or s.last:
			for signum in [-1,1]:
				var edge:=dir.rotated(signum*1.37)
				B.shard(c,p,p+edge*(18+35*f)*size,3*size,Color(LIGHT,a*(1-t)))
				if not compact:
					B.rim(c,p,(25+43*f)*size,dir.angle()+signum*1.6-0.6,dir.angle()+signum*1.6+0.6,2.4,Color(hue,a))
		return
	var r:float=(28+f*36)*size
	var angle:=0.85 if s.k%2==0 else -0.85
	var n:=Vector2.from_angle(angle)
	B.stroke3(c,p-n*r*1.6,p+n*r*1.8,10*size,col,a)
	var core:=a*(1.0-smoothstep(0.08,0.44,t))
	B.shard(c,p-n*r*1.2,p+n*r*1.74,4*size,Color(Color.WHITE,core))
	if s.last or s.shape=="seal":
		for j in 4:
			var ray:=Vector2.from_angle(PI/2*j)
			B.stroke3(c,p+ray*12,p+ray*r,6,col,a)
			gem(c,p+ray*r,10,GOLD,a)
			B.rim(c,p,r,ray.angle()+0.21,ray.angle()+1.33,3.5,Color(col,a))

