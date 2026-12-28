extends SceneTree
# godot --audio-driver Dummy --script depth_preview.gd [-- --frames]
# 固定时间轴检查菜单、序章、无尽深渊的蓄力与破拆，不读取玩家进度。
const OUT := "res://build/depth/"
const FPS := 30
var frames := "--frames" in OS.get_cmdline_user_args()
var number := 0
var errors := 0

class CloseUp extends Node2D:
	const Art = preload("res://enemy_draw.gd")
	var renderer = Art.new()
	var t := 0.0
	func _draw():
		var bg = renderer.tex(Art.ENDLESS_BG)
		draw_texture_rect(bg,Rect2(-22+18*sin(t*0.7),-14,1644,928),false,Color(0.49,0.52,0.65))
		var wind := smoothstep(2.1,3.8,t)*(1.0-smoothstep(3.8,4.15,t))
		var attack := smoothstep(3.8,4.06,t)*(1.0-smoothstep(4.06,4.7,t))
		renderer.draw_endless_sovereign(self,Vector2(1050-110*attack,811),1.46,t,{
			"wind":wind,"side":0,"echo_mode":"spire"})

func _init():
	call_deferred("run")

func check(ok:bool, msg:String):
	if not ok:
		printerr(msg)
		errors += 1

func check_assets():
	var stage = preload("res://depth_stage.gd")
	var art = preload("res://enemy_draw.gd").new()
	for paths in [stage.MENU,stage.CANAL,stage.BELL,stage.FURNACE,stage.SPIRE]:
		var planes = stage.new()
		check(planes.load_planes(paths) and planes.planes.size()==3,"background planes")
		planes.follow(Vector2(4000,-900),1.0)
		check(planes.view.x<=1.0 and planes.view.y>=-1.0,"camera limits")
	var partial=stage.new()
	for attempt in 2:
		check(not partial.load_planes([stage.BELL[0],"res://missing.png",stage.BELL[2]]) and partial.planes.is_empty(),"flat fallback")
	for spec in [[art.WARDEN_LAYERS,Vector2(752,511)],[art.OVERSEER_LAYERS,Vector2(593,706)],[art.MATRON_LAYERS,Vector2(704,1254)],[art.PRIEST_LAYERS,Vector2(1004,1024)]]:
		check(art._load_boss_layers(spec[0],spec[1]).size()==3,spec[0][0])
	check(art.warden_port(4,0,0)==Vector2(-199,-240) and art.warden_port(5,0,0)==Vector2(188,-239),"drill and shield")
	check(art.CLOCK_HAND-art.CLOCK_PIVOT==Vector2(-257.5,92) and art.CLOCK_CHEST-art.CLOCK_PIVOT==Vector2(-66.5,-99),"hammer and plate")
	check(art.MATRON_NEAR==Vector2(136,-834) and art.MATRON_CORE==Vector2(-12,-808),"matron ring and core")
	check(art.priest_joints(0,0)[0].is_equal_approx(Vector2(396-501,73-1015)*.42),"crown")
	check(art.priest_joints(0,0)[1].is_equal_approx(Vector2(500-501,262-1015)*.42),"lung")
	check(art.sovereign_depth_ready(),"sovereign atlases")
	for wind in [0.0,0.5,1.0]:
		for t in [0.0,1.2,3.7]:
			var pivot := Vector2(1138,672)
			var arm:Vector2=art.sovereign_joint_world(4,pivot,0.92,t,0.0,wind,true)
			var core:Vector2=art.sovereign_joint_world(5,pivot,0.92,t,0.0,wind)
			var body:Transform2D=art.sovereign_transform(pivot,0.92,t,0.0,wind)
			var yaw:float=art.sovereign_yaw(t,wind)
			for part in [4,5]:
				var pixel := Vector2(650,491) if part==4 else Vector2(334,501)
				var local := (pixel-Vector2(433,1520))*0.34
				var expected:Vector2=body*art._sovereign_project(local,yaw,48.0)
				var actual:Vector2=art.sovereign_joint_world(part,pivot,0.92,t,0.0,wind)
				check(actual.distance_to(expected)<1.0,"socket %d"%part)
			check(arm.distance_to(core)>110.0 and arm.y>200.0 and arm.y<570.0,"arm and core picking")
	print("depth assets: ",errors," errors")

func capture(scene, label:String):
	scene.queue_redraw()
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if frames:
		check(image.save_jpg(OUT + "%04d.jpg"%number,0.97) == OK, "frame")
		number += 1
	if not label.is_empty():
		check(image.save_png(OUT + label + ".png") == OK, label)
	await process_frame

func run():
	if DisplayServer.get_name()=="headless":
		check_assets()
		quit(errors)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	seed(25)
	root.size = Vector2i(1600,900)
	for name in ["menu","arena","reef"]:
		var scene = load("res://"+name+".tscn").instantiate()
		root.add_child(scene)
		scene.set_process(false)
		scene.sound.muted = true
		if name == "reef":
			scene.trip = {
				"zone":"endless","phase":"fight","room":"H","hp":96,"ward":24,
				"cool":[],"charge":60,"depth":1,"path":"B","visited":"ABDEG",
				"side":4,"log":[],"amount":0,"points":30,"seed":42,"route":0,
				"goal":-1,"stop":"","wins":0,"mutations":[],
			}
			scene.journey.r = scene.trip
			scene.fight()
			check(scene.enemy_draw.sovereign_depth_ready(),"sovereign layers")
		else:
			check(scene.landscape.sprite != null,"missing " + name)
		if name != "menu":
			scene.ready_time = 0
		await process_frame
		await RenderingServer.frame_post_draw
		await process_frame
		var count := (7 if name == "reef" else 4) * FPS
		var labels := {0:name,60:name+"-turn"}
		if name == "reef":
			labels[112]="charge"
			labels[158]="arm-break"
			labels[200]="core-break"
			check(scene.bg_mat.get_shader_parameter("landscape")==2,"reef canal")
		for i in count:
			if not frames and not labels.has(i):continue
			var t := float(i)/FPS
			scene.landscape.view = Vector2(-cos(t*PI/2.0),sin(t*PI/2.0))
			if name == "menu":
				scene.clock=t
				scene.landscape.animate(scene.landscape.sprite.material,t,false)
			else:
				scene.time = t + 0.85
				if name == "arena":
					scene.landscape.animate(scene.landscape.sprite.material,scene.time,true)
				else:
					scene.elapsed = t
					scene.d.clock = int(t*100)
					scene.d.next_hit = 390 if t<3.90 else 820
					if t>=3.9:scene.events["guard"]=4.75
					scene.d.side=4 if t<4.6 else 5
					for part in [4,5]:
						if t >= (4.6 if part==4 else 6.1) and not part in scene.d.torn:
							scene.d.torn.append(part)
							if frames:scene.receive("limb_break",-1,0,part,"")
					scene.moments.advance(1.0/FPS)
					scene._advance_visuals(1.0/FPS)
					scene.enemy_flash[0] = maxf(0,1-10*minf(absf(t-4.6),absf(t-6.1)))
					check(scene.sovereign_joint(4,true).distance_to(scene.sovereign_joint(5))>110,"joint separation")
			await capture(scene,labels.get(i,""))
		scene.queue_free()
		await process_frame
	var boss := CloseUp.new()
	boss.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	root.add_child(boss)
	for i in 6*FPS:
		if not frames and i!=42:continue
		boss.t = float(i)/FPS
		await capture(boss,"close-up" if i==42 else "")
	boss.queue_free()
	await process_frame
	print("depth preview: ",errors," errors, ",number," frames")
	quit(errors)
