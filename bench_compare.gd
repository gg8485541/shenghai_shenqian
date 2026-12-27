extends RefCounted
# 17 号 §6.3：同装开关效果 12/45 秒多场景只读对照器与触发失败原因诊断
# 纯只读仿真：绝不写入存档、不消耗材料、不推进追猎/培养/连胜。

const Fight = preload("res://reef_fight.gd")
const Registry = preload("res://organ_registry.gd")

const SCENARIOS := [
	{"id": "boss", "name": "单体首领", "desc": "泄压肉渠 H 司闸官 · 检验单体输出、破拆与循环"},
	{"id": "squad", "name": "双排群怪", "desc": "泄压肉渠 C 房前盾后蟾 · 检验群伤、拖拽与后排追击"},
	{"id": "volley", "name": "十发齐射", "desc": "每 4.0 秒十连微弹（10×3 伤）· 检验镜面折射与护膜挡伤"},
	{"id": "pressure", "name": "持续高压", "desc": "加压炼血熔炉双波 · 检验续航、有效治疗/溢出与低血触发"},
]

static func _sim_once(parts: Array, effects: Dictionary, focus_slot: int, scenario_id: String, duration_sec: int, heart: String, gene_seeds: Dictionary, auto_policy: Dictionary, seed_val: int, custom_links: Dictionary = {}) -> Dictionary:
	var p_use := parts.duplicate()
	var fx_use := effects.duplicate(true)
	var f := Fight.new(p_use, true, true, 50 if int(p_use[0]) == 0 else 0, 0, true, fx_use, gene_seeds.duplicate(true), heart)
	f.auto_policy = auto_policy.duplicate(true)
	f.custom_links = custom_links.duplicate(true)
	var run_cfg := {"zone": "reef", "room": "H", "depth": 1, "hp": f.max_hp, "charge": 0, "ward": 0.0, "path": "B", "side": 4, "cool": [], "seed": seed_val, "links": custom_links.duplicate(true)}
	match scenario_id:
		"squad":
			run_cfg["zone"] = "reef"
			run_cfg["room"] = "C"
			run_cfg["path"] = "C"
		"volley":
			run_cfg["zone"] = "reef"
			run_cfg["room"] = "B"
			run_cfg["path"] = "B"
		"pressure":
			run_cfg["zone"] = "furnace"
			run_cfg["room"] = "F"
			run_cfg["depth"] = 2
			run_cfg["path"] = "B"
	f.enter(run_cfg)
	# 为 45 秒高压/齐射/首领稳定测试防止过早清空靶子，给齐射场景注入每 4.0s 十连弹幕
	if scenario_id == "volley":
		for u in f.targets:
			u.maximum = maxi(int(u.maximum), 3000)
			u.hp = int(u.maximum)
	var max_ticks := clampi(duration_sec, 12, 45) * 100
	var pressure_gain := 0
	var prev_p := int(f.pressure)
	var cast_serial := 9000
	for _t in max_ticks:
		if f.over():
			break
		if scenario_id == "volley" and f.clock > 0 and f.clock % 400 == 0:
			cast_serial += 1
			var shooter: int = int(f.victim())
			for m in 10:
				f.deliver_enemy_projectile(cast_serial, shooter, 3.0, m == 9)
				if f.over():
					break
		f.tick()
		if int(f.pressure) > prev_p:
			pressure_gain += int(f.pressure) - prev_p
		prev_p = int(f.pressure)
	var slot_casts := 0
	if focus_slot >= 0 and focus_slot < f.stats.size():
		slot_casts = int(f.stats[focus_slot][0]) + int(f.stats[focus_slot][1]) + int(f.stats[focus_slot][2])
	var slot_direct := int(f.slot_dmg[focus_slot]) if (focus_slot >= 0 and focus_slot < f.slot_dmg.size()) else 0
	var wait_ticks := int(f.slot_wait_ticks[focus_slot]) if (focus_slot >= 0 and focus_slot < f.slot_wait_ticks.size()) else 0
	return {
		"total_dealt": int(f.dealt),
		"slot_direct_dmg": slot_direct,
		"effective_heal": snappedf(float(f.heal_effective_total), 0.1),
		"overflow_heal": snappedf(float(f.heal_overflow_total), 0.1),
		"blocked_dmg": snappedf(float(f.blocked_total), 0.1),
		"interrupts": int(f.interrupt_count),
		"breaks": int(f.break_count),
		"pressure_gain": pressure_gain,
		"wait_sec": snappedf(float(wait_ticks) * 0.01, 0.01),
		"casts": slot_casts,
		"end_hp": int(f.hp),
		"max_hp": int(f.max_hp),
		"clock_sec": snappedf(float(f.clock) * 0.01, 0.01),
		"over": f.over(),
	}

static func _diagnose_failures(part_id: int, focus_slot: int, scenario_id: String, duration_sec: int, on_m: Dictionary, off_m: Dictionary) -> Array:
	var reasons: Array = []
	if part_id < 0:
		reasons.append("该槽位当前未装配正式器官（主臂回落素体短钳，其余为空槽）")
		return reasons
	var trig := Registry.trigger_of(part_id)
	var cd_s := Registry.cd_of(part_id)
	if trig == "progress":
		reasons.append("进度型器官无战斗主动触发点（需携带胚胎下潜波次结算生效）")
		return reasons
	if int(on_m.casts) == 0:
		if part_id == 56 and scenario_id != "volley":
			reasons.append("镜面颅骨整轮挡弹未触发：本场景缺少可反射弹幕（请切「十发齐射」对照）")
		elif trig in ["reaction", "passive"]:
			reasons.append("反应/被动触发条件在本场未满足（如未受直击、未达低血或无目标施法）")
		elif part_id == 38 and int(on_m.end_hp) >= int(on_m.max_hp):
			reasons.append("全程满血无流血，自缝针线臂按保护策略保留未出手")
		elif cd_s > float(duration_sec) * 0.6:
			reasons.append("12 秒窗口偏短或被压制未完成出手（建议切 45 秒观察完整循环）")
		else:
			reasons.append("本场 0 次施放（可能因战斗提前结束或等待条件未满足）")
	if float(on_m.wait_sec) >= 2.0:
		reasons.append("因等待触发条件累计等候 %.1f 秒（可检查血线/同步节奏）" % float(on_m.wait_sec))
	var heal_d := float(on_m.effective_heal) - float(off_m.effective_heal)
	var over_d := float(on_m.overflow_heal) - float(off_m.overflow_heal)
	if over_d > 5.0 and over_d > maxf(0.0, heal_d):
		reasons.append("治疗溢出偏高（净溢出 +%.0f > 有效回复 +%.0f，可考虑换输出或配圣膏金心）" % [over_d, maxf(0.0, heal_d)])
	var team_boost := (int(on_m.total_dealt) - int(on_m.slot_direct_dmg)) - (int(off_m.total_dealt) - int(off_m.slot_direct_dmg))
	if int(on_m.slot_direct_dmg) == 0 and team_boost <= 0 and float(on_m.blocked_dmg) <= float(off_m.blocked_dmg) and heal_d <= 0.0 and int(on_m.breaks) <= int(off_m.breaks):
		if reasons.is_empty():
			reasons.append("本件在当前场景收益不明显（建议切换「双排群怪 / 十发齐射 / 持续高压」再测）")
	return reasons

static func run_compare(parts: Array, effects: Dictionary, focus_slot: int, scenario_id: String = "boss", duration_sec: int = 12, heart: String = "heart_embryo", gene_seeds: Dictionary = {}, auto_policy: Dictionary = {}, seed_val: int = 42, custom_links: Dictionary = {}, weapon_only := false) -> Dictionary:
	var slot_i := clampi(focus_slot, 0, 5)
	var part_id := int(parts[slot_i]) if slot_i < parts.size() else -1
	var on_m := _sim_once(parts, effects, slot_i, scenario_id, duration_sec, heart, gene_seeds, auto_policy, seed_val, custom_links)
	var off_parts := parts.duplicate()
	var off_fx := effects.duplicate(true)
	if weapon_only:
		if off_fx.has(slot_i):
			off_fx[slot_i].erase("weapon")
	else:
		if slot_i < off_parts.size():
			off_parts[slot_i] = -1
		off_fx.erase(slot_i)
	var off_m := _sim_once(off_parts, off_fx, slot_i, scenario_id, duration_sec, heart, gene_seeds, auto_policy, seed_val, custom_links)
	# 严格防重复计伤：本件直伤与对队友增伤正交拆分，总增量恒等于 (on_direct - off_direct) + team_boost
	var direct_dmg := int(on_m.slot_direct_dmg)
	var off_direct := int(off_m.slot_direct_dmg)
	var team_boost_dmg := (int(on_m.total_dealt) - direct_dmg) - (int(off_m.total_dealt) - off_direct)
	var net_total_dmg := int(on_m.total_dealt) - int(off_m.total_dealt)
	var fail_reasons := _diagnose_failures(part_id, slot_i, scenario_id, duration_sec, on_m, off_m)
	return {
		"slot": slot_i,
		"weapon_only": weapon_only,
		"part": part_id,
		"part_name": Registry.name_of(part_id) if part_id >= 0 else ("初始短钳" if slot_i == 0 else "空槽"),
		"scenario": scenario_id,
		"duration_sec": duration_sec,
		"seed": seed_val,
		"on": on_m,
		"off": off_m,
		"direct_dmg": direct_dmg,
		"off_direct_dmg": off_direct,
		"team_boost_dmg": team_boost_dmg,
		"net_total_dmg": net_total_dmg,
		"heal_delta": snappedf(float(on_m.effective_heal) - float(off_m.effective_heal), 0.1),
		"overflow_delta": snappedf(float(on_m.overflow_heal) - float(off_m.overflow_heal), 0.1),
		"blocked_delta": snappedf(float(on_m.blocked_dmg) - float(off_m.blocked_dmg), 0.1),
		"break_delta": int(on_m.breaks) - int(off_m.breaks),
		"interrupt_delta": int(on_m.interrupts) - int(off_m.interrupts),
		"pressure_delta": int(on_m.pressure_gain) - int(off_m.pressure_gain),
		"fail_reasons": fail_reasons,
	}
