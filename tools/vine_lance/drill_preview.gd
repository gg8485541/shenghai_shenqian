extends "res://tools/vine_lance/preview.gd"

const Rotor=preload("res://tools/vine_lance/rotor.gd")
const MECH_CUES=[
	[-.70,"pin",-11.,.81,-.43],[-.52,"attach",-7.,1.14,-.44],
	[-.37,"steam_vent",-15.,1.44,-.41],[.02,"pin",-10.,1.18,-.42],
	[.22,"block",-10.,1.56,-.35],[.61,"steam_vent",-10.,1.32,-.32],
	[HIT,"pierce",-5.,.98,.21],[.79+STOP,"limb_break_mech",-6.,1.04,.43],
	[.99+STOP,"shield_break",-10.,1.26,.37],[1.16+STOP,"reverse",-12.,1.02,.06],
	[1.70+STOP,"steam_vent",-16.,1.58,-.35],[2.02+STOP,"pin",-12.,1.23,-.44],
	[2.32+STOP,"attach",-10.,1.31,-.44]]

func configure_loadout():
	hunter=Rotor.new()
	title="圣骸深潜    /    双刃旋钻"
	lead=1.16
	duration=4.2
	cues=MECH_CUES

func _process(dt):
	super._process(dt)
	var t:=action_time()
	var speed:=Rotor.power(t)
	sfx.spin(speed if not paused and speed>.015 else -1.)

func draw_impact():
	var t:=action_time()
	for mark in [-.52,.22,2.31]:
		if t>=mark and t<mark+.135:
			var pos:Vector2=hunter.hub+Vector2(6.,-53.)
			jet(pos,t-mark,17,-1.,.59)
			if mark==.22:jet(hunter.hub+Vector2(14.,60.),t-mark,13,1.,.48)
	for vent in [-.38,1.70]:
		if t<vent or t>vent+.43:continue
		for i in 19:
			var k:=fposmod(i*.73,1.)
			var age:float=t-vent-.004*i
			if age<0.:continue
			var pos:Vector2=hunter.hub+Vector2(-37.,-26.)+Vector2(-140.-k*152.,-340.+k*223.)*age
			sparks.glow(pos,18.+131.*age,Color(.74,.88,.93,.19*(1.-smoothstep(.01,.354,age))),.74)
	if t>=HIT:
		var age:=t-HIT
		burst(Vector2(1018.,409.),age,false)
		# Sweep cutting sparks up and down the armor in sync with the rotor.
		for i in 8:
			var cut:=HIT+i*.053
			var a:=t-cut
			if a<0. or a>.33:continue
			var pos:=Vector2(1034.+95.*smoothstep(.74,.90,cut)+20.*sin(i*1.73),402.+93.*cos(Rotor.spin_angle(cut)))
			jet(pos,a,16,1. if i%2==0 else -1.,1.)
		if age<.47:
			sparks.glow(Vector2(1044.+95.*smoothstep(.74,.90,t),407),114.,Color(1.,.31,.03,.4*(1.-smoothstep(.28,.47,age))),1.54)
	if t>.60 and t<1.71:
		for i in 25:
			var a:=t-.6-.018*i
			if a<0. or a>.58:continue
			var k:=fposmod(i*19.572,1.)
			var p:=Vector2(275.+k*225.-a*214.,731.-a*(64.+123.*k))
			sparks.glow(p,39.+a*132.,Color(.75,.89,.98,.23*(1.-smoothstep(0.,.58,a))),.60)

func jet(p:Vector2,age:float,count:int,side:float,amount:float):
	var intensity:=1.-smoothstep(.0,.115,age)
	sparks.glow(p,103.*amount,Color(1.,.64,.16,.92*intensity))
	sparks.glow(p,48.*amount,Color(1.,.95,.78,intensity))
	for j in count:
		var k:=fposmod(j*13.377+.27,1.)
		var vel:=Vector2(cos(7.*j)*.85-.42,side*(.5+k))*(445.+k*356.)*amount
		var u:=age+.008
		var pos:=p+vel*u+Vector2(0,740.*u*u)
		var alpha:=1.-smoothstep(.014,.10+.20*k,age)
		if alpha<.03:continue
		var end:=pos-(vel+Vector2(0,1480.*u))*(.009+intensity*.035)
		sparks.ln(end,pos,Color(1.,.34,.04,.68*alpha),4.8*amount)
		sparks.ln(end,pos,Color(1.,.93,.64,alpha),1.9*amount)

