extends SceneTree

const Loadout=preload("res://battle/vfx_loadout.gd")
const Timing=preload("res://sequence.gd")
const Book=preload("res://battle/move_book.gd")
const Profile=preload("res://battle/player_profile.gd")
var errors=0
var checks=0
var folder="user://test-slots-%s-%s/"%[OS.get_process_id(),Time.get_ticks_usec()]

func expect(ok,label):
	checks+=1
	if not ok:
		printerr("FAIL ",label)
		errors+=1

func write(file,text):
	var f=FileAccess.open(file,FileAccess.WRITE)
	f.store_string(text)
	f.close()

func vfx():
	var old=folder+"legacy.cfg"
	var path=folder+"vfx.cfg"
	var first=[0,1,0,1,0,1]
	var latest=[1,0,0,0,0,1]
	var cfg=ConfigFile.new()
	for i in Loadout.IDS.size(): cfg.set_value("choices",Loadout.IDS[i],first[i])
	cfg.save(old)
	var before=FileAccess.get_sha256(old)
	var a=Loadout.new()
	var b=Loadout.new()
	a.choice_path=path
	b.choice_path=path
	expect(a.load_choices(old) and a.choices==first,"legacy six slots")
	expect(FileAccess.file_exists(path+".bak") and FileAccess.get_sha256(old)==before,"legacy untouched")
	expect(b.load_choices(old) and b.choices==first,"first window migration visible")
	a.choices=latest
	expect(a.save_choices(),"A commit")
	b.choices[1]=0
	expect(not b.save_choices() and b.store.conflict,"stale B cannot overwrite")
	expect(b.load_choices(old) and b.choices==latest,"newly loaded choices")
	var lock=ProjectSettings.globalize_path(path+".lock")
	DirAccess.make_dir_absolute(lock)
	expect(not b.save_choices(),"simultaneous commit rejected")
	DirAccess.remove_absolute(lock)
	write(path,"[choices]\ntail=7")
	expect(b.load_choices(old) and b.choices==first and b.store.restored,"recover six slots")
	expect(b.save_choices() and b.read_choices(path+".bak")==first,"preserve valid backup")
	expect(FileAccess.get_sha256(old)==before,"no writes to legacy path")

func timing():
	var old=folder+"legacy.json"
	var path=folder+"timing.json"
	var original=Timing.new()
	original.set_hit_stops(Vector2i(7,11))
	original.edit("x",3)
	expect(original.save_settings(old),"seed old timing")
	var before=FileAccess.get_sha256(old)
	var a=Timing.new()
	var b=Timing.new()
	expect(a.load_settings(path,old) and a.hit_stops()==Vector2i(7,11),"timing migrated")
	expect(b.load_settings(path) and b.hit_stops()==Vector2i(7,11),"read migrated timing")
	a.set_hit_stops(Vector2i(8,12))
	expect(a.save_settings(path),"update timing")
	expect(not b.save_settings(path) and b.store.conflict,"reject stale timing")
	write(path,"{}")
	expect(b.load_settings(path,old) and b.hit_stops()==Vector2i(7,11) and b.store.restored,"timing backup")
	expect(FileAccess.get_sha256(old)==before,"legacy timing untouched")

func moves():
	var a=Book.new()
	var b=Book.new()
	a.path=folder+"moves.cfg"
	b.path=a.path
	a.equip(13)
	b.load_choice()
	expect(b.selected==13 and not a.save_failed,"restore chosen move")
	a.equip(27)
	b.equip(4)
	expect(b.save_failed and b.store.conflict,"reject stale move")
	b.load_choice()
	expect(b.selected==27,"keep newer move")
	write(a.path,"[move]\nid=99")
	b.load_choice()
	expect(b.selected==13 and b.store.restored,"move backup")

func player():
	var path=folder+"player.cfg"
	var win={"practice":false,"result":"胜利","easy":false,"remaining":3600,"a":{"fighters":[{"hp":78},{"hp":0}]}}
	var a=Profile.new()
	var b=Profile.new()
	a.restore(path)
	b.restore(path)
	a.prefs.master=70
	a.seen=true
	a.assign(7,KEY_C)
	a.remember(win,3,41)
	a.remember(win,2,29)
	expect(not a.save_error and a.records.normal.wins==2,"consecutive wins")
	b.prefs.music=20
	win.a.fighters[0].hp=95
	win.remaining=4300
	b.remember(win,5,63)
	expect(not b.save_error and b.records.normal.wins==3,"merge with older window")
	expect(b.records.normal.combo==5 and b.records.normal.damage==63 and b.records.normal.lost==5 and b.records.normal.fastest==1640,"merge personal bests")
	expect(b.mapping[7]==KEY_C and b.prefs.master==70 and b.seen,"keep controls, volume, intro")
	win.a.fighters[1].hp=1
	a.remember(win,1,18)
	a.remember(win,1,18)
	b.remember(win,1,18)
	expect(b.records.normal.wins==6 and b.records.normal.timeouts==3,"merge incremental counters")
	expect(a.prefs.music==20 and not a.save_error,"other setting unchanged")
	a.prefs.music=40
	a.save()
	b.prefs.music=50
	b.save()
	expect(b.conflict and b.save_error,"same setting warns")
	var check=Profile.new()
	check.restore(path)
	expect(check.prefs.music==40 and check.records.normal.wins==6,"older window cannot overwrite")
	write(path,"[player]\nversion=99")
	check.restore(path)
	expect(check.recovered and check.records.normal.wins==6,"recover valid backup")
	check.save()
	expect(not check.save_error and not check.recovered,"save after recovery")

func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	vfx()
	timing()
	moves()
	player()
	print("Save safety ",checks," checks, ",errors," failures")
	quit(int(errors>0))
