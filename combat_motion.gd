extends RefCounted
const Brush = preload("res://combat_brush.gd")

func envelope(t,a,b,c,d):
	return smoothstep(a,b,t)*(1.0-smoothstep(c,d,t))

const CYAN = Color("48caff")
const PEARL = Color("f3ffff")
const HOT = Color("ff4831")
const FLARE = Color("ffc36a")
const MINT = Color("57f7b6")
const LILAC = Color("b59bff")

func h(i):
	return fposmod(sin(i*73.173+21.135)*43651.12,1.0)

func noise(i,t):
	var n = floor(t)
	return lerpf(h(i+n*5.316),h(i+(n+1)*5.316),smoothstep(n,n+1,t))*2.0-1.0

func star(c,v,col,r,a,angle):
	if a<.01: return
	c.glow(v,r*2.35,Color(col,.56*a))
	c.glow(v,r*.53,Color(PEARL,.93*a))
	for i in 4:
		var d = Vector2.from_angle(angle+PI*.5*i)
		Brush.shard(c,v-d*4,v+d*r*(.55 if i%2 else 1.12),r*.07,Color(PEARL,a))

func sparks(c,v,t,col,count,p,dir,spread,speed,gravity=300.0):
	for i in count:
		var u = t-h(i+6.1)*.11
		var life = .18+h(i+4.1)*.54
		if u<0 or u>life: continue
		var vel = Vector2.from_angle(dir+spread*(h(i*3)-.5))*speed*(.24+h(i+.34))
		var end = v+vel*u+Vector2(0,gravity*u*u)
		var a = p*(1.0-smoothstep(life*.23,life,u))
		var tail = (vel+Vector2(0,2*gravity*u))*(.01+.07*h(7*i))*(1.0-u/life)
		Brush.shard(c,end-tail,end+tail*.1,2+h(i)*2.2,Color(col,a*.74))
		Brush.shard(c,end-tail*.79,end,1.4,Color(PEARL,a))
		c.glow(end,12,Color(col,a*.64))

# Fine displacement evolves independently of the main bends, with fixed endpoints.
func bolt(c,start,finish,t,a,size,seed,detail=true):
	var delta = finish-start
	var normal = delta.normalized().orthogonal()
	var pts = PackedVector2Array()
	var n = (79 if detail else 27) if size>.6 else 15
	var reach = clampf(delta.length()/325.0,.09,1.0) if size>.6 else .65
	for i in n+1:
		var f = float(i)/n
		var broad = sin(15*f-t*9+seed)*19+sin(27*f+t*6+seed)*8
		var jitter = noise(i+seed,t*7)*9+noise(i+seed*3,t*17)*4
		pts.append(start+delta*f+normal*(broad+jitter)*maxf(0,sin(PI*f))**.52*size*reach)
	if size>.6 and detail:
		for i in range(0,n,4):
			c.glow(pts[i],42,Color(CYAN,.28*a))
	if not detail:
		c.draw_polyline(pts,Color(CYAN,.78*a),5*size,true)
		c.draw_polyline(pts,Color(PEARL,a),2.25*size,true)
		return pts
	for layer in [[18,.07,"259cff"],[9,.32,"0976da"],[5,.88,"2eb6ff"],[2.45,1,"edffff"]]:
		c.draw_polyline(pts,Color(Color(layer[2]),a*layer[1]),layer[0]*size,true)
	if size<.6: return pts
	for i in range(3,n,7):
		var peak = pow(.5+.5*sin(t*16+i),2)
		if peak*a<.06:continue
		var d = (delta.normalized()*.76+normal*signf(sin(i*3.1)))*(.48+h(i))
		bolt(c,pts[i],pts[i]+d*(65+noise(i,t*5)*32)*reach,t,a*peak*.92,.4,i)
		c.glow(pts[i],36,Color(CYAN,.4*a*peak))
	# Detached filaments follow the parent path, never an unrelated straight chord.
	for j in 4:
		var u = fposmod(t*1.9+j*.25,1.0)
		var first = int(u*(n-18))
		var strand = PackedVector2Array()
		for i in 19:
			var bend = sin(i*PI/18)*(13+6*sin(i*.44+t*15+j))
			strand.append(pts[first+i]+normal*bend*reach*(-1 if j%2 else 1))
		c.draw_polyline(strand,Color(CYAN,.61*a*sin(u*PI)),1.25,true)
		c.glow(strand[10],19,Color(CYAN,.52*a*sin(u*PI)))
	var index = int(fposmod(t*2.95,1)*n)
	for k in range(maxi(0,index-8),index):
		c.ln(pts[k],pts[k+1],Color(PEARL,a*(1.0-(index-k)*.1)),5.5)
	c.glow(pts[index],43,Color(CYAN,a*.65))
	return pts

func explosion(c,dst,age,strength,detail=true,flash=true,opacity=1.0):
	if age<0 or age>2.0: return
	var pressure = 1.0-exp(-7*age)
	for i in (13 if detail else 4):
		var prev = dst
		for k in range(0,7,1 if detail else 3):
			var phase = i*2.4+h(i+k)*.19
			var v = dst+Vector2(cos(phase),sin(phase)*.26)*(k+1)*31*pressure*strength
			var a = opacity*strength*(1.0-k/7.0)*(1.0-smoothstep(.36,1.86,age))
			if detail:c.ln(prev,v,Color(Color("451f1d"),a),7)
			c.ln(prev,v,Color(FLARE,a),2.4)
			prev=v
	c.glow(dst,340*strength,Color(HOT,opacity*strength*.77*(1.0-smoothstep(.18,1.31,age))),.22)
	for i in (3 if age<.55 else 0):
		var r = (240+i*64)*pressure*strength
		c.draw_set_transform(dst,0,Vector2(1,.18))
		Brush.rim(c,Vector2.ZERO,r,.2+i*2,2.92+i*2,14,Color(FLARE,.85*opacity*(1.0-smoothstep(.04,.55,age))))
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
	for i in (17 if detail else 0):
		var sign_x = -1 if i%2==0 else 1
		var offset = Vector2(sign_x*(125+179*h(i))*pressure,-age*52*h(i))
		Brush.fragment(c,"smoke",dst+offset*strength,i*2.4,(52+75*h(i+.7))*pressure,Color(.85,.67,.52,.73*opacity*strength*(1.0-smoothstep(.12,1.04,age))))
	# Independent smoke caps open up as they rise, leaving the contact point clear.
	for i in (14 if detail else 3):
		var u = age-.08-.27*h(i)
		if u<0: continue
		var a = opacity*envelope(u,0,.15,.41+h(i+.6)*.2,.98+h(i*8)*.54)
		var drift = Vector2((h(i+3)*2-1)*(99+u*119),-55-(112+h(4*i)*147)*u)
		var pos = dst+drift*strength
		Brush.fragment(c,"smoke",pos,sin(i*62)*.62,(94+123*h(i+2))*strength*(.58+.58*u),Color(.56,.39,.36,a*.78))
		if u>.28:
			var peel = Vector2(sin(i*17)*98,-121)*(u-.28)*strength
			Brush.fragment(c,"smoke",pos+peel,i*.64,97*strength,Color(.98,.78,.59,a*.75*smoothstep(.28,.47,u)))
		if u>.43:
			Brush.fragment(c,"smoke",pos+Vector2(42*sin(i),-68*u),i,75,Color(.8,.65,.56,a*.5))
	for i in (15 if detail else 5):
		var u = age-.115*h(i)
		if u<0 or u>.77: continue
		var a = opacity*envelope(u,0,.06,.14,.38+.39*h(i+1.2))
		if a<.01:continue
		var d = Vector2.from_angle(-PI*.5+sin(i*7)*1.17)
		var v = dst+d*(45+167*h(i+1))*strength*(1-exp(-11*u))+Vector2(0,-u*117*strength)
		var size = strength*(111+h(i*.5)*154)*a**.45
		# A wider dark skirt and a faster gold tongue separate as the blast cools.
		if a>.05:
			Brush.fragment(c,"flame",v-d*size*.14,d.angle()+PI*.5-u*.6,size*.83,Color(1,.49,.24,a*.8))
			c.glow(v-d*size*.22,size*.32,Color(FLARE,a*.66))
		Brush.fragment(c,"flame",v,d.angle()+PI*.5+u*sin(i)*.85,size,Color(1,.72+.27*a,.56,a))
		c.glow(v,size*.47,Color(HOT,a*.44))
	var hot = opacity*strength*(1-smoothstep(.09,.5,age))*(1.0 if flash else .17)
	var core = dst+Vector2(0,-51*strength)
	c.glow(core,164,Color(FLARE,.83*hot))
	for i in ((22 if detail else 6) if hot>.005 else 0):
		var d = Vector2.from_angle(-.10-2.91*h(i))
		var v = core+d*(48+173*h(i+.51))*pressure*strength
		Brush.shard(c,core-d*9,v,8+h(i)*18,Color(Color("ff7930"),hot))
		Brush.shard(c,core,v.lerp(core,.24),6+h(i)*7,Color(Color("ffe898"),hot))
	c.glow(core,83,Color(PEARL,hot))
	for i in (31 if detail else 0):
		var d = Vector2.from_angle(-.1-h(i)*2.94)
		var u = age-.04*h(i)
		if u<=0 or u>.94: continue
		var v = dst+d*((205+447*h(i+4))*u)*strength+Vector2(0,485*u*u)
		if v.y>dst.y+4: continue
		var col = FLARE.lerp(Color("4d2f32"),smoothstep(.09,.49,u))
		Brush.shard(c,v,v+Vector2.from_angle(i+u*10)*(6+h(i*4)*16),4,Color(col,opacity*(1.0-smoothstep(.38,.91,u))))
	if detail:
		sparks(c,dst,age,FLARE,48,strength*opacity,-PI*.5,2.93,652*strength,470)
		sparks(c,dst+Vector2(0,-78*strength),age-.17,FLARE,26,strength*opacity,-PI*.5,2.83,430*strength,335)
	if flash:
		star(c,dst+Vector2(0,-68*strength),FLARE,157*strength,opacity*(1.0-smoothstep(.04,.25,age)),-.18)

func heal(c,foot,t,p,front,scale=1.0,detail=true):
	var origin = foot
	c.draw_set_transform(origin,0,Vector2.ONE*scale)
	foot = Vector2.ZERO
	if not front:
		c.glow(foot,298,Color(MINT,.57*p),.19)
		c.glow(foot+Vector2(0,-227),258,Color(MINT,.26*p),1.28)
		c.draw_set_transform(origin,0,Vector2(1,.2)*scale)
		for i in range(0,5,1 if detail else 2):
			var angle = i*1.3+t*1.3
			Brush.rim(c,Vector2.ZERO,194+12*sin(t*5+i),angle,angle+1.19,7,Color(MINT,p))
			Brush.rim(c,Vector2.ZERO,164,angle-.31,angle+.54,4,Color(PEARL,p))
		c.draw_set_transform(origin,0,Vector2.ONE*scale)
	var strands = 6 if scale==1.0 else 3
	for i in strands:
		# The spiral widens below the knees. Its front threads thin near the torso.
		var prev = foot
		var steps=73 if detail else 22
		for k in steps+1:
			var u = float(k)/steps
			var a = 5.2*u-t*3.6+i*TAU/strands+.12*sin(t*3.4+8*u+i)
			var radius = (184-45*u+22*sin(a*2+t*4+i))*(1-.29*sin(u*PI))
			var v = foot+Vector2(cos(a)*radius,31*sin(a)-u*434+sin(u*16+i+t*5)*9)
			if k>0 and (sin(a)>0)==front:
				var fade = maxf(0,sin(PI*u))**.65*(.64+.36*sin(7*u-6*t+i))
				if front: fade *= .16+.84*smoothstep(35,124,absf(v.x-foot.x))
				var light = fade*p
				var w = fade*(9+4*cos(i*9.0))
				if detail:c.ln(prev,v,Color(Color("158571"),light*.54),w+5)
				c.ln(prev,v,Color(MINT,light),w+.8)
				if detail:c.ln(prev,v,Color(Color("edffbe"),light),w*.23+.6)
				if detail and k%7==2:
					var side = Vector2.from_angle(a+sin(i))*(20+14*sin(t*4+i))
					Brush.shard(c,v,v+side+Vector2(0,-21),4.5,Color(MINT,light))
					c.glow(v,27,Color(MINT,light*.51))
			prev = v
	for i in (58 if detail else 0):
		if (i%3==0)!=front: continue
		var u = fposmod(h(i)+t*(.39+h(i*9)*.32),1)
		var side = -1 if i%2 else 1
		var pos = foot+Vector2(side*(76+h(i+2)*137+21*sin(i+t*5)), -u*501)
		var vis = p*sin(u*PI)
		c.glow(pos,16,Color(MINT,vis*.64))
		if i%4==0: star(c,pos,MINT,8+7*h(i),vis,.14)
		else: Brush.shard(c,pos,pos+Vector2(4*sin(i+3*t),-7-16*h(i)),2.6,Color(Color("caffba"),vis))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
