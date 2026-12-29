extends RefCounted
const Brush=preload("res://combat_brush.gd")
const FILE="res://art/vfx/weapon_paint.png"
const TRAIL=0
const EDGE=1
const MIST=2
const SIGIL=3
const RAYS=4
const FILM=5
const COLORS={"cleaver":Color("48ead2"),"gun":Color("ff752e"),"volley":Color("ae83ff"),"venom":Color("aedb49"),"swords":Color("78f6ff"),"aegis":Color("ffde88")}
static var atlas:Texture2D

static func paint(c,idx:int,p:Vector2,rot:float,dims:Vector2,col:Color,alpha:float):
	if alpha<0.012 or dims.x<2 or dims.y<2:return
	if atlas==null:
		var img=Image.new()
		if img.load_png_from_buffer(FileAccess.get_file_as_bytes(FILE))!=OK:return
		img.generate_mipmaps()
		atlas=ImageTexture.create_from_image(img)
	c.draw_set_transform(p,rot,Vector2.ONE)
	c.draw_texture_rect_region(atlas,Rect2(-dims*0.5,dims),Rect2((idx%3)*384,int(idx/3)*384,384,384),Color(col,clampf(alpha,0,1)))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

static func wake(c,start:Vector2,end:Vector2,w:float,col:Color,t:float,a:float):
	var axis:=end-start
	var length:=axis.length()
	if length<8:return
	var normal:=axis.normalized().orthogonal()
	paint(c,TRAIL,start.lerp(end,0.48),axis.angle(),Vector2(length*1.16,w*2.7),col,a*0.77)
	paint(c,TRAIL,start.lerp(end,0.56)+normal*w*0.22*sin(t*5),axis.angle()+0.065*cos(t*6),Vector2(length*0.91,w*1.45),col.lightened(0.37),a*0.69)

static func ground(c,s:Dictionary,p:Vector2,u:float,warning:bool,dim:bool,debris:bool,flash:bool):
	if s.rank<5 or warning:return
	var col:Color=COLORS[s.id]
	var alpha:float=(1-smoothstep(0.08,1,u))*(0.38 if dim else 0.72)
	if not flash:alpha*=0.79
	if not debris:alpha*=0.53
	var r:float=(155 if s.accent else 115)*(1+0.6*u)
	var pos:=p+Vector2(0,clampf(675-p.y,0,128))
	if p.y>=410:
		paint(c,MIST,pos,0,Vector2(2.8*r,0.70*r),col,alpha)
		paint(c,TRAIL,pos,0,Vector2(2*r,0.48*r),col.lightened(0.24),alpha*0.77)
	if dim or not debris:return
	paint(c,MIST,p,0,Vector2.ONE*r*2.4,col,alpha*0.74)
	if s.id=="swords" and s.last:
		paint(c,SIGIL,p,-0.28+0.7*u,Vector2.ONE*r*1.72,col,alpha)
	if s.id=="venom":
		paint(c,MIST,p+Vector2(16,-u*65),0.8*u,Vector2.ONE*r*2.2,col,alpha)

static func contact(c,s:Dictionary,p:Vector2,u:float,strength:float,compact:bool,debris:bool,mild:bool):
	if s.get("shape","") in ["pulse","halo","spore"]:return
	var surface:String=s.get("surface","shell")
	var col:Color=COLORS[s.id]
	var peak:float=(1-smoothstep(0.02,0.55,u))*strength
	var r:float=(172 if s.accent else (125 if s.rank>=10 else 88))*(0.72 if compact else 1.0)
	if surface=="shield":
		paint(c,FILM,p,0.4*u,Vector2.ONE*r*(0.7+u),Color("71dcff"),strength*(1-u))
		Brush.rim(c,p,r*(0.27+0.39*u),2.16,4.17,7,Color(Color("d6fffa"),peak))
	else:
		paint(c,RAYS,p,0.37*s.k,Vector2.ONE*r*(1+u),col.lightened(0.42),peak)
	if compact or not debris or s.rank<3:return
	var fade:float=(1-smoothstep(0.10,1.0,u))*strength
	var f:=1-pow(1-u,2.5)
	if surface=="flesh":
		var shade:=Color("f1d39d") if mild else Color("b32f46")
		Brush.fragment(c,"steam" if mild else "drops",p+Vector2(f*51,12*u),-0.32,r*1.25,Color(shade,fade))
		return
	var metal:=surface=="metal"
	for i in (8 if s.accent else 4):
		var angle:float=i*2.4+0.45*s.k
		var axis:=Vector2.from_angle(angle)
		var q:=p+axis*r*(0.15+0.55*f)*(0.78+0.22*sin(i*7.0))+Vector2(13*f,u*u*57)
		if metal:
			Brush.shard(c,q,q-axis*(6+28*(1-u)),2.5,Color(Color("ffe5a0"),fade))
		else:
			Brush.fragment(c,"ice" if surface=="shield" else "metal",q,angle+u*5,19+8*sin(i),Color(col.lightened(0.42),fade))
