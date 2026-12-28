extends "res://arena.gd"
# The four regions share one atlas. Each origin is a physical joint or ground contact.
var canal:Texture2D
const DepthStage = preload("res://depth_stage.gd")
const EnemyDraw = preload("res://enemy_draw.gd")
var landscape := DepthStage.new()
var enemy_draw := EnemyDraw.new()
var atlas:Texture2D
var offset=Vector2.ZERO

func texture_from_file(file):
	var img=Image.new()
	if img.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/gate/"+file))!=OK:return null
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func setup_stage(_with_vault=true):
	canal=texture_from_file("canal.png")
	landscape.mount(self,DepthStage.CANAL,canal)
	atlas=texture_from_file("parts.png")
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	super.setup_stage(canal==null)
	serif.font_names=PackedStringArray(["KaiTi","STKaiti","SimSun"])

func _process(delta):
	super._process(delta)
	if landscape.sprite and not paused:
		landscape.follow(mouse,delta)
		landscape.animate(landscape.sprite.material,time,true)

func _draw():
	offset=Vector2(sin(time*194),cos(time*237))*shake*.65 if shake_on else U
	if canal:
		if not landscape.sprite:draw_texture_rect(canal,Rect2(-10,-6,1620,912),false)
		glow(Vector2(830,60),630,Color(1,.94,.7,.14+.08*sin(time*.71)))
		for i in 42:
			var a=fposmod(i*.419+time*.41,1.)
			var pt=Vector2(140+i*37+sin(time*.82+i)*35,594-a*245)
			glow(pt,12,Color(1,.79,.32,sin(a*PI)*.55))
			disk(pt,2,Color(W,sin(a*PI)*.91))
		var dark=Color("062123")
		draw_polygon(PackedVector2Array([U,Vector2(1600,0),Vector2(1600,225),Vector2(0,225)]),PackedColorArray([Color(dark,.94),Color(dark,.94),Color(dark,0),Color(dark,0)]))
	super._draw()

func piece(region,pivot,pos,angle,factor,tint=Color.WHITE):
	draw_set_transform(pos+offset,angle,factor)
	draw_texture_rect_region(atlas,Rect2(region.position-pivot,region.size),region,tint)
	draw_set_transform(offset)

func hunter(p,t,hurt,attack):
	if not atlas:
		super.hunter(p,t,hurt,attack)
		return
	glow(p,198,Color(0,.09,.08,.85),.11)
	var lean=.035*attack-.09*hurt+.009*sin(t*3)
	piece(Rect2(10,6,664,503),Vector2(390,500),p,lean,Vector2.ONE*.73,Color(1+hurt,.99-.38*hurt,.96-.41*hurt))
	if attack==0 and (not d.used or (d.fired and ago("pierce")>1.29 and ago("reverse")>.55) or (d.broken==1 and d.nails==0)):
		var hand=p+Vector2(108,-193).rotated(lean)
		claw_tip(hand,.35+.3*sin(t*4))

func gate_port(part,foe,hit,cc):
	if not atlas:return super.gate_port(part,foe,hit,cc)
	var angle=.06*hit+.012*sin(time*2.8)+.042*cc
	return foe+enemy_draw.warden_port(4+part,time,cc).rotated(angle)*.81

func warden(p,t,hit,windup,opened):
	if not atlas:
		super.warden(p,t,hit,windup,opened)
		return
	glow(p,343,Color(0,.08,.07,.95),.105)
	var angle=.06*hit+.012*sin(t*2.8)+.042*windup
	var wtint=Color(1+.62*hit,1-.27*hit,1-.39*hit)
	if not enemy_draw.draw_warden_body_depth(self,Transform2D(angle,Vector2.ONE*.81,0.0,p+offset),t,wtint,windup):
		piece(Rect2(784,0,752,511),Vector2(1130,500),p,angle,Vector2.ONE*.81,wtint)
	draw_set_transform(offset)
	glow(p+Vector2(-76,-192).rotated(angle),89,Color(1,.21,.035,.18+windup*.49+hit*.36))

func shield(p,scale_factor,angle,nails,shine):
	if not atlas:
		super.shield(p,scale_factor,angle,nails,shine)
		return
	var factor=.51*scale_factor
	piece(Rect2(898,515,510,494),Vector2(1153,757),p,angle,Vector2.ONE*factor,Color.WHITE*(1+shine*.35))
	draw_set_transform(p+offset,angle,Vector2.ONE*factor)
	var sockets=[Vector2(-119,-106),Vector2(127,-106),Vector2(0,148)]
	for i in 3:
		var point=sockets[i]
		if i<nails:
			glow(point,64,Color(1,.68,.15,.8))
			disk(point,14,PAPER_LIGHT)
		else:
			disk(point,21,I)
			ring(point,17,BR,4)
	draw_set_transform(offset)

const PAPER_LIGHT=Color("fffac6")
func auger(p,rotation_angle,length,size,phase,ripped,allied):
	if not atlas:
		super.auger(p,rotation_angle,length,size,phase,ripped,allied)
		return
	var c=A if allied else R


	piece(Rect2(0,600,766,302),Vector2(707,752),p,rotation_angle-PI,Vector2(length/685.,size*.46))
	draw_set_transform(p+offset,rotation_angle)
	for i in 3:
		var at=Vector2(14+i*19,0)
		if i>=ripped:
			rivet(at,7)
		else:core(at,7,c)
	for i in 5:
		var f=fposmod(phase*.42+i*.2,1.)
		var x=length*(.24+f*.7)
		var r=(1-f)*size*40
		arc(Vector2(x,0),r+2,PI*.62,PI*1.38,Color(c,.82*sin(f*PI)),3*size)
	glow(Vector2(20,0),76,Color(c,.35+.15*sin(phase)))
	draw_set_transform(offset)

func hud():
	if ready_time>0:
		cut(592,151,416,98,Color("0d292ce8"),G,12)
	super.hud()

