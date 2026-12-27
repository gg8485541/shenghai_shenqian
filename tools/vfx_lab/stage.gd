extends "res://ink.gd"

const Diver = preload("res://diver.gd")
const Enemy = preload("res://enemy_draw.gd")
const Fx = preload("res://tools/vfx_lab/effects.gd")
const DURATION = 3.0
const NAMES = ["过载跳弧","复眼灼线","臼炮轰击","活体再生","深渊护膜","多器官联动"]
const TINT = ["7be2ff","ff826f","ffb260","8ef4bb","bfa3ff","edcf94"]
var actor = Diver.new()
var enemy = Enemy.new()
var fx = Fx.new()
var face = SystemFont.new()
var bg: Texture2D
var clock = 0.0
var demo = 0
var playing = true
var slow = false
var recording = false
var clean = false
var autoplay = true
var bright = false
var veil = ColorRect.new()
var glass = ShaderMaterial.new()

func _ready():
	face.font_names = PackedStringArray(["Microsoft YaHei","SimHei"])
	face.font_weight = 600
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var img = Image.new()
	img.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/furnace/foundry.png"))
	img.generate_mipmaps()
	bg = ImageTexture.create_from_image(img)
	glass.shader = preload("res://tools/vfx_lab/membrane.gdshader")
	veil.material = glass
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)

func _process(delta):
	if playing:
		clock += minf(delta,0.1) * (0.25 if slow else 1.0)
		if clock >= DURATION:
			clock = fmod(clock,DURATION)
			if autoplay:
				demo = (demo+1)%6
		queue_redraw()

func _input(event):
	if recording or not event is InputEventKey or not event.pressed or event.echo:
		return
	var key = event.keycode
	if key >= KEY_1 and key <= KEY_6:
		demo = key-KEY_1
		autoplay = false
		playing = true
		clock = 0
	match key:
		KEY_ESCAPE: get_tree().quit()
		KEY_SPACE: playing = not playing
		KEY_A: autoplay = not autoplay
		KEY_S: slow = not slow
		KEY_H: clean = not clean
		KEY_B: bright = not bright
		KEY_LEFT,KEY_RIGHT:
			playing = false
			clock = fposmod(clock+(1.0 if key==KEY_RIGHT else -1.0)/60.0,DURATION)
	queue_redraw()

func _draw():
	var t = clock
	var combo = demo == 5
	var solo = demo == 3 or demo == 4
	var foot = Vector2(765 if solo else 327,726)
	var hit = Vector2(1152,530)
	var lens = fx.sweep(t)
	var arc_t = t - (0.4 if combo else 0.0)
	var shell_t = t - (0.67 if combo else 0.0)
	var at = fx.envelope(arc_t,.39,.47,1.3,1.72) if demo==0 or combo else 0.0
	var beam = fx.envelope(t,.45,.5,1.55,1.66) if demo==1 or combo else 0.0
	var blast = fx.envelope(shell_t,.81,.85,1.0,1.46) if demo==2 or combo else 0.0
	var regen = fx.envelope(t,.12,.59,1.92,2.75) if demo==3 or combo else 0.0
	var ward = fx.envelope(t,.09,.48,2.1,2.63) if demo==4 or combo else 0.0
	var tint = Color(TINT[demo])
	draw_texture_rect(bg,Rect2(0,0,1600,900),false, Color(.68,.56,.55) if bright else Color(.31,.32,.39))
	rect(0,0,1600,900,Color("07162840"))
	for i in 67:
		var p = Vector2(fposmod(i*173.4+sin(t*1.6+i)*8,1600),fposmod(i*37.1-t*(8+i%17),790))
		disk(p, .6+i%3*.4,Color(1,.73,.41,.23+.16*sin(i+t*3)))
	var center = foot+Vector2(12,-235)
	veil.visible = ward>0
	if ward>0:
		var radius = 291.0*(.85+.15*ward+.012*sin(t*6))
		veil.size = Vector2.ONE*radius*2
		veil.position = center-veil.size*.5
		glass.set_shader_parameter("seconds",t)
		glass.set_shader_parameter("amount",ward)
		fx.shield(self,center,t,ward,false)
	if regen>0: fx.heal(self,foot,t,regen*(.68 if combo else 1.0),false)
	if not solo:
		var pulse = maxf(at*.4,maxf(beam*.5,blast))
		glow(hit+Vector2(0,178),335,Color(tint,.35*pulse),.17)
		var kick = Vector2(1,0)*(blast*34+at*9+beam*6)
		enemy.draw_crab(self,{"shell":1,"limbs":[{"broken":false,"limb_part":""}]},Vector2(1212,551)+kick,1.06,t,pulse*.54,0.0)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	var aim = lens if demo==1 else hit
	actor.draw(self,[0,2,4,6,7,8],foot,.91,t,aim,{"combat":true,"heat":blast}, {})
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var hand = actor.joints[0]+Vector2.from_angle(.28+.027*sin(2.1*t))*196.0
	var eye = actor.joints[3]
	if demo==0 or combo: fx.arc_attack(self,hand,hit,arc_t,at,combo)
	if demo==1 or combo: fx.ray(self,eye,lens,t,beam,combo)
	if demo==2 or combo: fx.mortar(self,actor.joints[4],Vector2(1108,684),shell_t,combo)
	if regen>0: fx.heal(self,foot,t,regen*(.55 if combo else 1.0),true)
	if ward>0: fx.shield(self,center,t,ward,true)
	if not clean: _hud(tint)

func _hud(tint):
	rect(0,0,1600,98,Color("080d14e6"))
	rect(0,815,1600,85,Color("080d14f5"))
	ln(Vector2(0,98),Vector2(1600,98),Color("78563a"),1)
	draw_string(face,Vector2(59,63),"圣骸深潜     /     熔炉试验场",0,-1,27,Color("e6cca0"))
	draw_string(face,Vector2(915,65),"%02d    %s"%[demo+1,NAMES[demo]],HORIZONTAL_ALIGNMENT_RIGHT,620,37,tint)
	for i in 6:
		var x = 56+i*250
		var col = tint if i==demo else Color("a6a7ac")
		rect(x,815,235,3,Color("414046"))
		if i==demo: rect(x,815,235*clock/DURATION,3,tint)
		draw_string(face,Vector2(x,868),"%02d   %s"%[i+1,NAMES[i]],0,-1,23,col)
	if not recording:
		var mode = ("自动轮播" if autoplay else "单项循环")+"    "+("暂停" if not playing else ("0.25×" if slow else "1×"))
		draw_string(face,Vector2(60,793),"1–6  选项      A  轮播      空格  暂停      ← →  逐帧      S  慢放      B  明暗      H  隐藏界面",0,-1,20,Color("eadbc4"))
		draw_string(face,Vector2(1200,793),mode,HORIZONTAL_ALIGNMENT_RIGHT,335,21,tint)
