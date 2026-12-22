extends SceneTree
# godot --audio-driver Dummy --script spire_preview.gd
const Lab = preload("res://lab_data.gd")
const Run = preload("res://reef_run.gd")
var reef

class Board extends Node2D:
	var ed=preload("res://enemy_draw.gd").new()
	func _draw():
		draw_rect(Rect2(0,0,1600,900),Color("0d1c2a"))
		for sp in 4:
			var x=266+sp*370
			draw_string(ThemeDB.fallback_font,Vector2(x-100,53),["盲视菌卫","深海电母","圣庭骨祭","神经菌母"][sp],HORIZONTAL_ALIGNMENT_CENTER,200,25,Color("efd39d"))
			for row in 3:
				var p=Vector2(x,205+row*273)
				if sp==0:
					draw_string(ThemeDB.fallback_font,Vector2(25,p.y),["蓄力","破拆","嫁接"][row],HORIZONTAL_ALIGNMENT_LEFT,-1,21,Color("8fd5ce"))
					draw_line(Vector2(96,p.y+133),Vector2(1550,p.y+133),Color("2a3c49"))
				var limb={"broken":row==1,"grafted":row==2}
				if row==2:
					limb.limb_part=["arm_shield","arm_drill","gland_eye","back_hive"][sp]
					limb.faction_variant=["bone_court","brass_order","deep_abyss","brass_order"][sp]
				ed.draw_spire(self,sp,{"limbs":[limb]},p,.93,0.95,0,.75 if row==0 else 0)

func _init():
	call_deferred("run")

func capture(key):
	reef.paused=false
	reef.mouse=Vector2.ZERO
	reef.queue_redraw()
	await RenderingServer.frame_post_draw
	var code=root.get_texture().get_image().save_png("res://build/spire-"+key+".png")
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
	s.data.spire_unlocked=true
	s.data.dive_zone="spire"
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
		reef.d.boss_regen_tick=reef.d.boss_regen_max-1
		reef.d.tick()
		reef._advance_visuals(1.1)
		await capture("break-%d"%part)
	reef.hide()
	root.add_child(Board.new())
	await capture("split")
	quit()
