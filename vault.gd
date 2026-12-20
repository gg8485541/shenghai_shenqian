extends "res://ink.gd"
# Static painted strata of the sluice.
func _draw():
	var rng=RandomNumberGenerator.new()
	rng.seed=327
	rect(-60,-60,1720,1020,Color("0a111a"))
	glow(Vector2(720,370),990,Color("456360"),.69)
	for i in 37:
		var x=i*48-60
		var y=rng.randf_range(120,420)
		rect(x,y,42,560,Color("243943"))
		rect(x+3,y+6,5,420,Color("476062"))
		shape([x,y,x+21,y-72,x+42,y],Color("23373a"),I,0)
		for j in 3:
			rect(x+12+j*8,y+22,4,43,Color("647a6a"))
	for x in [190,550,1050,1410]:
		for i in 5:
			var dx=x+i*26-55
			var y=175+abs(i-2)*54
			rect(dx,y,21,490,Color("192b33"))
			rect(dx+2,y+5,3,450,Color("446364"))
			rect(dx,y+40,21,7,B)
		for r in [96,111,125]:
			arc(Vector2(x,390),r,PI,TAU,Color("182931"),8)
			for d in [-1,1]:ln(Vector2(x+d*r,390),Vector2(x+d*r,665),B,7)
	var o=Vector2(795,370)
	for r in [342,288,211]:
		gear(o,r,58,Color("17232a"))
		ring(o,r*.92,Color("53605a"),3)
	for i in 32:
		var u=Vector2.from_angle(i*TAU/32)
		ln(o+u*130,o+u*306,Color("192933"),9)
		ln(o+u*225,o+u*242,Color("92825d"),4)
	disk(o,188,Color("14232b"))
	ring(o,185,Color("9d8153"),4)
	for r in [174,158,98,84]: ring(o,r,Color("58605a"),2)
	for i in range(-5,6):
		var h=sqrt(157*157-i*i*784)
		ln(o+Vector2(28*i,-h),o+Vector2(28*i,h),Color("263c40"),14)
	for d in [-1,1]:
		for i in 4:
			ln(o+Vector2(12*d,-98+i*52),o+Vector2(122*d,-40+i*41),B,16)
	shape([795,198,838,370,795,536,752,370],B,Color("807351"))
	shape([795,228,808,370,795,503,782,370],Color("c4be88"),I,0)
	glow(o,182,Color("68dac399"),1.45)
	for x in [370,1222]:
		for i in range(6):
			var xx=x-96+i*35
			rect(xx,-45,33,670,Color("122029"))
			rect(xx+4,-45,5,670,Color("2b393a"))
			for y in [120,165,430,570]:
				rect(xx,y,33,12,Color("10171b"))
				rect(xx,y,33,2,Color("625440"))
		for y in [60,490,565]:
			cut(x-123,y,248,33,I,Color("564b3c"))
	for side in [-1,1]:
		var x=800+side*770
		for j in 9:
			var start=Vector2(x-side*j*16,-50)
			var dest=Vector2(x-side*(185+j*22),490-j*54)
			ln(start,dest,I,42)
			ln(start,dest,Color("2f3230"),18)
		for j in 5:
			var top=Vector2(x-side*(100+j*71),-50)
			for i in range(26-j*4):
				var pos=top+Vector2(side*i*3,22*i)
				arc(pos,13,0,TAU,I,6)
				arc(pos,13,3.2,4.5,Color("53605b"),2)
		for j in 2:
			var xx=x-side*(95+220*j)
			shape([xx-45,0,xx+48,0,xx+36,225,xx+22,210,xx,281,xx-10,241,xx-37,275],Color("4f2225"),I,0)
			ln(Vector2(xx,0),Vector2(xx,201),Color("98674a"),2)
			shape([xx,86,xx+18,145,xx,184,xx-18,145],Color("742c27"),Color("966144"),2)
	for i in 18:
		var x=i*106-90
		rect(x,548,16,150,Color("121e25"))
		ln(Vector2(x,579),Vector2(x+106,579),I,5)
		ln(Vector2(x,599),Vector2(x+106,599),I,3)
		if i%2==0:
			disk(Vector2(x+8,546),12,I)
			disk(Vector2(x+8,546),6,H)
			glow(Vector2(x+8,546),82,Color("ff823b99"))
	for x in range(-100,1850,150):
		glow(Vector2(x,645),270,Color("57787266"),.38)
	rect(-60,655,1720,310,Color("10171d"))
	for i in range(-12,13):
		var x=800+i*84
		shape([x,657,x+83,657,x+85+i*10,724,x+i*10,724],Color("293337"),I,3)
		ln(Vector2(x,660),Vector2(x+80,660),Color("727064"),3)
		rivet(Vector2(x+39+i*7,708),4)
		rect(x,735,79,9,BR)
		rect(x+8,737,63,2,G)
		for j in 12:
			var v=Vector2(x+rng.randf_range(0,85),rng.randf_range(662,716))
			ln(v,v+Vector2(rng.randf_range(2,37),0),Color("111419aa"),2)
	for i in 72:
		var x=rng.randf_range(0,1600)
		var y=rng.randf_range(0,620)
		ln(Vector2(x,y),Vector2(x+12,y+70),Color("adedd711"),1)
	for i in 80:
		rect(-50,i*3-40,1700,3,Color(.01,.03,.05,(80-i)*.012))
		rect(-50,680+i*3,1700,3,Color(.01,.03,.05,minf(1,i*.024)))
