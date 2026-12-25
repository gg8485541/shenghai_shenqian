extends SceneTree
# 19 号方案 4 张 1600x900 实机验收截图生成器：
# 1. build/loot-ui-drop.png         战后掉落演出（样本/素白/精工蓝/畸变紫+遗物/禁忌畸变液 + 多部位正交光效 + 飞行拖尾 + 顶部战利品囊）
# 2. build/loot-ui-drawer-loot.png  航线页新顶栏 + 本趟战利品抽屉（完整器官卡片网格 + 样本/触媒/营养液汇总）
# 3. build/loot-ui-drawer-build.png 状态与羁绊抽屉（左栏角色状态/心脏/基因种子/六槽，右栏已激活+临近激活共鸣）
# 4. build/loot-ui-bell.png         升级后的潜钟段尾结算页（彩色品质图标行 + 查看全部战利品按钮）

const LootUi := preload("res://loot_ui.gd")

func _init():
	call_deferred("_run")

func _capture(node: Node, path: String):
	for _k in 5:
		if node and node.get("paused") != null:
			node.paused = false
		if node and node.has_method("queue_redraw"):
			node.queue_redraw()
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img.save_png(path) != OK:
		push_error("Failed to save " + path)
		quit(1)
	print("Saved " + path)

func _run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	root.size = Vector2i(1600, 900)

	var reef = load("res://reef.tscn").instantiate()
	root.add_child(reef)
	reef.set_process(false)
	reef.sound.muted = true

	# 装配代表性六槽、心脏与基因种子，确保共鸣与状态面板内容饱满
	var st = reef.store
	st.data.boss_wins = 4
	st.data.bell_unlocked = true
	st.data.furnace_unlocked = true
	st.data.spire_unlocked = true
	st.data.chamber_unlocked = true
	st.data.dive_zone = "furnace"
	st.data.heart = "heart_brass"
	st.data.gene_seeds = {"frame": "seed_ossmodula", "dermal": "seed_vent_spines", "gland": "seed_furnace_gland"}
	st.data.hunt = 1
	var u0: int = st.add_organ(0, "purple", "ember_echo", "boss", "brass_order", "relic_ichor_leech", 2)
	var u1: int = st.add_organ(2, "blue", "shatter_ward", "drop", "bone_court")
	var u2: int = st.add_organ(4, "purple", "", "drop", "heretic_lab")
	var u3: int = st.add_organ(6, "blue", "", "drop", "deep_abyss")
	var u4: int = st.add_organ(7, "white", "", "drop", "brass_order")
	var u5: int = st.add_organ(8, "blue", "", "drop", "brood_hive")
	st.data.presets[st.data.active_preset].slots = {"0": str(u0), "1": str(u1), "2": str(u2), "3": str(u3), "4": str(u4), "5": str(u5)}

	var demo_haul: Array = [
		{"kind": "organ", "part": 0, "slot": 0, "rarity": "purple", "faction": "brass_order", "relic": "relic_ichor_leech", "relic_tier": 2, "amount": 1, "is_new": true, "broken": true, "reason": "精准破拆", "source": "修会司闸官", "title": "肉钻", "full_name": "暴胀肉钻臂", "outcome": "完整件 · 圣膏回流2", "won": true},
		{"kind": "organ", "part": 2, "slot": 1, "rarity": "blue", "faction": "bone_court", "relic": "", "relic_tier": 0, "amount": 1, "is_new": false, "broken": true, "reason": "精准破拆", "source": "齿轮盾卫", "title": "锯盾", "full_name": "折跃锯齿盾", "outcome": "完整件", "won": true},
		{"kind": "organ", "part": 4, "slot": 2, "rarity": "white", "faction": "wild", "relic": "", "relic_tier": 0, "amount": 1, "is_new": false, "broken": false, "reason": "直接击杀", "source": "血泵司祭", "title": "锅炉", "full_name": "双联高压锅炉", "outcome": "完整件", "won": true},
		{"kind": "organ", "part": 6, "slot": 3, "rarity": "blue", "faction": "deep_abyss", "relic": "", "relic_tier": 0, "amount": 1, "is_new": true, "broken": true, "reason": "精准破拆", "source": "深海电母", "title": "复眼", "full_name": "复眼狙击颅冠", "outcome": "完整件", "won": true},
		{"kind": "organ", "part": 7, "slot": 4, "rarity": "purple", "faction": "brood_hive", "relic": "", "relic_tier": 0, "amount": 1, "is_new": false, "broken": true, "reason": "精准破拆", "source": "骨翼秃鹫", "title": "蜂巢", "full_name": "六联发条蜂巢", "outcome": "完整件", "won": true},
		{"kind": "sample", "part": 9, "slot": 5, "rarity": "sample", "faction": "rot_garden", "relic": "", "relic_tier": 0, "amount": 3, "is_new": false, "broken": true, "reason": "精准破拆", "source": "腐生毒蟾", "title": "蛙足", "full_name": "筋腱蛙足", "outcome": "样本 +3", "won": true},
		{"kind": "catalyst", "part": -1, "slot": -1, "catalyst_id": "aberrant_fluid", "rarity": "special", "faction": "wild", "relic": "", "relic_tier": 0, "amount": 1, "is_new": false, "broken": false, "reason": "章节裂隙", "source": "章节裂隙", "title": "禁忌畸变液", "full_name": "禁忌畸变液", "outcome": "禁忌畸变液 ×1", "won": true},
		{"kind": "nutrition", "part": -1, "slot": -1, "rarity": "nutrition", "faction": "wild", "relic": "", "relic_tier": 0, "amount": 16, "is_new": false, "broken": false, "reason": "首领通关", "source": "首领通关", "title": "营养液", "full_name": "营养液", "outcome": "营养液 +16", "won": true},
	]

	reef.trip = {
		"zone": "furnace", "phase": "fight", "room": "G",
		"hp": 112, "ward": 26, "cool": [], "charge": 72,
		"depth": 2, "path": "B", "visited": "ABDF", "side": 4,
		"log": ["修会司闸官 · 肉钻 · 精准破拆 · 完整件 · 圣膏回流2", "熔炉首胜 · 开放 +8、深海慢搏心与四层灵视菌塔"],
		"reward_log": [], "last_battle_loot": demo_haul.slice(0, 6), "haul_loot": demo_haul,
		"amount": 16, "points": 40, "seed": 42, "route": 0, "goal": 1, "stop": "", "wins": 1,
		"attempt": 1, "settled_rooms": [], "claimed_contracts": [],
		"mutations": ["mut_bloodclock", "mut_field_suture", "mut_pact_greed"],
		"pending_mutation_offer": [], "mutation_node": "", "resume_phase": "", "pending_continue": "", "claimed_nodes": [],
	}
	reef.journey.r = reef.trip

	# 1. 战斗胜利后掉落演出定格帧（前两件正在飞往顶部战利品囊，中间四件处于品质×部位光效揭示态）
	reef.fight()
	reef.paused = false
	reef.ended = 1.0
	reef.time = 1.5
	var built: Dictionary = LootUi.build_anim_entries(demo_haul.slice(0, 6), {}, LootUi.COMBAT_BAG_CENTER, true)
	reef.loot_anim = built.entries
	reef.loot_anim_end = float(built.end_t)
	reef.loot_anim_active = true
	reef.loot_anim_t = 0.88
	reef.bag_pulse = 0.72
	reef.bag_pulse_col = Color("c96bff")
	reef.paused = false
	await _capture(reef, "res://build/loot-ui-drop.png")

	# 2. 航线页新顶栏 + 本趟战利品抽屉
	reef.loot_anim_active = false
	reef.bag_pulse = 0.0
	reef.show_page("fork")
	reef.inspect_drawer = "loot"
	await _capture(reef, "res://build/loot-ui-drawer-loot.png")

	# 3. 状态与羁绊抽屉
	reef.inspect_drawer = "build"
	await _capture(reef, "res://build/loot-ui-drawer-build.png")

	# 4. 升级后的潜钟段尾结算页
	reef.inspect_drawer = ""
	reef.show_page("bell")
	await _capture(reef, "res://build/loot-ui-bell.png")

	reef.queue_free()
	quit(0)
