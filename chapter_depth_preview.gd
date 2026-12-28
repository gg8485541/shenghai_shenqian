extends SceneTree
# godot_console --audio-driver Dummy --script chapter_depth_preview.gd [-- --frames]
const OUT := "res://build/chapters/"
const ZONES := ["reef","bell","furnace","spire"]
const LABELS := {0:"idle",24:"turn",46:"wind",57:"hit",71:"break4",88:"break5"}
func _init():
	call_deferred("run")

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	root.size=Vector2i(1600,900)
	var frames := "--frames" in OS.get_cmdline_user_args()
	var scene = load("res://reef.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	scene.sound.muted=true
	for zone in ZONES:
		scene.trip={"zone":zone,"phase":"fight","room":"H","hp":96,"ward":24,"cool":[],"charge":60,"depth":1,"path":"B","visited":"ABDEG","side":4,"log":[],"amount":0,"points":30,"seed":42,"route":0,"goal":-1,"stop":"","wins":0,"mutations":[]}
		scene.journey.r=scene.trip
		scene.fight()
		scene.ready_time=0
		await process_frame
		await RenderingServer.frame_post_draw
		await process_frame
		var labels:=LABELS.duplicate()
		if zone=="furnace":
			labels[96]="grab"
			labels[97]="fused"
		for i in (98 if zone=="furnace" else 96):
			if not frames and not labels.has(i):continue
			var t:=float(i)/24
			scene.paused=false
			scene.time=t+0.45
			scene.elapsed=t
			scene.landscape.view=Vector2(cos(t*2),sin(t*2))
			var u:Dictionary=scene.d.targets[0]
			scene.d.clock=int(t*100)
			scene.d.next_hit=195 if i<47 else 550
			u.windup_max=100
			u.windup=clampi(195-scene.d.clock,1,100) if i>=24 and i<47 else 0
			u.windup_kind="mother_pump" if zone=="furnace" else ("priest_eyes" if zone=="spire" else "")
			scene.enemy_flash[0]=maxf(0,0.5-absf(i-57)*0.15)
			scene.d.torn.clear()
			if i==96:
				scene.d.matron_fuse_state="grabbing"
				scene.d.matron_grab_tick=25
			elif i==97:scene.d.matron_fuse_state="fused"
			elif i>=64:scene.d.torn.append(4 if i<80 else 5)
			scene.d.side=4 if i<64 or i>=80 else 5
			scene.queue_redraw()
			await RenderingServer.frame_post_draw
			var img:=root.get_texture().get_image()
			if labels.has(i):
				img.save_png(OUT+zone+"-"+labels[i]+".png")
			if frames and i<96:img.save_jpg(OUT+"%04d.jpg"%(ZONES.find(zone)*96+i),0.97)
			await process_frame
		print(zone," mode ",scene.bg_mat.get_shader_parameter("landscape"))
	scene.queue_free()
	await process_frame
	quit()
