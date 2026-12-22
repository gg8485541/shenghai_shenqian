extends SceneTree
# godot --audio-driver Dummy --script furnace_preview.gd
const Lab = preload("res://lab_data.gd")
const Run = preload("res://reef_run.gd")
var reef

class Board extends Node2D:
	var ed=preload("res://enemy_draw.gd").new()
	func _draw():
		draw_rect(Rect2(0,0,1600,900),Color("1a1117"))
		for i in 3:
			var x=280+i*520
			draw_string(ThemeDB.fallback_font,Vector2(x-210,54),["原生心泵   /   沸血泵臂","破拆空座   /   断管再生","异种嫁接   /   焚炉心囊破拆"][i],HORIZONTAL_ALIGNMENT_CENTER,420,24,Color("ffda9f"))
			var limb={"broken":i==1,"grafted":i==2}
			if i==2:
				limb.limb_part="gland_eye"
				limb.faction_variant="brass_order"
			ed.draw_pump_priest(self,{"limbs":[limb]},Vector2(x,207),1.15,.95,0,.65 if i==0 else 0)
			draw_line(Vector2(x-233,360),Vector2(x+233,360),Color("6a4033"))
			ed.draw_matron(self,{},Vector2(x-21,856),.78,.95,{"pump_broken":i==1,"heart_broken":i==2,"bud":1.0 if i==1 else 0.0,"pump_wind":.8 if i==0 else 0.0})

func _init():
	call_deferred("run")

func capture(key):
	reef.paused=false
	reef.mouse=Vector2.ZERO
	reef.queue_redraw()
	await RenderingServer.frame_post_draw
	var code=root.get_texture().get_image().save_png("res://build/furnace-"+key+".png")
	if code!=OK:quit(code)

func run():
	root.size=Vector2i(1600,900)
	reef=load("res://reef.tscn").instantiate()
	root.add_child(reef)
	reef.set_process(false)
	reef.sound.muted=true
	var s=Lab.new("",false)
	s.data.boss_wins=3
	s.data.bell_unlocked=true
	s.data.furnace_unlocked=true
	s.data.dive_zone="furnace"
	reef.store=s
	reef.journey=Run.new(s)
	reef.trip=reef.journey.r
	reef.trip.seed=42
	reef.trip.visited="A"
	reef.trip.phase="fork"
	reef.show_page("fork")
	await capture("map")
	for room in ["G","H"]:
		reef.enter_room(room)
		for k in 90:
			reef.time+=0.01
			reef._advance_visuals(0.01)
			reef.d.tick()
		await capture(room)
	# Select and break each part through combat, then advance the bud timer for the shot.
	for part in [4,5]:
		reef.enter_room("H")
		reef.d.select_boss_side(part)
		reef.d.targets[0].shell=1
		reef.d.hit(0,1,0,null,50)
		reef._advance_visuals(1.1)
		await capture("empty-%d"%part)
		reef.d.boss_regen_tick=reef.d.boss_regen_max-1
		reef.d.tick()
		reef._advance_visuals(1.1)
		await capture("break-%d"%part)
	reef.hide()
	root.add_child(Board.new())
	await capture("split")
	quit()
