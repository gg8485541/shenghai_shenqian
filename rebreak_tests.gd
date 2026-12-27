extends SceneTree
const Fight=preload("res://reef_fight.gd")
const Circuit=preload("res://circuit.gd")
func _init():
	var f=Fight.new(Circuit.FIRE)
	f.enter({"zone":"spire","room":"C","depth":3,"hp":100,"charge":0,"ward":0.0,"path":"C","side":4,"cool":[],"seed":509})
	var u=f.targets[1]
	# 破拆后重新长出韧性，下一击同时清空生命和韧性。
	f.hit(1,1,0,null,999)
	u.shell=1
	u.hp=1
	u.shield=0
	var uid=u.uid
	f.hit(1,200,0,null,50)
	f.clock+=251
	f._tick_statuses()
	var current=f.targets[1]
	var ok=not f.active(1) and current.get("uid","")==uid and current.get("killed",false) and current.has("sk_max") and current.has("atk_max")
	print("REBREAK ",ok," hp=",current.hp," old_respawn=",u.respawn," killed=",u.killed," uid=",current.get("uid",""))
	quit(0 if ok else 1)
