extends RefCounted
# 时间轴分层护膜账本（centisecond 确定性结算，承接 docs/08 第二章）。
# 每层结构：{"amount": float, "source": String, "end_tick": int, "dr": float}
# end_tick == 0 表示无时限护膜（持续至本波/本段结束）。

const EPS := 0.0001

static func prune(ledger: Array, clock: int) -> float:
	var expired := 0.0
	for i in range(ledger.size() - 1, -1, -1):
		var layer: Dictionary = ledger[i]
		var end_t := int(layer.get("end_tick", 0))
		if (end_t > 0 and clock >= end_t) or float(layer.get("amount", 0.0)) <= EPS:
			expired += maxf(0.0, float(layer.get("amount", 0.0)))
			ledger.remove_at(i)
	return expired

static func total(ledger: Array, clock: int = -1) -> float:
	var sum := 0.0
	for layer in ledger:
		var end_t := int(layer.get("end_tick", 0))
		if clock >= 0 and end_t > 0 and clock >= end_t:
			continue
		sum += maxf(0.0, float(layer.get("amount", 0.0)))
	return sum

static func source_total(ledger: Array, source: String, clock: int = -1) -> float:
	var sum := 0.0
	for layer in ledger:
		var end_t := int(layer.get("end_tick", 0))
		if clock >= 0 and end_t > 0 and clock >= end_t:
			continue
		if str(layer.get("source", "")) == source:
			sum += maxf(0.0, float(layer.get("amount", 0.0)))
	return sum

static func guard_dr(ledger: Array, clock: int) -> float:
	var best := 0.0
	for layer in ledger:
		var end_t := int(layer.get("end_tick", 0))
		if end_t > 0 and clock >= end_t:
			continue
		if float(layer.get("amount", 0.0)) > EPS:
			best = maxf(best, clampf(float(layer.get("dr", 0.0)), 0.0, 0.75))
	return best

static func add(ledger: Array, amount: float, max_hp: float, clock: int,
		source: String = "", duration_cs: int = 0, dr: float = 0.0,
		cap_source: bool = true, cap_ratio: float = 1.5) -> Dictionary:
	prune(ledger, clock)
	if amount <= EPS:
		return {"added": 0.0, "overflow": 0.0, "total": total(ledger, clock)}
	var cur := total(ledger, clock)
	var hp_cap := maxf(1.0, max_hp) * maxf(0.5, cap_ratio)
	var allowed := minf(amount, maxf(0.0, hp_cap - cur))
	if cap_source and source != "":
		var src_room := maxf(0.0, amount * 2.0 - source_total(ledger, source, clock))
		allowed = minf(allowed, src_room)
	var overflow := maxf(0.0, amount - allowed)
	if allowed > EPS:
		var end_t := (clock + duration_cs) if duration_cs > 0 else 0
		# 同源无时限且同减伤时合并到一层，防止长战数组膨胀。
		var merged := false
		if end_t == 0:
			for layer in ledger:
				if str(layer.get("source", "")) == source and int(layer.get("end_tick", 0)) == 0 and is_equal_approx(float(layer.get("dr", 0.0)), dr):
					layer["amount"] = float(layer["amount"]) + allowed
					merged = true
					break
		if not merged:
			ledger.append({
				"amount": allowed,
				"source": source,
				"end_tick": end_t,
				"dr": clampf(dr, 0.0, 0.75),
			})
	return {"added": allowed, "overflow": overflow, "total": total(ledger, clock)}

static func consume(ledger: Array, amount: float, clock: int) -> Dictionary:
	prune(ledger, clock)
	if amount <= EPS or ledger.is_empty():
		return {"absorbed": 0.0, "overflow": maxf(0.0, amount), "broken_sources": [], "guards": [], "total": total(ledger, clock)}
	var left := amount
	var absorbed := 0.0
	var broken := []
	var guards:=[]
	# 优先消耗剩余时长最短的临时层，无时限层（end_tick == 0）最后消耗。
	while left > EPS and not ledger.is_empty():
		var pick := 0
		var best_end := 2147483647
		for i in ledger.size():
			var end_t := int(ledger[i].get("end_tick", 0))
			var prio := end_t if end_t > 0 else 2147483646
			if prio < best_end:
				best_end = prio
				pick = i
		var layer: Dictionary = ledger[pick]
		var avail := float(layer.get("amount", 0.0))
		var take := minf(avail, left)
		absorbed += take
		if str(layer.get("source","")).begins_with("aegis"):
			guards.append({"source":layer.source,"amount":take,"end_tick":layer.get("end_tick",0),"broken":avail-take<=EPS})
		left -= take
		if avail - take <= EPS:
			var src := str(layer.get("source", ""))
			if src != "":
				broken.append(src)
			ledger.remove_at(pick)
		else:
			layer["amount"] = avail - take
	return {"absorbed": absorbed, "overflow": maxf(0.0, left), "broken_sources": broken, "guards": guards, "total": total(ledger, clock)}

static func clear(ledger: Array) -> void:
	ledger.clear()
