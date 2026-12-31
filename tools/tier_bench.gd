extends SceneTree
const Lab=preload("res://lab_data.gd")
const Fight=preload("res://reef_fight.gd")
const SETS={
	"锅炉":[[0,2,4,33,7,8],"seasons:a","venom:b"],
	"母巢":[[1,3,5,6,28,9],"volley:a","hunt:b"],
	"神经":[[13,19,30,34,26,8],"seasons:b","volley:a"],
	"破拆":[[11,22,4,6,23,37],"cleaver:b","gun:a"],
	"圣盾":[[17,21,31,35,27,8],"swords:a","aegis:b"],
	"菌蚀":[[14,3,5,6,25,9],"venom:a","volley:a"],
	"三臂":[[10,22,32,6,38,37],"swords:b","aegis:b","gun:b"]}
var errors:=0
func _init():
	var args:=OS.get_cmdline_user_args()
	var f:=FileAccess.open("res://build/tiers_"+args[0]+".csv",FileAccess.WRITE)
	f.store_line("build,level,zone,room,seed,win,cs,hp,heal,blocked,breaks,casts,awake,events")
	var cases:=0
	for name_id in SETS:
		if args.size()>1 and name_id not in args:continue
		var spec:Array=SETS[name_id]
		for lv in [10,15]:
			var lab=Lab.new("",false)
			if args[0]=="guarded" and name_id=="菌蚀":
				spec=spec.duplicate(true)
				spec[0][1]=21
			for slot in [2,0,1,3,4,5]:
				lab.data.sockets[slot]=5
				var uid=lab.add_organ(spec[0][slot],"purple","","bench")
				if not lab.equip_to_slot(uid,slot):errors+=1
			for k in range(1,spec.size()):
				var bits=spec[k].split(":")
				lab.data.weapon_rack[bits[0]]={"quality":"gold","level":lv,"picks":{"3":"a","5":"a","10":bits[1]}}
				if not lab.set_weapon([0,1,4][k-1],bits[0]):errors+=1
			var fx=lab.combat_effects()
			if lab.circuit_parts()!=spec[0]:errors+=1
			for zone in ["reef","bell","furnace","spire","chamber"]:
				for room in ["G","H"]:
					for seed_id in [42,107]:
						var d=Fight.new(spec[0],true,true,0,0,true,fx.duplicate(true))
						d.enter({"zone":zone,"room":room,"depth":3,"hp":100,"charge":0,"ward":0.,"path":"B-E","side":4,"cool":[],"seed":seed_id})
						var events:={}
						d.pulse.connect(func(kind,_src,_dst,_amount,label):
							if kind in ["branch","resonate"] and label!="":
								var key:String=str(label).split(" ")[0]
								events[key]=int(events.get(key,0))+1)
						for step in 9000:
							if d.over():break
							d.tick()
						f.store_csv_line(PackedStringArray([name_id,lv,zone,room,seed_id,int(d.over() and d.hp>0),d.clock,d.hp,d.fight_stats.get("heal_effective",0),d.blocked_total,d.break_count,d.mastery.serial,JSON.stringify(d.mastery.awakenings),JSON.stringify(events)]))
						cases+=1
			f.flush()
			print(name_id," +",lv," cases=",cases," errors=",errors)
	f.close()
	print("TIER_BENCH checks=",cases," failures=",errors)
	quit(int(errors!=0))

