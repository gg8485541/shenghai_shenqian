extends "res://combat_motion.gd"

func arc_attack(c,src,dst,t,p,combo):
	var charge = envelope(t,.06,.37,.42,.55)
	star(c,src,CYAN,38,charge,t*3)
	for i in 9:
		var v = src+Vector2.from_angle(t*3+i*2.4)*(91-70*charge)
		Brush.shard(c,v,v.lerp(src,.44),2.9,Color(CYAN,charge))
	if p>0:
		var end = src.lerp(dst,smoothstep(.39,.48,t))
		var main = bolt(c,src,end,t,p,1.0,7)
		if not combo:
			bolt(c,src,end,t*.77,p*.64,.51,49)
			for i in 3:
				var root = main[18+19*i]
				var tip = root+Vector2(46+27*i,-72 if i!=1 else 85)
				var pulse = .5+.5*sin(t*14+i*7)
				bolt(c,root,tip,t*.93,pulse*p,.37,89+i)
			for i in 2:
				var tip = dst+Vector2(104+25*i,-95+211*i)
				bolt(c,dst,tip,t,p*envelope(t,.49,.62,1.04+i*.21,1.39+i*.17),.5,65+8*i)
		star(c,src,CYAN,32,p,.4)
		star(c,end,CYAN,54+13*sin(t*28),p,-.23)
		c.glow(end,150,Color(CYAN,p*.34))
		c.glow(src.lerp(end,.5)+Vector2(0,151),285,Color(CYAN,p*.29),.12)
	for k in 3:
		sparks(c,dst,t-.48-.34*k,CYAN,9 if combo else 18,1.0,PI,4.1,342)

# The first contact sits on the carapace. Sample the same trajectory for detached sparks.
func sweep(t):
	var u = smoothstep(.47,1.6,t)
	return Vector2(1204-88*u,449+168*u)

func ray(c,src,dst,t,p,combo):
	var a = envelope(t,.04,.37,.45,.55)
	star(c,src,HOT,48,a,-.1)
	if a>0:
		for j in 3:
			var r = 52-37*a
			Brush.rim(c,src,r,t*5+j*TAU/3,t*5+j*TAU/3+1.8,2.6,Color(FLARE,a))
	if p>0:
		var aim = src.lerp(dst,smoothstep(.45,.50,t))
		var d = (aim-src).normalized()
		var n = d.orthogonal()
		for pair in [[38,.075],[21,.14],[11,.28],[6,.91]]:
			c.ln(src,aim,Color(HOT,p*pair[1]),pair[0])
		c.ln(src,aim,Color(Color("fff3c2"),p),2.7)
		for i in 13:
			var u = fposmod(t*1.55+h(i),1.0)
			var v = src.lerp(aim,u)+n*sin(i*5.7+8*t)*sin(PI*u)*15
			Brush.shard(c,v-d*minf(86,u*320),v,2,Color(FLARE,sin(PI*u)*p*.88))
		star(c,src,HOT,38,p,.08)
		star(c,aim,HOT,71,p,-.9)
		c.glow(aim,96,Color(HOT,p*.65))
		for i in 10:
			var v = aim+Vector2.from_angle(-.4+h(i)*2.1-1.4+sin(t*14+i)*.4)*(25+67*h(i+.5))
			Brush.shard(c,aim,v,4.6,Color(FLARE,p*.97))
	for i in 11:
		var launch = .5+.102*i
		var center = sweep(launch)
		var u = t-launch
		if u>=0 and u<.68:
			c.glow(center,39,Color(HOT,.78*(1-u/.68)))
			sparks(c,center,u,FLARE,4 if combo else 9,1,-.44,3.5,330,415)
func flight(src,dst,f):
	return Vector2(lerpf(src.x,dst.x,f**1.55),lerpf(src.y,dst.y,f)-296*4*f*(1-f))

func mortar(c,src,dst,t,combo):
	var launch = src+Vector2(-53,-38)
	var f = (t-.17)/.65
	if t<.48:
		star(c,launch,FLARE,58,envelope(t,.07,.16,.19,.38),-.85)
		sparks(c,launch,t-.17,FLARE,14,1,-1.3,1.4,242)
	if f>0 and f<1.26:
		for i in 23:
			var u = f-i*.012
			if u<0 or u>1: continue
			var v = flight(launch,dst,u)
			var p = 1.0-i/23.0
			c.glow(v,21+19*p,Color(HOT,p*.27))
			c.ln(v,flight(launch,dst,maxf(0,u-.013)),Color(FLARE,p*.88),8*p+1)
			if i%4==0:
				Brush.fragment(c,"smoke",v+Vector2(0,-i),i*.42,42,Color(.65,.57,.48,p*.55))
		if f<1:
			var pos = flight(launch,dst,f)
			c.disk(pos,14,Color("39191a"))
			c.disk(pos,10,FLARE)
			star(c,pos,FLARE,25,1,t*5)
	explosion(c,dst,t-.82,.68 if combo else 1.0)

func shield(c,center,t,p,front):
	var r = 261.0*(.85+.15*p+.012*sin(t*6))
	if not front:
		c.glow(center,r*1.44,Color(Color("6d39ed"),.65*p))
		c.glow(center+Vector2(0,233),294,Color(LILAC,.48*p),.16)
		for i in 33:
			var angle = TAU*h(i)+t*(.15+.27*h(i+3))
			var radius = r+4+h(i+.35)*(13+11*sin(t*4+i))
			var length = .11+.67*h(i+21)
			var a = p*(.55+.42*sin(4*t+i))
			var tip = center+Vector2.from_angle(angle)*radius
			Brush.rim(c,center,radius,angle,angle+length,5+13*h(i),Color(Color("7857e2"),a*.79))
			Brush.rim(c,center,radius+5,angle,angle+length*.7,3,Color(LILAC,a))
			star(c,tip,LILAC,6+h(i)*10,a,angle)
			c.glow(tip,48,Color(LILAC,.42*a))
		return
	for i in 9:
		var a = TAU*i/9-t*.46
		var w = .32+.14*sin(2*t+i)
		Brush.rim(c,center,r+2,a,a+w+.14,6,Color(Color("583daf"),p))
		Brush.rim(c,center,r,a+.03,a+w,3,Color(Color("b6efff"),p))
		var d = Vector2.from_angle(a-.08)
		var n = d.orthogonal()
		var pos = center+d*r
		c.draw_polyline(PackedVector2Array([pos-d*17,pos+n*8,pos+d*17,pos-n*8,pos-d*17]),Color(Color("efd296"),p),2,true)
		star(c,pos,LILAC,14,p,a)
	# A travelling contact runs around the right edge and breaks into flecks.
	var f = t-1.09
	if f>=0 and f<.87:
		var pos = center+Vector2.from_angle(-.29)*r
		sparks(c,pos,f,LILAC,24,p,0.0,3.4,312)
		star(c,pos,LILAC,89,p*(1.0-smoothstep(.03,.44,f)),.47)
		for sign_a in [-1,1]:
			var tip = -.29+sign_a*f*2.9
			Brush.rim(c,center,r-3,tip,tip+sign_a*.4,8,Color(PEARL,p*(1.0-smoothstep(.04,.69,f))))
