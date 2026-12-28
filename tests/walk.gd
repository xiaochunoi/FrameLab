extends "res://tests/hitstop.gd"
const Gait=preload("res://battle/footwork.gd")

func capture(id):
	if DisplayServer.get_name()=="headless": return
	ui.queue_redraw()
	await settle()
	root.get_texture().get_image().save_png("res://.local/"+id+".png")

func hold(k,down):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=down
	ui._input(e)

func check_steps(w):
	for d in 2:
		var sheet=w.strips[d].get_image()
		expect(sheet.get_size()==Vector2i(3072,288),"eight poses")
		var drawings={}
		for k in 8:
			var frame=sheet.get_region(Rect2i(384*k,0,384,288))
			var bounds=frame.get_used_rect()
			expect(bounds.end.y==264 and bounds.position.y>=32 and bounds.size.y>=215 and bounds.position.x>0 and bounds.end.x<384,"A registration")
			expect(frame.get_region(Rect2i(0,254,384,10)).get_used_rect().size.x>=14,"A sole on ground")
			drawings[hash(frame.get_data())]=true
		expect(drawings.size()==8,"A has eight distinct poses")

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.local"))
	ui=preload("res://main.tscn").instantiate()
	var s=ui.studio
	var w=s.walk
	root.add_child(ui)
	ui.set_process(false)
	root.size=Vector2i(1600,960)
	key(KEY_BACKSPACE)
	key(KEY_LEFT)
	expect(s.menu.cursor==20,"menu left wraps")
	await capture("walk-menu")
	key(KEY_ENTER)
	expect(s.page=="walk" and w.strips.size()==2,"menu enters")
	check_steps(w)
	key(KEY_F)
	key(KEY_P)
	for j in 12: key(KEY_N)
	await capture("walk-grid")
	expect(w.tick==12,"sync selection")
	key(KEY_X)
	key(KEY_O)
	key(KEY_I)
	key(KEY_BRACKETLEFT)
	expect(w.tick==8 and w.mirror and w.ghost and not w.guide,"solo")
	key(KEY_O)
	key(KEY_I)
	key(KEY_B)
	expect(w.back==1,"retreat")
	hold(KEY_D,true)
	w.step()
	expect(w.back==1 and w.distance<0 and w.playing,"mirrored retreat")
	hold(KEY_D,false)
	expect(not w.playing,"release")
	key(KEY_T)
	for j in 150: w.step()
	expect(w.back==1 and absf(w.distance-w.lap)<78.41,"roundtrip")
	w.restart(w.ROUNDTRIP)
	for j in 84: w.step()
	expect(w.back==0 and w.tick==0 and is_equal_approx(w.lap,w.distance),"roundtrip end on planted stance")
	for rate in 4:
		w.restart(w.FORWARD)
		w.speed=rate
		w.advance(10.0/60.0)
		expect(w.tick==[1,2,5,10][rate],"slow motion")
	w.restart(w.MANUAL)
	hold(KEY_D,true)
	for j in 100: w.step()
	hold(KEY_D,false)
	await capture("walk-scroll")
	await press("cell4")
	expect(not w.playing and w.tick==16,"thumbnail")
	key(KEY_L)
	await press("local")
	expect(w.local,"in-place")
	await press("local")
	w.restart(w.ROUNDTRIP)
	key(KEY_X)
	key(KEY_TAB)
	g=ui.arena
	g.set_physics_process(false)
	g.muted=true
	expect(g.links.playing,"live")
	var a=g.links.lanes[0]
	var player=a.fighters[0]
	var x=player.x
	g.held[KEY_A]=true
	for i in 24: g.step()
	expect(player.walk_back and absf(x-player.x-24*Gait.speed(true))<0.001,"back speed")
	await snap("walk-battle")
	g.held.clear()
	g.held[KEY_D]=true
	for i in 80: g.step()
	var frozen=player.walk_distance
	for i in 10: g.step()
	expect(player.state=="walk" and not player.walk_back and is_equal_approx(player.walk_distance,frozen),"no walking through boss")
	g.held.clear()
	key(KEY_J)
	for i in 60: g.step()
	expect(a.hits==2,"walk to combo")
	key(KEY_BACKSPACE)
	s.open(ui,"fight")
	g.held[KEY_A]=true
	for i in 150: g.step()
	var p=g.fighters[0]
	frozen=p.walk_distance
	for i in 6: g.step()
	expect(p.x==38 and is_equal_approx(frozen,p.walk_distance),"stage edge")
	key(KEY_BACKSPACE)
	s.open(ui,"walk")
	print("Footwork: ",checks," checks, ",errors," failures")
	quit(int(errors>0))
