extends "res://tests/hitstop.gd"

func capture(id):
	ui.queue_redraw()
	await settle()
	if DisplayServer.get_name()!="headless":
		root.get_texture().get_image().save_png("res://.local/"+id+".png")

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.local"))
	ui=preload("res://main.tscn").instantiate()
	root.add_child(ui)
	ui.set_process(false)
	root.size=Vector2i(1600,960)
	var s=ui.studio
	var a=s.idle
	key(KEY_BACKSPACE)
	expect(s.page=="menu","menu from editor")
	await capture("study-menu")
	key(KEY_RIGHT)
	expect(s.menu.cursor==1,"select attack")
	key(KEY_LEFT)
	key(KEY_ENTER)
	expect(s.page=="idle" and a.pick==1,"enter idle")
	a.playing=true
	a.tick=0
	await capture("idle-grid")
	var strip=a.strip.get_image()
	expect(strip.get_size()==Vector2i(2304,288),"size")
	var base=strip.get_region(Rect2i(0,0,384,288))
	for j in 6:
		var cur=strip.get_region(Rect2i(j*384,0,384,288))
		expect(cur.get_used_rect().end.y==264,"floor")
		expect(cur.get_region(Rect2i(0,244,384,44)).get_data()==base.get_region(Rect2i(0,244,384,44)).get_data(),"shoes locked")
		if j>0: expect(cur.get_data()!=base.get_data(),"breathing pose")
	for t in 60: a.advance(1.0/60.0)
	expect(a.tick==0,"seam")
	key(KEY_P)
	a.advance(1.0)
	expect(not a.playing and a.tick==0,"pause")
	key(KEY_N)
	expect(a.tick==1,"step")
	for j in 6:
		await press("cell"+str(j))
		expect(not a.playing and a.tick==a.START[j],"sync select")
	key(KEY_BRACKETRIGHT)
	expect(a.tick==0,"wrap")
	key(KEY_4)
	expect(a.pick==1,"shortcut cannot change B")
	key(KEY_I)
	key(KEY_O)
	key(KEY_X)
	await press("cell2")
	await capture("idle-solo")
	expect(a.mirror and a.guide and a.ghost,"toggles")
	key(KEY_TAB)
	g=ui.arena
	g.set_physics_process(false)
	g.muted=true
	await capture("idle-fight")
	key(KEY_J)
	for t in 12: g.step()
	expect(g.hits==1,"idle to punch")
	await press("menu")
	expect(s.page=="menu","fight menu")
	var layouts=["compare","trio","effects","","camera","push","push","recoil","recovery"]
	for n in s.menu.ITEMS.size():
		await press("entry_"+str(n))
		var id=s.menu.ITEMS[n][0]
		if n==0:
			expect(s.applied==1,"B active")
		elif id in s.poses: expect(s.page==id and not g.active,id)
		elif id=="walk": expect(s.page=="walk" and not g.active,"walk")
		elif n==2: expect(s.page=="" and not g.active,"editor")
		else:
			expect(g.active and s.page=="","active "+id)
			if n>=3 and n<=11: expect(g.layout==layouts[n-3],"layout "+id)
			if n==6: expect(g.timing_panel,"hitstop")
			if id.begins_with("tab_"): expect(g.links.active and g.links.Tabs.IDS[g.links.page]==id,"tab "+id)
			if n==18: expect(not g.links.active and g.layout=="","fight")
			if n==19:
				g.step()
				await capture("idle-combo")
				expect(g.links.playing and s.applied==1,"combo idle")
		await press("menu")
		expect(s.page=="menu","back "+id)
	print("Idle and menu: ",checks," checks, ",errors," failures")
	quit(int(errors>0))
