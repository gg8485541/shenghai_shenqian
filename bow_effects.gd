extends RefCounted
# Painted bow effects. All positions are canvas coordinates, all phases come from combat time.
const Paint=preload("res://weapon_finish.gd")
const Art=preload("res://weapon_art.gd")
const Brush=preload("res://combat_brush.gd")
const COLORS={"markbow":Color("ffcd62"),"viper":Color("b9f646"),"volley":Color("c28aff"),
	"leech":Color("ff4255"),"evo_bonewing_bow":Color("ff3168"),"evo_rail_crossbow":Color("69eaff")}
# Right edge of the stock, excluding the loaded point. The rail has two full-length runners.
const CUT={"markbow":.70,"leech":.72,"viper":.87,"evo_bonewing_bow":.82}

static func color(id:String,mild:bool,index:int)->Color:
	if id in ["leech","evo_bonewing_bow"] and mild:return Color("80dcc3")
	if id=="evo_bonewing_bow" and index%2==1:return Color("d1fb68")
	return COLORS[id]

static func flight(c,id:String,index:int,p:Vector2,a:float,t:float,gain:float,mild:bool,debris:bool):
	var hue:=color(id,mild,index)
	var dir:=Vector2.from_angle(a)
	var normal:=dir.orthogonal()
	var rail:=id=="evo_rail_crossbow"
	var wing:=id=="evo_bonewing_bow"
	var size:=86. if rail else (58. if id in ["viper","volley"] else 74.)
	var length:float=smoothstep(0.,.24,t)*(206. if rail else 128.)
	var head:=p+dir*size*.38
	# Grow the wake from the arrow, never backwards through the shooter's wrist.
	Paint.wake(c,p-dir*length,p,19. if rail else 13.,hue,t,gain)
	if wing or id=="volley":
		# Swept feather vanes around a single physical shaft.
		for side in [-1.,1.]:
			var flap:float=side*(.42+.35*sin(t*TAU*1.4+index))
			Paint.paint(c,Paint.EDGE,p-dir*22.+normal*flap*32.,a+flap,Vector2(64.,56.),hue,.94*gain)
	elif rail:
		Paint.paint(c,Paint.FILM,head-dir*20.,a,Vector2(26.,80.+14.*sin(12.*t)),hue,.89*gain)
	elif id=="viper" or id=="leech":
		if debris and t>.08:Brush.fragment(c,"spores" if id=="viper" or mild else "drops",p-dir*length*.6,a+t,65.,Color(hue,gain))
	Art.sprite(c,"bolt" if id=="viper" else "arrow",p,a,size,Color.WHITE.lerp(hue,.46))
	c.glow(head,24.,Color(hue,.66*gain))
	Paint.paint(c,Paint.RAYS,head,a+t,Vector2(58.,42.),hue.lightened(.44),gain)

static func hit(c,meta:Dictionary,pos:Vector2,a:float,u:float,gain:float,mild:bool,debris:bool):
	var id:String=meta.weapon
	var hue:=color(id,mild,meta.wave)
	var fade:float=gain*(1.-smoothstep(.04,.94,u))
	var front:=1.-pow(1.-u,3.)
	var r:float=lerpf(56.,183.,front)
	var peak:=gain*(1.-smoothstep(.02,.52,u))
	c.glow(pos,63.,Color(hue,.72*peak))
	Paint.paint(c,Paint.RAYS,pos,a+meta.wave*.65,Vector2.ONE*(r+74.),hue.lightened(.54),peak)
	match id:
		"markbow":
			if debris:Brush.fragment(c,"sparks",pos,a+PI,r,Color(hue,fade))
			Paint.paint(c,Paint.FILM,pos,front,Vector2.ONE*r,hue.lightened(.24),peak)
		"viper":
			Paint.paint(c,Paint.MIST,pos+Vector2(0,-34.*u),u,Vector2.ONE*r*1.3,hue,fade)
			if debris:Brush.fragment(c,"spores",pos+Vector2(0,-46.*u),-.7*u,r,Color(hue,fade))
		"evo_rail_crossbow":
			for j in 2:
				Paint.paint(c,Paint.FILM,pos+Vector2.from_angle(a)*(j*56.-12.)*front,a,Vector2(.41,1.28)*r,hue,fade*(1.-j*.4))
			Paint.wake(c,pos,pos+Vector2.from_angle(a)*r*.74,18.,hue,u,peak)
			if debris:Brush.fragment(c,"sparks",pos,a+PI,r,Color.WHITE*fade)
		"volley","evo_bonewing_bow":
			for side in [-1.,1.]:
				var turn:float=a+side*(.46+front*.72)
				var pt:=pos-Vector2.from_angle(turn)*(.32*r)
				Paint.paint(c,Paint.EDGE,pt,turn,Vector2(.68,.85)*r,hue,fade)
			if debris:Brush.fragment(c,"spores" if id=="evo_bonewing_bow" else "smoke",pos,-u,r*.68,Color(hue,fade))
		"leech":
			for j in 3:
				var turn:=a+TAU*j/3.+.95*front
				Paint.paint(c,Paint.EDGE,pos,turn,Vector2.ONE*r,hue,fade)
			if debris:Brush.fragment(c,"spores" if mild else "drops",pos,a,r,Color(hue,fade))
