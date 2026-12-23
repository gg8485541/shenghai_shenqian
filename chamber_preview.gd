extends SceneTree
# godot_console --audio-driver Dummy --script chamber_preview.gd
const Lab = preload("res://lab_data.gd")
const Run = preload("res://reef_run.gd")
var reef

class CreatorBoard extends Node2D:
	var ed=preload("res://enemy_draw.gd").new()
	func _draw():
		draw_rect(Rect2(0,0,1600,900),Color("0b1424"))
		draw_string(ThemeDB.fallback_font,Vector2(0,85),"半 苏 醒 造 物 主    /    自 断 换 装",HORIZONTAL_ALIGNMENT_CENTER,1600,36,Color("f9dfae"))
		for i in 3:
			var x=270+i*530
			if i>0:draw_line(Vector2(x-265,175),Vector2(x-265,783),Color("38425b"))
			ed.draw_creator(self,Vector2(x+73,732),.353,1.1,{"kind":["mech","bio","sacred"][i]})
			draw_string(ThemeDB.fallback_font,Vector2(x-250,825),["机巧   ·   灼烧","虫群   ·   流血","圣骸   ·   脆化"][i],HORIZONTAL_ALIGNMENT_CENTER,500,28,Color("ffda9f"))

class Board extends Node2D:
	var ed=preload("res://enemy_draw.gd").new()
	func _draw():
		draw_rect(Rect2(0,0,1600,900),Color("10192a"))
		draw_string(ThemeDB.fallback_font,Vector2(0,108),"造 物 主 心 室    /    裂 变 天 使",HORIZONTAL_ALIGNMENT_CENTER,1600,38,Color("f9dfae"))
		for i in 4:
			var x=200+i*400
			var limb={"broken":i==2,"grafted":i==3}
			if i==3:
				limb.limb_part="back_hive"
				limb.faction_variant="brass_order"
			if i>0:draw_line(Vector2(x-200,210),Vector2(x-200,690),Color("3f495e"))
			ed.draw_fission_angel(self,{"limbs":[limb]},Vector2(x-20,446),1.18,0.9,0,0.93 if i==1 else 0.0)
			draw_string(ThemeDB.fallback_font,Vector2(x-200,755),["原生翼刃","分翼蓄力","断翼背座","修会蜂巢"][i],HORIZONTAL_ALIGNMENT_CENTER,400,28,Color("ffda9f"))

func _init():
	call_deferred("run")

func capture(key):
	reef.paused=false
	reef.mouse=Vector2.ZERO
	reef.queue_redraw()
	await RenderingServer.frame_post_draw
	var code=root.get_texture().get_image().save_png("res://build/chamber-"+key+".png")
	if code!=OK:quit(code)

func run():
	root.size=Vector2i(1600,900)
	reef=load("res://reef.tscn").instantiate()
	root.add_child(reef)
	reef.set_process(false)
	reef.sound.muted=true
	var s=Lab.new("",false)
	s.data.boss_wins=4
	s.data.chamber_unlocked=true
	s.data.dive_zone="chamber"
	for part in [0,2,4,6,7,8]:
		s.equip(s.add_organ(part))
	reef.store=s
	reef.journey=Run.new(s)
	reef.trip=reef.journey.r
	reef.trip.seed=1
	reef.trip.visited="A"
	reef.trip.phase="fork"
	reef.show_page("fork")
	await capture("map")
	var seen={}
	for room in ["A","B","C","D","G"]:
		reef.enter_room(room)
		for k in 90:
			reef.time+=0.01
			reef._advance_visuals(0.01)
			reef.d.tick()
		var i=reef.d.creatures.find(0)
		print(room," ",reef.d.creatures)
		if room=="G":await capture(room)
		if i<0:continue
		var grafted=reef.d.targets[i].limbs[0].grafted
		if seen.has(grafted):continue
		seen[grafted]=room
		var key="graft" if grafted else "native"
		await capture(key)
		if not grafted:
			reef.d._start_windup(i,170,"chamber_wing","炽光翼刃")
			reef.d.targets[i].windup=21
			await capture("wind")
		reef.d.targets[i].shell=1
		reef.d.hit(i,1,0,null,50)
		reef._advance_visuals(0.23)
		await capture(key+"-flight")
		reef._advance_visuals(1.0)
		await capture(key+"-break")
	print("Captured ",seen)
	await creator_preview()
	reef.hide()
	var creators=CreatorBoard.new()
	root.add_child(creators)
	await capture("regalia")
	creators.queue_free()
	root.add_child(Board.new())
	await capture("split")
	quit(0 if seen.size()==2 else 1)

func advance(seconds:float):
	for k in roundi(seconds*100):
		reef.time+=.01
		reef._advance_visuals(.01)

func creator_preview():
	reef.enter_room("H")
	reef.d.select_boss_side(4)
	var b=reef.d.targets[0]
	advance(.8)
	await capture("mech")
	for kind in ["bio","sacred"]:
		b.shell=1
		reef.d.hit(0,1,1,null,50)
		reef.d.tick()
		assert(reef.d.boss_swap_kind==kind)
		advance(1.1)
		await capture(kind)
	b.hp=b.maximum/2
	reef.d._step_boss_mechanics()
	advance(.27)
	await capture("transfer")
	advance(.45)
	await capture("stolen")
	reef.d.grafted_atk_cd=1
	reef.d._step_boss_mechanics()
	advance(.18)
	await capture("strike")
	reef.d.hit(0,1,1,null,60)
	advance(.55)
	await capture("returned")
	b.hp=b.maximum/4
	reef.d._step_boss_mechanics()
	advance(.75)
	await capture("hijack")
	reef.d._reverse_surge()
	advance(.18)
	await capture("surge")
	reef.store.equip(reef.store.add_organ(1))
	reef.enter_room("H")
	reef.d.select_boss_side(5)
	b=reef.d.targets[0]
	reef.d._start_windup(0,200,"creator_heart","黄金律心护膜")
	b.windup=21
	await capture("heart")
	b.shell=1
	reef.d.hit(0,1,1,null,50)
	advance(1.0)
	await capture("heart-break")
	b.hp=b.maximum/2
	reef.d._step_boss_mechanics()
	advance(.75)
	await capture("scythe")
	reef.d.grafted_atk_cd=1
	reef.d._step_boss_mechanics()
	advance(.18)
	await capture("scythe-strike")
	reef.store.unequip(0)
	reef.enter_room("H")
	reef.d.targets[0].hp=reef.d.targets[0].maximum/2
	reef.d._step_boss_mechanics()
	advance(.8)
	await capture("claw")
