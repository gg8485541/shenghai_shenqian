extends RefCounted
# 每个片段只包含笔触和材质。方向、轨迹、大小及消散由战斗时间控制。
const ATLAS := "res://art/vfx/paint_fragments.png"
const RECTS := {
	"flame": Rect2(98, 43, 260, 350),
	"smoke": Rect2(507, 42, 274, 344),
	"drops": Rect2(886, 88, 311, 241),
	"ice": Rect2(109, 448, 211, 336),
	"metal": Rect2(484, 491, 276, 284),
	"steam": Rect2(960, 453, 188, 343),
	"spores": Rect2(77, 879, 291, 305),
	"relic": Rect2(474, 892, 294, 310),
	"sparks": Rect2(876, 925, 338, 211),
}
const INK := Color("27171b")
const LIGHT := Color("ffedca")
const BRASS := Color("c5975a")
const PALETTE := {
	"fire": Color("df8852"), "blood": Color("b8424c"),
	"frost": Color("aecdd9"), "arc": Color("86cad2"),
	"blight": Color("a4ba7a"), "sacred": Color("e5c790"),
	"abyss": Color("a58bbd"), "steel": Color("bcae9d"),
}
static var atlas: Texture2D

static func ensure_atlas() -> bool:
	if atlas != null:
		return true
	var img := Image.new()
	if img.load_png_from_buffer(FileAccess.get_file_as_bytes(ATLAS)) != OK:
		return false
	img.fix_alpha_edges()
	img.generate_mipmaps()
	atlas = ImageTexture.create_from_image(img)
	return true

static func fragment(c: CanvasItem, key: String, pos: Vector2, angle: float, size: float, tint: Color, base := Transform2D.IDENTITY):
	if tint.a < 0.02 or size < 1.0 or not ensure_atlas():
		return
	var region: Rect2 = RECTS[key]
	var dims := region.size * (size / maxf(region.size.x, region.size.y))
	c.draw_set_transform_matrix(base * Transform2D(angle, pos))
	c.draw_texture_rect_region(atlas, Rect2(-dims * 0.5, dims), region, tint)
	c.draw_set_transform_matrix(base)

static func shard(c: CanvasItem, a: Vector2, b: Vector2, width: float, col: Color):
	if col.a < 0.015 or a.distance_squared_to(b) < 0.1:
		return
	var n := (b-a).normalized().orthogonal() * width
	var m := a.lerp(b, 0.26)
	c.draw_colored_polygon(PackedVector2Array([a, m+n, b, m-n]), col)

# 两端收锋，内外刃共享弧线。短碎弧只需要少量采样。
static func rim(c: CanvasItem, pos: Vector2, r: float, start: float, end: float, width: float, col: Color):
	if col.a < 0.02 or r < 1.0 or absf(end-start) < 0.01:
		return
	var steps := clampi(ceili(absf(end-start) * r / 9.0), 7, 36)
	var pts := PackedVector2Array()
	pts.resize(steps * 2)
	for k in steps + 1:
		var f := float(k) / steps
		var n := Vector2.from_angle(lerpf(start, end, f))
		var w := width * pow(maxf(0.0, sin(f*PI)), 0.74) * 0.5
		pts[k] = pos + n * (r+w)
		if k > 0 and k < steps:
			pts[steps*2-k] = pos + n * (r-w)
	c.draw_colored_polygon(pts, col)
	pts.append(pts[0])
	c.draw_polyline(pts, Color(col, col.a*0.55), 0.85, true)

static func impact(c, pos: Vector2, col: Color, power: float, angle: float, debris: bool, flash: bool):
	var p := clampf(power, 0.0, 1.0)
	if p < 0.04:
		return
	if flash:
		c.glow(pos, 22.0+27.0*p, Color(col.lerp(LIGHT,0.35), 0.73*p*p))
		c.disk(pos, 3.8*p, Color(LIGHT, p))
		var axis := Vector2.from_angle(angle+0.35)
		shard(c,pos-axis*7.0,pos+axis*(23.0*p),1.9,Color(LIGHT,p))
	if debris:
		for i in 6:
			var n := Vector2.from_angle(angle + i*2.4)
			var off := 5.0 + (1.0-p)*32.0
			shard(c, pos+n*off, pos+n*(off+10+i%3*10), 1.45, Color(LIGHT if i%2 else col,p))
		fragment(c, "sparks", pos+Vector2.from_angle(angle)*19.0, angle, 54.0, Color(1,1,1,p))

static func slash(c, pos: Vector2, p: float, size: float, rot: float, mirror: bool, col: Color, opacity: float):
	var u := 1.0-p
	var a := rot + (1.38 if mirror else -1.45) + 1.54*(1.0-p*p)
	var b := a + 2.35 - u*0.55
	var r := clampf(size * 0.445, 42.0, 129.0)
	var alpha := p * opacity
	var w := clampf(size * 0.045, 5.0, 12.5) * (0.6+0.4*p)
	rim(c,pos,r-w*0.42,a,b,w+3.6,Color(INK,alpha*0.84))
	rim(c,pos,r-w*0.38,a,b,w,Color(col,alpha))
	rim(c,pos,r,a,b,2.6,Color(LIGHT,alpha))
	rim(c,pos,r+5,a+0.48,b-0.14,1.4,Color(BRASS,alpha))
	# Nested sweeps shed separate hooks as the blade rolls past the target.
	for k in 3:
		var phase:=clampf((u-.08*k)*1.55,0,1)
		var theta:=lerpf(a,b,.20+.29*k)+phase*.26
		var rr:=r-(.10+.06*k)*r*(.3+phase)
		rim(c,pos,rr,theta-.66+phase*.35,theta+.16,3.2+2*p,Color(col,alpha*.74))
		var dir:=Vector2.from_angle(theta)
		shard(c,pos+dir*(r-6),pos+dir*(r+phase*15)-dir.orthogonal()*r*.21,2.4,Color(LIGHT,alpha*sin(PI*phase)))
	var tip := pos+Vector2.from_angle(b-0.22)*r
	c.glow(tip, 26, Color(col,alpha*0.46))

static func pierce(c, origin: Vector2, angle: float, p: float, length: float, col: Color, opacity: float):
	var dir := Vector2.from_angle(angle)
	var n := dir.orthogonal()
	var tip := origin+dir*length*(0.82+0.18*p)
	var al := p*opacity
	var base := tip-dir*length*(0.45+0.50*p)
	shard(c, base, tip, 6.2*p, Color(INK,al*0.84))
	shard(c, base, tip, 4.3*p, Color(col,al))
	c.draw_line(base.lerp(tip,0.24),tip,Color(LIGHT,al),1.75,true)
	for side in [-1.0,1.0]:
		var off: Vector2 = n * side * (8.0+15.0*(1.0-p))
		for j in 2:
			var trail:Vector2=tip-dir*length*(.09+.17*j+.21*(1-p))+off*(1.1+.46*j)
			shard(c,trail-dir*length*.18+off*.4,trail,2.6*p,Color(col,al*.82))
			shard(c,trail-dir*length*.09,trail,1.1*p,Color(LIGHT,al))
		shard(c,base+off,tip-dir*18.0+off*0.32,1.8,Color(col,al))
		rim(c,tip-dir*46,27,angle+side*0.18,angle+side*1.32,3.4,Color(LIGHT,al*0.92))

static func burst(c, pos: Vector2, power: float, col: Color, size: float, debris: bool, flash: bool, opacity: float, elem: String):
	var p := clampf(power,0.0,1.0)
	var u := 1.0-p
	var al := p * opacity
	if al < 0.025:
		return
	var rad := size*(0.18+0.30*(1.0-p*p*p))
	var tone := col.lerp(LIGHT,0.18)
	c.glow(pos,rad*1.12,Color(col,al*(0.28 if flash else 0.10)))
	for j in 6:
		var a := j*TAU/6.0+u*0.46
		rim(c,pos,rad,a,a+0.88,6.2,Color(INK,al*0.82))
		rim(c,pos,rad,a,a+0.86,3.8,Color(tone,al))
		rim(c,pos,rad+2.0,a,a+0.64,1.7,Color(LIGHT,al))
	if not debris:
		return
	var key: String = {"fire":"flame","blood":"drops","sacred":"relic","frost":"ice","blight":"spores","abyss":"smoke","arc":"sparks"}.get(elem,"metal")
	for k in 16:
		var n := Vector2.from_angle(2.4*k)
		var at := pos+n*rad*(0.76+0.072*(k%8))
		shard(c,at,at+n*(7+7*(k%5)*p),1.0+k%3,Color(LIGHT if k%2 else col,al))
		if k%2==0:
			var part := key if k%6!=0 else "metal"
			var rot := n.angle()+0.92+u*(1.6 if k%4 else -1.6)
			fragment(c,part,at+Vector2(0,44*u*u),rot,(44+k%5*6)*p+10,Color(1,1,1,al))
		if k%5==0:
			fragment(c,"smoke",at-Vector2(0,40*u),u+k,50+80*u,Color(1,0.94,0.88,al*0.58))

static func ward(c, center: Vector2, radius: float, t: float, pulse: float, col: Color):
	var pos := center+Vector2(radius*0.065,0)
	var r := radius*0.78
	var alpha := 0.82 + 0.06*sin(t*3.1)
	for side in [-1.0,1.0]:
		rim(c,pos,r,0.014*side,1.04*side,8.5,Color(INK,alpha))
		rim(c,pos,r,0.014*side,1.04*side,4.3,Color(col,alpha))
		rim(c,pos,r+5.0,0.04*side,0.93*side,1.45,Color(LIGHT,alpha))
		for k in 3:
			var dir := Vector2.from_angle((0.20+0.28*k)*side)
			fragment(c,"relic",pos+dir*r,dir.angle()+2.46,r*0.135,Color(1,1,1,alpha))
	var h := pos+Vector2(r,0)
	c.glow(h,19.0+pulse*29.0,Color(col,0.30+pulse*0.34))
	var w := r*0.06
	shard(c,h+Vector2(0,-w),h+Vector2(0,2*w),w,INK)
	shard(c,h+Vector2(0,-w),h+Vector2(0,1.7*w),w*0.8,BRASS)
	shard(c,h+Vector2(0,-w*0.72),h+Vector2(0,w),w*0.50,LIGHT)
