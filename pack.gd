extends SceneTree
# Use the Windows release template matching the Godot version running this script.
func _init():
	var pack=PCKPacker.new()
	var paths=["organ_registry.gd","ward_layers.gd","enemy_draw.gd","reef.tscn","reef.gd","reef_fight.gd","reef_run.gd","organ_gen.gd","organ_draw.gd","ribbon_draw.gd","aberration_draw.gd","aberration_rig.gd","vfx_draw.gd","ui_chrome.gd","loot_ui.gd","shaders/aberration.gdshader","shaders/bg_grade.gdshader","art/vfx/combat_vfx.png","art/ui/brass_frames.png","engine_room.tscn","circuit.gd","engine_room.gd","arena.tscn","arena.gd","vault.gd","ink.gd","anatomy.gd","duel.gd","sound.gd","lab.tscn","lab.gd","lab_data.gd"]
	paths.append_array(["menu.tscn","menu.gd","preferences.gd","art/menu/bg.png"])
	paths.append_array(["canal.gd","art/gate/canal.png","art/gate/parts.png"])
	paths.append_array(["diver.gd","art/rig/workbench.png","art/rig/base.png","art/rig/organs.png","art/rig/batch1a_organs.png","art/rig/crawler_body.png","art/rig/crawler_parts.png","art/rig/mutant_frames.png","art/rig/batch1b_organs_a.png","art/rig/batch1b_organs_b.png","art/rig/batch1b_blueprints.png","art/rig/batch2_organs_a.png","art/rig/batch2_organs_b.png","art/rig/batch2_blueprints.png","art/rig/batch3_organs_a.png","art/rig/batch3_organs_b.png","art/rig/batch3_blueprints_hover.png","art/rig/batch4_organs_a.png","art/rig/batch4_organs_b.png","art/rig/batch4_organs_c.png","art/lab/specimens.png","art/reef/enemies.png","art/bell/workshop_bg.png","art/bell/split.png","art/bell/overseer.png","art/culture/jaw_parts.png","art/culture/micro_organs.png","art/culture/forbidden_parts.png","art/culture/aberration_parts.png","art/culture/ribbon_flesh.png","art/culture/ribbon_insect.png","art/culture/ribbon_sacred.png","art/culture/ribbon_demon.png","art/culture/ribbon_biomech.png","art/culture/ribbon_spine.png"])
	paths.append_array(["art/lab/conservatory.png","art/lab/vessel.png","art/lab/grafts.png","art/lab/stations.png","art/lab/hearts_and_seeds.png"])
	paths.append_array(["art/spire/cathedral.png","art/spire/choir.png","art/spire/body.png","art/spire/crown.png","art/spire/lung.png","art/spire/bud.png"])
	paths.append_array(["art/furnace/foundry.png","art/furnace/pumps.png"])
	paths.append_array(["art/chamber/ventricle.png","art/chamber/angel.png","art/chamber/court.png"])
	paths.append_array(["art/chamber/creator.png","art/chamber/regalia.png"])
	paths.append_array(["art/endless/abyss_bg.png","art/endless/sovereign.png"])
	paths.append_array(["art/mutations/icons_a.png","art/mutations/icons_b.png","art/mutations/card_frames.png"])
	# 模块化拆件美术（crab / sentinel / hound / matron / shared-kit）
	for sub in ["crab","sentinel","hound","matron","spider","shared"]:
		var dir=DirAccess.open("res://art/rigs/"+sub)
		if dir:
			dir.list_dir_begin()
			var fn=dir.get_next()
			while fn!="":
				if not dir.current_is_dir() and fn.ends_with(".png"):
					paths.append("art/rigs/"+sub+"/"+fn)
				fn=dir.get_next()
			dir.list_dir_end()
	var cfg="user://project.binary"
	if ProjectSettings.save_custom(cfg)!=OK:
		quit(1)
		return
	if pack.pck_start("res://build/圣骸深潜.pck")!=OK:
		quit(1)
		return
	for file in paths:
		if pack.add_file("res://"+file,"res://"+file)!=OK:
			quit(1)
			return
	if pack.add_file("res://project.binary",cfg)!=OK:
		quit(1)
		return
	var cache=ConfigFile.new()
	cache.set_value("", "list", [])
	if cache.save("user://global_script_class_cache.cfg")!=OK or pack.add_file("res://.godot/global_script_class_cache.cfg","user://global_script_class_cache.cfg")!=OK:
		quit(1)
		return
	quit(pack.flush())

