extends RefCounted

static func burst(sparks,p:Vector2,age:float,exit_side:bool,compact:=false):
	if age<0. or age>.56:return
	var power:=1.-smoothstep(.01,.18,age)
	var dir:=1. if exit_side else -1.
	sparks.glow(p,174.*power,Color(1.,.17,.035,.68*power),.79)
	sparks.glow(p,108.*power,Color(1.,.86,.46,.93*power),.36)
	for j in (13 if compact else 44):
		var k:=fposmod(13.733*j,1.)
		var theta:=sin(j*71.32)*1.22
		var v:=Vector2(dir*cos(theta),sin(theta))*(350.+970.*k)
		var u:=age+.016
		var pos:=p+v*u+Vector2(0,725.*u*u)
		var amp:=1.-smoothstep(.025,.2+.35*k,age)
		var color:=Color("ffd57e") if j%3 else Color("ff6647")
		var d:=(v+Vector2(0,1450.*u)).normalized()
		var width:=(1.7+3.4*k)*amp
		if width<.62:continue
		var reach:=2.+(7.+111.*power)*k
		sparks.draw_colored_polygon(PackedVector2Array([pos-d*reach,pos+d.orthogonal()*width,pos+d*width*2.,pos-d.orthogonal()*width]),Color(color,amp))
		if j%2==0:sparks.glow(pos,width*5.,Color(1.,.3,.02,.6*amp))
	if power>.01 and not compact:
		sparks.draw_set_transform(p,-.08,Vector2(.27,1.))
		sparks.arc(Vector2.ZERO,47.+142.*(1.-power),-.7,4.5,Color(1.,.84,.53,power),7.*power)
		sparks.draw_set_transform_matrix(Transform2D.IDENTITY)
