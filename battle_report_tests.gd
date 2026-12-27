extends SceneTree

const Lab=preload("res://lab_data.gd")
const Run=preload("res://reef_run.gd")
const Report=preload("res://battle_report.gd")
var checks:=0
var failed:=0

func check(ok:bool,label:String):
	checks+=1
	if not ok:
		failed+=1
		push_error(label)

func _init():call_deferred("run")

func run():
	var path="user://report_test_%d.json"%Time.get_ticks_usec()
	var s=Lab.new(path,true)
	s.data.boss_wins=1
	var r=load("res://reef.tscn").instantiate()
	root.add_child(r)
	r.set_process(false)
	r.sound.muted=true
	r.store=s
	r.journey=Run.new(s)
	r.trip=r.journey.r
	r.trip.seed=42
	r.enter_room("A")
	var f=r.d
	check(f.review!=null,"review attached")
	f.hp=f.max_hp-4
	f.review.casting=1
	f.heal_player(100,"test")
	check(f.review.healing[1]==4,"exclude overheal")
	var added=f.add_ward(999,"test")
	check(added>0 and is_equal_approx(f.review.wards[1],added),"use actual ward")
	f.add_ward(5,"carry")
	check(f.review.wards[1]==added,"exclude carry")
	f.review.casting=-1
	f.targets[0].shell=1
	f.hit(0,1,0,null,80)
	check(f.review.torn[0]==1,"break credited")
	check(f.review.snapshot(f,"A").damage==f.dealt,"damage totals")
	r.act("lose")
	check(r.trip.last_review.retreat and r.trip.last_review.fatal.is_empty(),"retreat")
	s.data.reef={}
	r.journey=Run.new(s)
	r.trip=r.journey.r
	r.enter_room("A")
	f=r.d
	f.hp=6
	f._named_damage("普攻",2)
	check(f.review.attack=="","clear attack")
	f._status_damage(999,"灼烧")
	r.save_dive(false)
	r.show_page(r.trip.phase)
	var report=r.trip.last_review
	check(report.lost==6 and report.fatal.source=="灼烧" and report.fatal.after==0,"cap lethal loss")
	check("灼烧" in report.tip and not report.retreat,"contextual advice")
	check(s.save(),"write save")
	var damaged=report.duplicate(true)
	damaged.rows[1]={}
	check(not Report.valid(damaged),"reject broken rows")
	var passive=Report.new()
	passive.support("sucker",3,false)
	check(passive.healing[5]==3,"delayed effect")
	var again=Lab.new(path,true)
	again.load_save()
	check(Report.valid(again.data.last_review) and again.data.last_review.fatal.source=="灼烧","reload")
	r.timeout=1.0
	r.act("review")
	r._process(0.5)
	check(r.review_open and r.timeout==1.0,"pause timer")
	var esc=InputEventKey.new()
	esc.keycode=KEY_ESCAPE
	esc.pressed=true
	r._input(esc)
	check(not r.review_open and r.page=="lost","close modal only")
	r.queue_free()
	await process_frame
	var l=load("res://lab.tscn").instantiate()
	root.add_child(l)
	l.set_process(false)
	l.lab=Lab.new("",false)
	check(not Report.valid(l.lab.data.last_review) and l._next_step()[1]=="dive","fresh trial")
	l.lab.data.boss_wins=1
	l.lab.data.gift_slot=1
	check(l._next_step()[1]=="tab_grow","gift guide")
	l.run_action("guide_next")
	check(not l.lab.data.gift_claimed and l.tab=="grow","guide does not spend")
	l.lab=again
	l.tab="hub"
	l.run_action("review")
	check(l.review_open,"hub review")
	l.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("BATTLE_REPORT_TESTS checks=",checks," failures=",failed)
	quit(int(failed>0))
