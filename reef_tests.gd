extends SceneTree
const Run=preload("res://reef_run.gd")
const Lab=preload("res://lab_data.gd")

func _init():
	for kit in [Run.Fight.FIRE,Run.Fight.BROOD]:
		for path in ["B","C"]:
			for option in ["E","F"]:
				var lab=Lab.new("",false)
				lab.data.boss_wins=1
				lab.put_growth(lab.add_organ(0))
				var run=Run.new(lab)
				var info=""
				for depth in [1,2]:
					if depth==2:run.deeper()
					for key in ["A",path,"D",option,"H"] if option=="E" else ["A",path,"D","F","G","H"]:
						run.start_room(key)
						var f=Run.Fight.new(kit)
						f.enter(run.r)
						while not f.over() and f.clock<9000:f.tick()
						assert(f.over())
						run.settle(f)
						var count=lab.data.organs.size()
						run.settle(f)
						assert(lab.data.organs.size()==count)
						info+=" %s:%d/%d%s"%[f.room,f.clock/100,f.hp,str(f.torn)]
						if f.hp<=0:break
					if run.r.phase=="lost":break
					assert(run.r.phase=="bell" and run.r.points==depth*(70 if option=="E" else 80))
					assert(lab.data.nutrition==depth*12)
				print(kit[0],path,option,info)
				if run.r.phase=="bell":
					assert(run.candidates().size()==2)
					run.finish("jealous")
					assert("jealous" in lab.species_instincts(0))
				else:assert(run.candidates().is_empty())
	quit()
