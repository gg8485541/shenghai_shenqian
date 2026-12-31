extends SceneTree
# Use the Windows release template matching the Godot version running this script.
func _init():
	var pack=PCKPacker.new()
	var paths=["ascension_vfx.gd","arm_weapons.gd","weapon_vfx.gd","weapon_mastery.gd","weapon_ink.gd","trio_ink.gd","weapon_art.gd","weapon_evolution.gd","organ_registry.gd","ward_layers.gd","bench_compare.gd","enemy_draw.gd","enemy_fall.gd","reef.tscn","reef.gd","combat_moments.gd","battle_report.gd","reef_fight.gd","reef_run.gd","organ_gen.gd","organ_draw.gd","ribbon_draw.gd","aberration_draw.gd","aberration_rig.gd","vfx_draw.gd","part_vfx.gd","combat_brush.gd","art/vfx/paint_fragments.png","shaders/ward_edge.gdshader","shaders/fusion_flow.gdshader","ui_chrome.gd","loot_ui.gd","shaders/aberration.gdshader","shaders/bg_grade.gdshader","art/vfx/combat_vfx.png","art/vfx/part_ambient_vfx.png","art/vfx/boss_elite_vfx.png","art/vfx/element_zone_vfx.png","art/rig/animated_claws.png","art/rig/animated_parts_b2.png","art/ui/brass_frames.png","art/ui/bag_vault_icons.png","engine_room.tscn","circuit.gd","engine_room.gd","arena.tscn","arena.gd","vault.gd","ink.gd","anatomy.gd","duel.gd","sound.gd","audio_manager.gd","lab.tscn","lab.gd","lab_data.gd"]
	paths.append_array(["combat_motion.gd","culture_attachment.gd","arm_mount_catalog.gd","arm_fusion.gd","arm_fusion_vfx.gd","arm_actions.gd","arm_impact.gd","tools/vine_lance/rotor.gd","tools/vine_lance/mantis.gd","tools/vine_lance/tendril.gd","tools/vine_lance/cleaver.gd"])
	paths.append_array(["weapon_finale.gd","weapon_counter.gd","weapon_traits.gd","weapon_traits_vfx.gd","sword_ascension.gd","blade_cast.gd","ritual_cast.gd","art/vfx/ritual_cast.png","storm_raven.gd","art/vfx/storm_raven.png","bow_effects.gd","weapon_finish.gd","art/vfx/weapon_paint.png","art/vfx/relic_v4.png"])
	for sheet in preload("res://weapon_art.gd").SHEETS:
		paths.append("art/weapons/"+sheet+".png")
	paths.append_array(["menu.tscn","menu.gd","preferences.gd","art/menu/bg.png"])
	paths.append_array(["canal.gd","art/gate/canal.png","art/gate/parts.png"])
	paths.append_array(["diver.gd","art/rig/workbench.png","art/rig/base.png","art/rig/organs.png","art/rig/batch1a_organs.png","art/rig/crawler_body.png","art/rig/crawler_parts.png","art/rig/mutant_frames.png","art/rig/batch1b_organs_a.png","art/rig/batch1b_organs_b.png","art/rig/batch1b_blueprints.png","art/rig/batch2_organs_a.png","art/rig/batch2_organs_b.png","art/rig/batch2_blueprints.png","art/rig/batch3_organs_a.png","art/rig/batch3_organs_b.png","art/rig/batch3_blueprints_hover.png","art/rig/batch4_organs_a.png","art/rig/batch4_organs_b.png","art/rig/batch4_organs_c.png","art/lab/specimens.png","art/reef/enemies.png","art/bell/workshop_bg.png","art/bell/split.png","art/bell/overseer.png","art/culture/jaw_parts.png","art/culture/micro_organs.png","art/culture/forbidden_parts.png","art/culture/aberration_parts.png","art/culture/ribbon_flesh.png","art/culture/ribbon_insect.png","art/culture/ribbon_sacred.png","art/culture/ribbon_demon.png","art/culture/ribbon_biomech.png","art/culture/ribbon_spine.png"])
	paths.append_array([
		"showcase_hunter.gd",
		"showcase_grips.gd",
		"body_rig.gd",
		"body_graft.gd",
		"body_install.gd",
		"art/rig/body_v1/arms.png",
		"art/rig/body_v1/body.png",
		"art/rig/body_v1/palms.png",
		"art/rig/hunter_stage1/anchors.json",
		"art/rig/diver_layers/arm/hand.png",
		"art/rig/diver_layers/arm/palm.png",
		"art/rig/diver_layers/arm/upper_arm.png",
		"art/rig/diver_layers/arm/forearm.png",
		"art/rig/diver_layers/arm/shoulder_cap.png",
		"art/rig/diver_layers/leg/thigh.png",
		"art/rig/diver_layers/leg/shin.png",
		"art/rig/diver_layers/leg/boot.png",
		"art/rig/diver_layers/head/shell.png",
		"art/rig/diver_layers/head/side_cap.png",
		"art/rig/diver_layers/head/visor.png",
		"art/rig/diver_layers/torso/suit_clean.png",
	])
	paths.append_array(["art/lab/conservatory.png","art/lab/vessel.png","art/lab/grafts.png","art/lab/stations.png","art/lab/hearts_and_seeds.png"])
	paths.append_array(["art/spire/cathedral.png","art/spire/choir.png","art/spire/body.png","art/spire/crown.png","art/spire/lung.png","art/spire/bud.png"])
	paths.append_array(["art/furnace/foundry.png","art/furnace/pumps.png"])
	paths.append_array(["art/chamber/ventricle.png","art/chamber/angel.png","art/chamber/court.png"])
	paths.append_array(["art/chamber/creator.png","art/chamber/regalia.png"])
	var renderer=preload("res://enemy_draw.gd")
	var stage=preload("res://depth_stage.gd")
	paths.append("depth_stage.gd")
	for path in stage.MENU+stage.CANAL+stage.BELL+stage.FURNACE+stage.SPIRE+renderer.SOVEREIGN_LAYERS+renderer.WARDEN_LAYERS+renderer.OVERSEER_LAYERS+renderer.MATRON_LAYERS+renderer.PRIEST_LAYERS:
		paths.append(path.trim_prefix("res://"))
	for layer in renderer.CREATOR_LAYERS+renderer.CHAMBER_LAYERS:
		paths.append(renderer.DEPTH_DIR.trim_prefix("res://")+layer+".png")
	paths.append_array(["art/endless/abyss_bg.png","art/endless/sovereign.png"])
	paths.append_array(["art/bosses/abyssal_whale.png","art/bosses/iron_lung.png","art/bosses/thousand_eye.png","art/bosses/janus_split.png","art/bosses/rogue_sculptor.png","art/bosses/black_lotus.png"])
	paths.append_array(["art/mutations/icons_a.png","art/mutations/icons_b.png","art/mutations/card_frames.png"])
	# 猎人标准人体 V1 分层素材
	var h_dir=DirAccess.open("res://art/rig/hunter_stage1")
	if h_dir:
		h_dir.list_dir_begin()
		var hfn=h_dir.get_next()
		while hfn!="":
			if not h_dir.current_is_dir() and hfn.ends_with(".png"):
				paths.append("art/rig/hunter_stage1/"+hfn)
			hfn=h_dir.get_next()
		h_dir.list_dir_end()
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
	# 原创 BGM 音轨
	var bgm_dir=DirAccess.open("res://audio/bgm")
	if bgm_dir:
		bgm_dir.list_dir_begin()
		var bfn=bgm_dir.get_next()
		while bfn!="":
			if not bgm_dir.current_is_dir() and (bfn.ends_with(".wav") or bfn.ends_with(".ogg") or bfn.ends_with(".mp3")):
				paths.append("audio/bgm/"+bfn)
			bfn=bgm_dir.get_next()
		bgm_dir.list_dir_end()
	# 仅正式包关闭开发入口，项目内运行和独立试玩不受影响。
	ProjectSettings.set_setting("application/config/production_build",true)
	var cfg="user://project.binary"
	if ProjectSettings.save_custom(cfg)!=OK:
		quit(1)
		return
	var version=Engine.get_version_info()
	if version.major!=4 or version.minor!=8:
		push_error("Build requires Godot 4.8")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/4.8"))
	if pack.pck_start("res://build/4.8/game.pck")!=OK:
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
