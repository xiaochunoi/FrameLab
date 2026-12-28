extends SceneTree
const Sequence=preload("res://sequence.gd")
var errors=0
var checks=0
var ui
func expect(ok,desc):
	checks+=1
	if not ok:
		printerr("FAIL ",desc)
		errors+=1

func _initialize():
	call_deferred("run")

func click(x,y):
	for pressed in [true,false]:
		var e=InputEventMouseButton.new()
		e.position=Vector2(x,y)
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=pressed
		ui._gui_input(e)
	await process_frame

func run():
	var m=Sequence.new()
	for mode in 2:
		m.mode=mode
		for r in 4:
			var seen={}
			expect(m.length(r)==29 and m.start(r,Sequence.HIT[r])==9,"duration")
			for t in 29:
				m.seek(t)
				seen[m.source(r,m.frame(r)).y]=true
				expect(m.freeze(r)==(t>=9 and t<=13),"freeze")
			expect(seen.size()==Sequence.COUNTS[r],"distinct poses")
			m.seek(9)
			expect(m.source(r,m.frame(r)).y==(5 if mode else Sequence.HIT[r]),"contact")
	m.seek(0)
	m.running=true
	m.update(1.0)
	expect(m.tick==30,"one second half speed")
	m.update(11.0/30.0)
	expect(m.tick==0,"loop")
	m.looped=false
	m.update(1.0)
	expect(not m.running and m.tick==28,"once")
	m.play()
	expect(m.tick==0 and m.running,"replay")
	m.seek(9)
	m.edit("ticks",1)
	expect(m.total()==30 and m.prefs[0].tracks[2][4].ticks==3,"isolated")
	m.edit("stop",-5)
	expect(m.total()==25 and not m.freeze(2),"stop off")
	m.edit("x",9)
	var testpath="res://.local/roundtrip.json"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.local"))
	expect(m.save_settings(testpath),"save")
	m.edit("y",-7)
	expect(m.save_settings(testpath),"overwrite")
	var copy=Sequence.new()
	expect(copy.load_settings(testpath) and copy.mode==1 and copy.total()==25 and copy.track(2)[4].y==-7 and copy.track(2)[4].x==9,"restore")
	ui=load("res://main.tscn").instantiate()
	root.add_child(ui)
	ui.seq=Sequence.new()
	var s=ui.seq
	s.seek(0)
	await process_frame
	await process_frame
	if DisplayServer.get_name()!="headless":
		await click(1290,870)
		expect(s.tick==9 and not s.running,"seek impact")
		await click(1528,635)
		expect(s.track(2)[4].ticks==4,"stepper")
		await click(1060,575)
		expect(s.tick==8,"step tick")
		await click(160,500)
		expect(s.tick==9,"next drawing")
		await click(156,850)
		expect(s.row==3 and s.tick==0,"select cell")
		await click(1268,43)
		expect(s.mode==1 and s.total()==29,"sampling mode")
		await click(1490,500)
		expect(ui.solo,"single view")
		await click(1310,300)
		expect(s.frame(3)==1,"neighbor")
		await click(93,620)
		await click(590,620)
		expect(s.tick==12,"ruler")
	for r in 4:
		var hashes={}
		for texture in ui.sheets[r]:
			var im=texture.get_image()
			if im.has_mipmaps(): im.clear_mipmaps()
			var b=im.get_used_rect()
			expect(b.end.y==264 and b.position.x>0 and b.end.x<384 and b.position.y>0,"shoe and margin")
			hashes[hash(im.get_data())]=true
		expect(hashes.size()==Sequence.COUNTS[r],"unique images")
	print("FrameLab ",checks," checks, ",errors," failures")
	quit(1 if errors else 0)
