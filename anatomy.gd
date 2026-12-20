extends "res://ink.gd"
const BLOOD=Color("952637")
const FLESH=Color("d45042")
const STEEL=Color("637276")
const IVORY=Color("d8c5a3")
const U=Vector2.ZERO
func core(p,r,c):
	disk(p,r+6,I)
	ring(p,r+2,G,2)
	disk(p,r,c.darkened(.5))
	ring(p,r*.76,c,3)
	disk(p,r*.41,P)
	glow(p,r*3.3,Color(c,.63))
func foot(hip,knee,heel,size,side):
	piston(hip,knee,29*size)
	piston(knee,heel,21*size)
	gear(knee,21*size,10,I)
	rivet(knee,11*size)
	var base=heel+Vector2(side*7,7)
	ln(heel,base+Vector2(side*25,4),I,28*size)
	ln(heel+Vector2(0,-4),base+Vector2(side*25,0),BR,14*size)
	ln(heel+Vector2(0,-9),base+Vector2(side*24,-5),G,3*size)
func hunter(p,t,hurt,attack):
	var tilt=sin(t*3.2)
	draw_set_transform(p)
	foot(Vector2(0,-79),Vector2(39,-55),Vector2(29,-14),.78,1)
	foot(Vector2(-15,-80),Vector2(-31,-52),Vector2(-57,-15),.9,-1)
	draw_set_transform(p+Vector2(-hurt*28+attack*25,tilt*4),-.08*hurt+.06*attack)
	for j in 3:
		var y=-148+j*10
		var tail=-110-j*25
		shape([-6,y,-64,y-12,tail,y+16*tilt+j*18,tail+34,y+18+j*14,-66,y+6,-10,y+20],Color("0a766f").lightened(j*.08),I,2)
		ln(Vector2(-70,y),Vector2(tail+25,y+13*tilt+j*16),A,1)
	piston(Vector2(-33,-144),Vector2(-10,-71),17)
	for j in 5:
		var y=-135+12*j
		shape([-28,y,-3,y+2,21,y-4,12,y+9,-3,y+11,-26,y+6],IVORY,I,2)
	piston(Vector2(-21,-124),Vector2(-47,-93),15)
	gear(Vector2(-39,-140),26,12,BR,t*.35)
	core(Vector2(-39,-140),12,A)
	shape([-44,-164,-29,-196,6,-208,39,-191,28,-178,35,-165,13,-147,-18,-149],IVORY)
	shape([-23,-164,19,-187,42,-182,26,-157,9,-143],B)
	shape([-35,-182,-69,-229,-40,-215,-9,-183],IVORY)
	shape([2,-197,-4,-239,13,-213,18,-191],P)
	shape([-39,-172,12,-194,44,-190,39,-179,7,-174,-19,-150],P)
	shape([9,-165,36,-174,24,-162,12,-159],A,I,1)
	glow(Vector2(24,-166),38,Color(A,.64))
	for j in 3:
		ln(Vector2(5+8*j,-157-j*2),Vector2(11+8*j,-147-j*2),G,4)
	shape([-36,-151,-3,-141,25,-152,17,-131,-24,-134],Color("117f79"))
	ln(Vector2(-30,-150),Vector2(7,-141),A,3)
	piston(Vector2(-5,-125),Vector2(33,-94),19)
	gear(Vector2(-8,-125),24,11,I)
	core(Vector2(-8,-125),12,A)
	piston(Vector2(30,-96),Vector2(75,-122),22)
	for d in [-1,1]:
		var s=d*(1-attack*.6)
		shape([62,-124+s*6,84,-124+s*28,126,-124+s*26,143,-124+s*5,115,-124+s*13,94,-124+s*12,73,-124+s*1],G)
		ln(Vector2(99,-124+s*25),Vector2(124,-124+s*25),H,3)
	rivet(Vector2(72,-122),10)
	draw_set_transform(U)

func warden(p,t,hit,windup,open):
	var w=windup
	draw_set_transform(p)
	for d in [-1,1]:
		foot(Vector2(d*50,-119),Vector2(d*95,-85),Vector2(d*101,-30),1.94,d)
		for i in 3:
			var y=-93+i*19
			shape([d*62,y,d*122,y-18,d*135,y+8,d*88,y+22],BR)
			ln(Vector2(d*67,y),Vector2(d*122,y-15),G,4)
			rivet(Vector2(d*107,y+2),5)
	draw_set_transform(p+Vector2(hit*32+w*23,4*sin(t*2)+w*9),hit*.10-w*.06)
	var q=Vector2(0,-232)
	gear(q,165,32,I,t*.08)
	ring(q,151,BR,12)
	ring(q,145,G,3)
	for i in 26:
		var n=Vector2.from_angle(i*TAU/26+t*.08)
		ln(q+n*125,q+n*145,Color("be6641"),7)
	for d in [-1,1]:
		var x=101*d
		piston(Vector2(x,-240),Vector2(x+d*28,-362),35)
		ln(Vector2(x+d*19,-345),Vector2(x+d*37,-350),R,7)
		glow(Vector2(x+d*30,-360),58,Color(R,.44))
		shape([0,-85,d*94,-125,d*147,-252,d*66,-308,0,-299],B)
		for i in 5:
			var y=-226+i*29
			var a=123-i*9
			shape([d*10,y+8,d*a,y-33,d*(a-13),y+11,d*27,y+34],BR,I,5)
			ln(Vector2(d*12,y+11),Vector2(d*(a-4),y-28),G,5)
			rivet(Vector2(d*(a-28),y),7)
		shape([d*73,-254,d*113,-316,d*175,-305,d*198,-257,d*169,-215,d*132,-226],Color("59342a"),I,6)
		ln(Vector2(d*116,-310),Vector2(d*169,-300),H,5)
		for j in 3:
			rivet(Vector2(d*(116+j*22),-279+4*j),6)
	gear(Vector2(0,-176),72,19,I,-t*.25)
	ring(Vector2(0,-176),57,G,5)
	core(Vector2(0,-176),45 if open else 32,R)
	if not open:
		for i in range(-2,3):
			ln(Vector2(12*i,-219),Vector2(12*i,-132),I,6)
	shape([-70,-304,-44,-359,17,-370,71,-338,68,-275,17,-224,-40,-237],Color("61422f"),I,7)
	for d in [-1,1]:
		shape([d*37,-336,d*78,-367,d*76,-425,d*109,-385,d*101,-336,d*54,-298],G,I,5)
		ln(Vector2(d*78,-415),Vector2(d*82,-365),H,4)
		shape([d*8,-295,d*71,-320,d*58,-260,d*13,-227],IVORY,I,5)
		for i in 3:
			ln(Vector2(d*(13+13*i),-275-3*i),Vector2(d*(12+11*i),-245-i*9),I,5)
	shape([-74,-313,-45,-356,-11,-348,2,-390,19,-348,61,-338,76,-302,4,-280],G,I,5)
	shape([-66,-310,-34,-304,0,-299,63,-315,28,-280,-33,-284],I)
	shape([-60,-304,-12,-296,23,-299,52,-306,18,-288,-29,-290],R,I,0)
	glow(Vector2(-7,-297),80,Color(R,.7),.57)
	ln(Vector2(-41,-350),Vector2(-60,-321),H,4)
	rivet(Vector2(3,-321),12)
	draw_set_transform(U)

func shield(p,scale_factor,angle,nails,shine):
	draw_set_transform(p,angle,Vector2.ONE*scale_factor)
	gear(U,108,20,I)
	disk(U,96,BR)
	ring(U,92,G,7)
	ring(U,77,I,9)
	for i in 12:
		var d=Vector2.from_angle(i*TAU/12)
		rivet(d*84,4)
		ln(d*42,d*71,G,5)
	shape([0,-111,69,-66,64,19,43,86,0,128,-43,86,-64,19,-69,-66],B,G,6)
	shape([0,-92,50,-54,43,23,0,104,-43,23,-50,-54],BR,I,4)
	shape([0,-92,0,102,-43,23,-50,-54],G,I,0)
	shape([0,-66,29,-29,0,69,-29,-29],I,G,4)
	for i in 3:
		core(Vector2(0,25*i-34),7,H if i<nails else B)
	if shine>0:
		arc(U,127,-1.37,1.37,A,7)
		glow(U,180,Color(A,shine*.57))
	draw_set_transform(U)
func auger(p,rotation_angle,length,size,phase,ripped,allied):
	draw_set_transform(p,rotation_angle,Vector2(length/270.0,size))
	var c=A if allied else R
	var tip=Vector2(270,0)
	var turn=fposmod(phase,1)
	shape([0,-38,74,-61,213,-24,270,0,213,24,74,61,0,38],BLOOD,I,6)
	for i in range(9):
		var z=i/9.0
		var x=30+z*212
		var r=55*(1-z*.88)
		ln(Vector2(x,-r*.75),Vector2(x+20,r*.7),FLESH,7)
		ln(Vector2(x,-r*.6),Vector2(x+30,r*.1),Color("ff9160"),3)
	# Tapered steel flutes. Each strip follows the visible half of a helix.
	shape([62,-47,270,0,62,47],Color("392331"),I,3)
	for i in range(10):
		var h=sin((i/10.0-.5)*PI)
		var k=sin(((i+1)/10.0-.5)*PI)
		shape([63,h*46,269.5,h*.11,269.5,k*.11,63,k*46],M.lerp(I,i*.086),I,0)
	for j in range(-1,7):
		var prev=Vector2.ZERO
		var prev_w=0.0
		for i in 17:
			var theta=(i/16.0-.5)*PI
			var u=(j+turn+theta/TAU)/5.6
			var x=clampf(63+u*207,63,269.9)
			var thick=(270-x)/207.0
			var edge=Vector2(x,sin(theta)*thick*59)
			var width=thick*16
			if i>0 and x>prev.x:
				var tint=BR.lerp(IVORY,.53+.42*cos(theta+.94))
				draw_colored_polygon(PackedVector2Array([prev,edge,edge+Vector2(width,0),prev+Vector2(prev_w,0)]),tint)
				ln(prev,edge,I,2.3)
				ln(prev+Vector2(prev_w,0),edge+Vector2(width,0),H if i<10 else BR,2)
			prev=edge
			prev_w=width
	for i in range(3):
		var x=5+i*31
		var r=48+i*7
		if ripped<=i:
			shape([x-7,-r,x+10,-r-3,x+19,0,x+10,r,x-6,r,x+2,0],G,I,4)
			ln(Vector2(x-4,-r+4),Vector2(x+7,-r+2),H,5)
			rivet(Vector2(x+10,0),7)
		else:
			ln(Vector2(x,-r*.8),Vector2(x+6,r*.7),c,3)
	ln(Vector2(14,-10),Vector2(24,5),P,4)
	draw_set_transform(p,rotation_angle,Vector2.ONE*minf(size,length/270.0))
	gear(U,44,13,I,phase)
	core(U,23,c)
	rivet(Vector2(18,-27),6)
	ln(Vector2(13,-34),Vector2(23,-20),P,2)
	draw_set_transform(U)
