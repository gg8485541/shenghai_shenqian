extends "res://diver.gd"
# Preview-only rig, with the game's atlas transforms, mechanical hardware and eyes.
const DELIVERY := "res://docs/diver-layer-delivery.zip"
const GROUPS := {
	"arm": [Vector2i(177,497), "hand", "upper_arm", "forearm", "shoulder_cap"],
	"leg": [Vector2i(288,559), "thigh", "shin", "boot"],
	"head": [Vector2i(320,459), "shell", "side_cap", "visor"],
	"torso": [Vector2i(350,445), "suit_clean"]
}
const SHOULDER := Vector2(102,65)
const ELBOW := Vector2(71,230)
const WRIST := Vector2(94,348)
const HIP := Vector2(66,55)
const KNEE := Vector2(63,300)
const ANKLE := Vector2(66,437)
const SOLE := Vector2(90,538)
const NECK := Vector2(160,371)
var layers := {}
var drawn := {}
var max_seam := 0.0

func load_delivery() -> bool:
	var archive := ZIPReader.new()
	if archive.open(DELIVERY) != OK: return false
	for group in GROUPS:
		for key in GROUPS[group].slice(1):
			var image := Image.new()
			if image.load_png_from_buffer(archive.read_file(group+"/"+key+".png")) != OK: return false
			if image.get_size()!=GROUPS[group][0] or image.detect_alpha()==Image.ALPHA_NONE: return false
			image.fix_alpha_edges()
			image.generate_mipmaps()
			layers[key]=ImageTexture.create_from_image(image)
	archive.close()
	return layers.size()==11

func paint(key:String, origin:Vector2, p:Vector2, r:float, scale:Vector2, tint:=Color.WHITE):
	at(p,r,scale)
	canvas.draw_texture(layers[key],-origin,tint)
	drawn[key]=true
	at()

# Align just the local bone axis with its target. Never shear the round endcaps.
func segment(key:String,a:Vector2,b:Vector2,u:Vector2,v:Vector2,width:float,tint:Color):
	var axis:=v-u
	var xf:=Transform2D((b-a).angle(),Vector2(a.distance_to(b)/axis.length(),width),0,a)*Transform2D(-axis.angle(),Vector2.ZERO)
	max_seam=maxf(max_seam,(xf*axis).distance_to(b))
	canvas.draw_set_transform_matrix(root*xf)
	canvas.draw_texture(layers[key],-u,tint)
	drawn[key]=true
	at()

func arm(p:Vector2, upper:float, lower:float, free:bool, near:bool, flex:float) -> Vector2:
	var tint:=Color.WHITE if near else Color("ccbeb3")
	var elbow:=p+Vector2.DOWN.rotated(upper)*65
	var wrist:=elbow+Vector2.DOWN.rotated(lower)*49
	var upper_r:=(ELBOW-SHOULDER).angle_to(elbow-p)
	var lower_r:=(WRIST-ELBOW).angle_to(wrist-elbow)
	if free:
		paint("hand",WRIST,wrist,lower_r+.09+.16*flex,Vector2.ONE*.398,tint)
	segment("upper_arm",p,elbow,SHOULDER,ELBOW,.391,tint)
	segment("forearm",elbow,wrist,ELBOW,WRIST,.40,tint)
	paint("shoulder_cap",SHOULDER,p,upper_r*.64,Vector2.ONE*.399,tint)
	return wrist

func leg(hip:Vector2,foot:Vector2,pitch:float,near:bool):
	var tint:=Color.WHITE if near else Color("aba7a0")
	var ankle:=foot+((ANKLE-SOLE)*.394).rotated(pitch)
	var delta:=ankle-hip
	var d:=maxf(.01,delta.length())
	var shin:=54.0
	var thigh:=maxf(97.0,d-shin+.6)
	var along:=(thigh*thigh-shin*shin+d*d)/(2*d)
	var bend:=sqrt(maxf(0,thigh*thigh-along*along))
	var knee:=hip+(delta*along+Vector2(delta.y,-delta.x)*bend)/d
	segment("thigh",hip,knee,HIP,KNEE,.396,tint)
	segment("shin",knee,ankle,KNEE,ANKLE,.394,tint)
	paint("boot",SOLE,foot,pitch,Vector2.ONE*.394,tint)

func head(neck:Vector2, angle:float, gaze:float, pitch:float):
	var old_root:=root
	var old_look:Vector2=look
	var xf:=Transform2D(angle,Vector2(1-.035*absf(gaze),1),0,neck)
	root=root*xf
	look=xf.affine_inverse()*look
	var shift:=Vector2(3.55*gaze,2.4*pitch)
	paint("shell",NECK,Vector2.ZERO,0,Vector2.ONE*.445)
	paint("side_cap",NECK,Vector2(2.85*gaze,1.5*pitch),0,Vector2.ONE*.445)
	paint("visor",NECK,shift,0,Vector2.ONE*.445)
	eye(Vector2(36,-50)+shift,14,0.0)
	eye(Vector2(-9,-62)+shift*.46,7,.23)
	eye(Vector2(-3,-81)+shift*.36,5,.15)
	canvas.glow(Vector2(36,-50)+shift,25,Color(.18,.98,.91,.16))
	root=old_root
	look=old_look
	at()

func pulse(u:float,a:float,b:float,c:float,d:float)->float:
	return smoothstep(a,b,u)-smoothstep(c,d,u)

func telescopic_shaft(a:Vector2,b:Vector2):
	var distance:=a.distance_to(b)
	# Use the delivered brass sleeve's painted surface for both overlapping barrels.
	at(a,(b-a).angle()-PI/2)
	canvas.ln(Vector2.ZERO,Vector2.DOWN*distance,Color("281b1b"),23)
	for band in [[19,"514341"],[16,"a17a53"],[10,"dcb782"],[3,"ffe9c1"]]:
		var x:float=(band[0]-19)*.27
		canvas.ln(Vector2(x,0),Vector2(x,distance),Color(band[1]),band[0])
	var barrel:=minf(33,distance*.50)
	canvas.draw_texture_rect_region(layers.forearm,Rect2(-13,0,26,barrel),Rect2(57,287,56,39))
	canvas.draw_texture_rect_region(layers.forearm,Rect2(-10,distance-barrel*.63,20,barrel*.63),Rect2(57,287,56,39))
	for y in [barrel,distance-barrel*.63]:
		for ring in [[6,"2e1d17"],[4,"a66b37"],[1.3,"f5ce81"]]:
			canvas.ln(Vector2(-13,y),Vector2(13,y),Color(ring[1]),ring[0])
	at()

# Linear stance portion, smooth lift and heel return. The floor is stationary in this treadmill view.
func step_at(phase:float,w:float,near:bool)->Vector3:
	var f:=fposmod(phase+(.5 if near else 0.0),1.0)
	var travel:=1.0-2.0*f/.56
	var lift:=0.0
	var angle:=0.0
	if f>.56:
		var u:=(f-.56)/.44
		travel=-1+2*smoothstep(0,1,u)
		lift=sin(PI*u)*sin(PI*u)
		angle=.27*sin(TAU*u)*lift
	var base:=-62.0 if near else 60.0
	return Vector3(lerpf(base,travel*61+(-9 if near else 9),w),(7 if near else -2)-31*lift*w,angle*w)

func show_pose(host,seconds:float,feet:Vector2,zoom:float,aim:float=0.0,mirror:bool=false):
	canvas=host
	t=seconds
	root=Transform2D(0,Vector2(-zoom if mirror else zoom,zoom),0,feet)
	at()
	var strike:=seconds-2.0
	var block:=seconds-3.4
	var hurt:=seconds-5.0
	var wind:=pulse(strike,0,.18,.18,.31)
	var drive:=pulse(strike,.17,.32,.40,.93)
	var reach:=pulse(strike,.22,.32,.38,.69)
	var recoil:=pulse(strike,.60,.82,.82,1.12)
	var guard:=pulse(block,0,.27,.79,1.27)
	var impact:=pulse(block,.39,.46,.46,.72)
	var hit:=pulse(hurt,0,.09,.12,.56)
	var recover:=pulse(hurt,.21,.55,.55,.91)
	var walk:=pulse(seconds,6.2,6.61,9.19,9.6)
	var phase:=(seconds-6.2)/1.1
	var swing:=cos((phase-.03)*TAU)*walk
	var free:=seconds>=9.6
	var flex:=pulse(seconds,9.77,10.40,10.97,11.83)
	var breath:=sin(seconds*TAU*5/12)
	var gaze:=clampf(sin(seconds*PI)*.71+aim+.39*drive-.36*guard,-1,1)
	yaw=gaze*.43
	look=Vector2(320+gaze*270,-364+53*cos(seconds*PI))
	state={"walk":walk,"thrust":drive,"block":guard}
	var hip:=Vector2(-18*wind+36*drive-10*guard-12*hit-10*impact-5*recoil+3*swing,
		-182+2.4*breath+17*wind+13*drive+20*guard+7*impact+7*hit+9*recover+walk*(4.5*cos(2*TAU*phase)-1))
	var tilt:=.052-.153*wind+.215*drive+.085*guard-.12*impact-.255*hit+.09*recover-.045*recoil+.049*walk
	var body:=Transform2D(tilt,hip)
	var front:=step_at(phase,walk,false)
	var back:=step_at(phase,walk,true)
	canvas.glow(Vector2(15,5),185,Color(0,0,0,.97),.125)
	for foot in [front,back]:
		canvas.glow(Vector2(foot.x+20,7 if foot==back else -2),78,Color(0,0,0,clampf(1+foot.y*.024,.18,1)),.128)
	leg(body*Vector2(27-5*gaze,-4),Vector2(front.x,front.y),front.z,false)
	leg(body*Vector2(-27+5*gaze,-4),Vector2(back.x,back.y),back.z,true)
	var neck:=body*Vector2(3+5*gaze,-158)
	# Keep wave phase continuous while changing the movement amplitude.
	var intensity:=maxf(walk,maxf(drive,guard*.6))
	t=seconds*4.4/(4.4+intensity*3.4)
	_draw_scarf_mesh(neck)
	t=seconds
	piece(7,body*Vector2(-78-7*gaze,-87),.367,tilt-.12)
	var shoulder:=body*Vector2(49-8*gaze,-122)
	var hand:=arm(shoulder,-.46-1.05*drive+.38*wind+.28*guard+.18*hit+.28*swing,
		-1.24-.32*drive+.70*guard+.18*hit+.055*breath+.19*swing-.47*wind,free,false,flex)
	if not free:
		var dir:= -.31+.27*drive+.56*guard-.14*wind-.32*hit+.028*breath+.055*swing
		var base:=hand+Vector2.from_angle(dir)*(10+70*reach)
		telescopic_shaft(hand,base)
		piece(0,base,.343,dir-PI)
	paint("suit_clean",Vector2(171,405),hip,tilt,Vector2.ONE*.427)
	var core:=body*Vector2(19+9*gaze,-81)
	piece(4,core,.257,tilt)
	canvas.glow(core+Vector2.DOWN*9,39,Color(1,.49,.06,.29+.16*breath+.32*wind),1.36)
	for band in [[32,"301919",5],[25,"8d261b",5],[5,"c64729",1]]:
		canvas.ln(neck+Vector2(-41,band[2]).rotated(tilt),neck+Vector2(36,band[2]+1).rotated(tilt),Color(band[1]),band[0])
	head(neck,.034+.042*breath+.097*gaze+.14*wind+.071*drive-.24*hit+.098*guard-.08*flex,gaze,wind+guard-hit)
	var near:=body*Vector2(-44+9*gaze,-120)
	var wrist:=arm(near,.46+.57*drive-.48*wind-1.60*guard-.24*hit+.026*breath-.32*swing-.58*flex,
		-.26+.54*drive-.42*wind-1.67*guard-.58*hit-.33*swing-1.78*flex,free,true,flex)
	if not free:
		var shield:=wrist+Vector2(3+84*guard-16*impact,-5-9*guard)
		if guard>.035: canvas.piston(wrist,shield,21)
		var spin:=.09*sin(seconds*PI*.666667)+TAU*smoothstep(.09,1.15,block)
		var saved:=root
		root=root*Transform2D(0,Vector2(.955-.16*guard+.035*gaze,1),0,shield)
		piece(2,Vector2.ZERO,.331+.05*guard,spin)
		root=saved
		at()
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
