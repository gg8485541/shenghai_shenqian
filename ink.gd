extends Node2D
const I=Color("090e13")
const BLACK=Color("05090d")
const G=Color("d4a25e")
const H=Color("ffdf95")
const BR=Color("885032")
const M=Color("354450")
const B=Color("19242c")
const P=Color("f2e6cc")
const A=Color("5df7eb")
const R=Color("ff6247")
const W=Color("ffe7b8")

var light:GradientTexture2D
func _init():
	light=GradientTexture2D.new()
	light.width=128
	light.height=128
	light.fill=GradientTexture2D.FILL_RADIAL
	light.fill_from=Vector2(.5,.5)
	light.fill_to=Vector2(1,.5)
	var g=Gradient.new()
	g.offsets=PackedFloat32Array([0,.18,.55,1])
	g.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.66),Color(1,1,1,.16),Color.TRANSPARENT])
	light.gradient=g
func glow(p,r,c,stretch=1.0):
	var size=Vector2(r,r*stretch)
	draw_texture_rect(light,Rect2(p-size,size*2),false,c)
func ln(a,b,c,w=2.0):
	draw_line(a,b,c,w,true)
func rect(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),c)
func disk(p,r,c):
	draw_circle(p,r,c,true,-1,true)
func ring(p,r,c,w=2.0):
	draw_arc(p,r,0,TAU,64,c,w,true)
func arc(p,r,a,b,c,w=2.0):
	draw_arc(p,r,a,b,34,c,w,true)
func shape(xy:Array,c,edge=I,width=3.0):
	var points=PackedVector2Array()
	for i in range(0,xy.size(),2):
		points.append(Vector2(xy[i],xy[i+1]))
	draw_colored_polygon(points,c)
	if width>0:
		points.append(points[0])
		draw_polyline(points,edge,width,true)
func gear(p,r,n,c,angle=0.0):
	ring(p,r*.87,c,r*.16)
	for i in n:
		var axis=Vector2.from_angle(angle+i*TAU/n)
		ln(p+axis*r*.86,p+axis*r*1.04,c,r*2.9/n)
func rivet(p,r=6.0):
	disk(p,r+2,I)
	disk(p,r,G)
	disk(p+Vector2(-1,-1),r*.65,BR)
	ln(p-Vector2(r*.55,1),p+Vector2(0,-r*.5),H,1.5)
func piston(a,b,w):
	var d=(b-a).normalized()
	var k=d.orthogonal()
	ln(a,b,I,w+6)
	ln(a,b,M,w)
	ln(a+k*w*.31,b+k*w*.31,Color("98a49d"),w*.12)
	ln(a,a.lerp(b,.54),BR,w+2)
	ln(a+k*w*.27,a.lerp(b,.54)+k*w*.27,G,w*.28)
	for f in [.08,.49,.56,.93]:
		var p=a.lerp(b,f)
		ln(p-k*w*.58,p+k*w*.58,I,6)
		ln(p-k*w*.53,p+k*w*.53,G,2)
func cut(x,y,w,h,base,stroke,bevel=10):
	shape([x+bevel,y,x+w,y,x+w,y+h-bevel,x+w-bevel,y+h,x,y+h,x,y+bevel],base,stroke,1.6)
