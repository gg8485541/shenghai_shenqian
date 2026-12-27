extends RefCounted
# 独立的表现时钟。只保留一个主事件，局部断口与打断可并存，不改战斗时钟或随机序列。
const PRIORITY={"borrow":1,"counter":2,"perfect":3,"finish":4,"reversal":5}
const LIFE={"borrow":0.38,"counter":0.42,"perfect":0.88,"finish":0.85,"reversal":1.08}
var kind:=""
var part:=""
var age:=0.0
var source:=Vector2.ZERO
var marks:Array=[]
var wounds:Dictionary={}
var cooldown:=0.0
var fallen:=false
var fall_time:=0.0

func mark(key:String,idx:int,p:Vector2):
	if key=="break":wounds[idx]=p
	for m in marks:
		if m.idx==idx and m.age<0.08:
			if key=="break":m.p=p
			m.stopped=m.stopped or key=="interrupt"
			return
	if marks.size()>=4:marks.pop_front()
	marks.append({"idx":idx,"p":p,"age":0.0,"stopped":key=="interrupt"})

func start(key:String,title:String,p:Vector2)->bool:
	if key=="perfect" and cooldown>0:key="borrow"
	if fallen or (kind!="" and PRIORITY[kind]>PRIORITY[key]):return false
	if kind==key and age<0.18:return false
	kind=key
	source=p
	part=title
	age=0.0
	if kind=="perfect":cooldown=1.5
	if kind in ["finish","reversal"]:
		fallen=true
		marks.clear()
	return true

func advance(dt:float):
	cooldown=maxf(0.0,cooldown-dt)
	if fallen:fall_time+=dt
	for i in range(marks.size()-1,-1,-1):
		marks[i].age+=dt
		if marks[i].age>=0.48:marks.remove_at(i)
	if kind!="":
		age+=dt
		if age>=LIFE[kind]:kind=""

func speed()->float:
	if kind=="perfect":return lerpf(0.38,1.0,smoothstep(0.09,0.32,age))
	if kind in ["finish","reversal"]:return lerpf(0.28,1.0,smoothstep(0.12,0.41,age))
	return 1.0

func fall()->float:
	return smoothstep(0.18,0.92,fall_time)

func _spark(c,p:Vector2,tint:Color,a:float,size:float):
	c.glow(p,size*2.8,Color(tint,a*0.56))
	c.ln(p-Vector2(size,0),p+Vector2(size,0),Color(tint,a),2.0)
	c.ln(p-Vector2(0,size*0.54),p+Vector2(0,size*0.54),Color(tint,a),1.5)
	c.disk(p,2.6,Color(c.P,a))

func _trail(c,a:Vector2,b:Vector2,t:float,bend:float,col:Color,width:float):
	var head:=minf(1.0,t*1.45)
	var tail:=maxf(0.0,t*1.45-0.45)
	var prev:=a
	for i in 17:
		var f:=i/16.0
		var u:=lerpf(tail,head,f)
		var p:=a.lerp(b,u)+Vector2(0,-4.0*u*(1.0-u)*bend)
		if i>0:
			c.ln(prev,p,Color(col,f*0.28),width*2*f+1)
			c.ln(prev,p,Color(c.W,f*0.92),width*f+0.5)
		prev=p
	_spark(c,prev,col,1.0-smoothstep(0.75,1.0,t),14.0)

func _seal(c,caption:String,sub:String,tint:Color):
	var alpha:=smoothstep(0.01,0.12,age)*(1.0-smoothstep(LIFE[kind]-0.21,LIFE[kind],age))
	if alpha<=0:return
	var center:=Vector2(700,330)
	for idx in c.overhead_positions:
		var plate:Rect2=c._nameplate_rect(idx,c.overhead_positions[idx])
		if plate.grow(10).intersects(Rect2(center-Vector2(136,40),Vector2(272,99))):
			center=Vector2(562,346)
	center.y+=7*(1.0-smoothstep(0.0,0.19,age))
	var span:=111.0*smoothstep(0.0,0.23,age)
	c.glow(center,237,Color(c.BLACK,0.94*alpha),0.46)
	c.glow(center,172,Color(c.BLACK,0.76*alpha),0.42)
	for side in [-1,1]:
		var dir:=Vector2(side,0)
		var edge:=center+Vector2(0,19)
		c.ln(edge+dir*9,edge+dir*span,Color(tint,alpha*0.9),1.5)
		c.ln(edge+dir*38+Vector2(0,3),edge+dir*span*0.83+Vector2(0,3),Color(tint,alpha*0.42),1)
		_spark(c,edge+dir*span,tint,alpha,7.0)
	c.draw_set_transform(center+Vector2(0,19),PI/4,Vector2.ONE)
	c.draw_rect(Rect2(-4,-4,8,8),Color(tint,alpha))
	c.draw_set_transform(Vector2.ZERO)
	for line in [[caption,38,6,c.serif],[sub,18,46,c.font]]:
		var face:Font=line[3]
		var sz:int=line[1]
		var pos:=center+Vector2(-face.get_string_size(line[0],HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x/2,line[2])
		c.draw_string_outline(face,pos,line[0],HORIZONTAL_ALIGNMENT_LEFT,-1,sz,5,Color(c.BLACK,0.85*alpha))
		c.draw_string(face,pos,line[0],HORIZONTAL_ALIGNMENT_LEFT,-1,sz,Color(tint if sz==38 else c.P,alpha))

func draw(c,hand:Vector2):
	for m in marks:
		var p:Vector2=m.p+c.camera
		var t:float=m.age/0.48
		var tone:Color=c.A if m.stopped else c.H
		for j in 5:
			var angle:=j*TAU/5+t*0.55
			c.arc(p,15+64*sqrt(t),angle,angle+0.76*(1.0-t),Color(tone,1.0-t),2.8*(1.0-t)+0.5)
		if m.stopped and t<0.86:
			c.txt("打断",clampf(p.x,505,1540),maxf(224,p.y-58-26*t),20,c.A,1)
	if kind=="":return
	var tint:Color=c.A if kind in ["borrow","perfect"] else c.H
	var goal:Vector2=source+c.camera
	if kind in ["borrow","perfect"]:
		var t:=clampf(age/(0.34 if kind=="perfect" else 0.26),0.0,1.0)
		if t<1:_trail(c,goal,hand,t,86,tint,3.0)
		if t>0.67:
			var k:=smoothstep(0.67,1.0,t)
			c.ring(hand,12+29*k,Color(tint,(1.0-age/LIFE[kind])*0.82),2)
		if kind=="perfect":_seal(c,"完美夺招",part,tint)
		return
	var reverse:=kind in ["counter","reversal"]
	if reverse and age<0.21:
		_trail(c,hand,goal,0.57+age*2.0,24,tint,6)
		if age<0.105:
			c.ln(hand,goal,Color(tint,(1.0-age/0.105)*0.44),2)
	var u:=clampf(age/0.44,0.0,1.0)
	if u<1:
		var dir:=Vector2(0.84,-0.54)
		var reach:=42.0+166.0*sqrt(u)
		var opacity:=1.0-u
		if c.flash_on:c.glow(goal,152,Color(tint,opacity*0.42))
		for sign_x in [-1,1]:
			c.ln(goal+sign_x*dir*reach*u,goal+sign_x*dir*reach,Color(tint,opacity),4*opacity+1)
		for j in 12:
			var a:=j*TAU/12
			c.arc(goal,32+126*sqrt(u),a+0.04,a+0.39,Color(tint,opacity*0.8),2.5)
			if c.debris_on:
				var v:=Vector2.from_angle(a+0.1)
				var tip:Vector2=goal+v*reach*(0.68+0.24*sin(j*7.0))+Vector2(0,52*u*u)
				c.ln(tip-v*16*opacity,tip,Color(c.P,opacity),2)
	if fallen:
		_seal(c,"夺招反杀" if reverse else "首领击破",part,tint)
