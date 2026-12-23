extends SceneTree
# 批次 1A 实机渲染预览：直立人形 + 低伏虫兽穿戴首批 6 件新器官

const Diver := preload("res://diver.gd")
const Ink := preload("res://ink.gd")

class Stage extends Node2D:
	var diver := Diver.new()
	var ink := Ink.new()
	func disk(p,r,c): draw_circle(p,r,c)
	func ring(p,r,c,w=2.0): draw_arc(p,r,0,TAU,48,c,w,true)
	func ln(a,b,c,w=2.0): draw_line(a,b,c,w,true)
	func glow(p,r,c,aspect=1.0):
		draw_set_transform(p,0,Vector2(1,aspect))
		draw_circle(Vector2.ZERO,r,Color(c.r,c.g,c.b,c.a*0.35))
		draw_set_transform(Vector2.ZERO)
	func rivet(p,r):
		draw_circle(p,r,Color("29151a"))
		draw_circle(p,r*0.65,Color("cc883f"))
	func piston(a,b,w):
		draw_line(a,b,Color("29151a"),w+4,true)
		draw_line(a,b,Color("cc883f"),w,true)
	func shape(pts,fill,line,w=2.0):
		var arr := PackedVector2Array()
		for i in range(0,pts.size(),2):
			arr.append(Vector2(pts[i],pts[i+1]))
		if arr.size()>=3:
			draw_colored_polygon(arr,fill)
			arr.append(arr[0])
			draw_polyline(arr,line,w,true)
	func arc(p,r,a0,a1,c,w=2.0):
		draw_arc(p,r,a0,a1,24,c,w,true)
	func _draw():
		draw_rect(Rect2(0,0,1600,900),Color("15110e"))
		draw_line(Vector2(0,720),Vector2(1600,720),Color("3a2c22"),3.0)
		# 左：直立人形（39 回旋锯 + 02 锯盾 + 46 肋炮 + 51 耳冠 + 59 蟹背 + 08 撞桩）
		diver.draw(self,[39,2,46,51,59,8],Vector2(420,720),1.0,1.2,Vector2(900,420),{"skeleton":"humanoid"},{})
		# 右：低伏虫兽（11 撞锤 + 03 触手 + 46 肋炮 + 51 耳冠 + 24 腐翼 + 09 蛙足）
		diver.draw(self,[11,3,46,51,24,9],Vector2(1140,720),1.05,1.2,Vector2(1500,500),{"skeleton":"crawler"},{})

func _init():
	run.call_deferred()

func run():
	var s := Stage.new()
	root.add_child(s)
	await process_frame
	await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_png("res://build/batch1a-preview.png")
		print("Saved build/batch1a-preview.png")
	quit(0)
