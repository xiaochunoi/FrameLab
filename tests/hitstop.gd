extends "res://tests/reactions.gd"

func check_pair(pair:Vector2i):
	g.reset()
	g.choose_stops(pair)
	key(KEY_J)
	for t in 10: g.step()
	var p=g.fighters[0]
	var c=g.fighters[1]
	expect(g.hit_at==10 and g.freeze_left==pair and g.hits==1,"initial pair "+str(pair))
	for t in range(1,22):
		g.step()
		expect(p.tick==9+maxi(0,t-pair.x) or (t-pair.x>=15 and p.state=="idle"),"hero timing %s %d"%[pair,t])
		expect(c.tick==maxi(0,t-pair.y) or (t-pair.y>=21 and c.state=="idle"),"boss timing %s %d"%[pair,t])
		expect(g.freeze_left==Vector2i(maxi(0,pair.x-t),maxi(0,pair.y-t)),"remaining "+str(pair))
		expect(g.fx[-1].age==t,"spark age")
		expect(g.hits==1 and g.damage==16,"unrepeated hit")

func press(id):
	await settle()
	for button in ui.buttons:
		if button[0]==id:
			var click=InputEventMouseButton.new()
			click.button_index=MOUSE_BUTTON_LEFT
			click.pressed=true
			click.position=button[1].get_center()
			ui._gui_input(click)
			return
	expect(false,"no button "+id)

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.local"))
	ui=preload("res://main.tscn").instantiate()
	root.add_child(ui)
	ui.seq=preload("res://sequence.gd").new()
	root.size=Vector2i(1600,960)
	key(KEY_TAB)
	g=ui.arena
	g.set_physics_process(false)
	g.muted=true
	key(KEY_F4)
	expect(g.timing_panel and g.selected_stops()==Vector2i(5,5),"testing panel")
	for d in [false,true]:
		g.mirrored=d
		for pair in g.PRESETS+[Vector2i(0,20),Vector2i(20,0),Vector2i(3,17),Vector2i(20,20)]:
			check_pair(pair)
	g.mirrored=false
	g.reset()
	g.activate("sync5")
	g.activate("swap_stop")
	expect(g.selected_stops()==Vector2i(8,5),"swap pair")
	g.activate("hero-")
	g.activate("boss+")
	expect(g.selected_stops()==Vector2i(7,6),"independent edit")
	var file="res://.local/hitstop-test.json"
	var seq=preload("res://sequence.gd").new()
	expect(g.seq.save_settings(file) and seq.load_settings(file) and seq.hit_stops()==Vector2i(7,6),"persist custom pair")
	seq.edit("stop",-1)
	expect(seq.hit_stops()==Vector2i(6,6),"editor relinks")
	g.activate("sync4")
	key(KEY_BRACKETRIGHT)
	expect(g.selected_stops()==Vector2i(5,8),"next")
	key(KEY_BRACKETLEFT)
	expect(g.selected_stops()==Vector2i(12,12),"previous")
	g.activate("sync5")
	key(KEY_H)
	key(KEY_J)
	g.step()
	g.activate("sync0")
	for t in 9: g.step()
	expect(g.paused and g.freeze_left==Vector2i(5,8),"punch snapshots clocks at startup")
	g.activate("sync5")
	for t in 6: key(KEY_N)
	expect(g.fighters[0].tick==10 and g.fighters[1].tick==0 and g.freeze_left==Vector2i(0,2),"player released first")
	await snap("stop-panel")
	key(KEY_H)
	g.activate("distance2")
	key(KEY_J)
	for t in 15: g.step()
	expect(g.hits==0 and g.hit_at==-1 and g.stop==0,"whiff")
	g.activate("distance1")
	g.activate("ai1")
	key(KEY_J)
	for t in 10: g.step()
	expect(g.blocks==1 and g.hit_at==-1 and g.freeze_left==Vector2i(5,5),"block keeps shared timing")
	g.activate("ai0")
	g.activate("sync6")
	g.activate("pinned")
	key(KEY_J)
	for t in 10: g.step()
	var x=g.fighters[1].x
	for t in 5: g.step()
	expect(g.fighters[1].x==x,"hold knockback")
	g.step()
	expect(g.fighters[1].x>x and g.fighters[0].tick==9,"boss released first")
	g.activate("pinned")
	g.reset()
	key(KEY_O)
	for t in 420:
		g.step()
		if t%60==9: expect(g.hit_pair==g.PRESETS[t/60],"tour order "+str(t))
	expect(g.hits==7 and g.swings==7,"tour cadence")
	key(KEY_O)
	expect(not g.touring and g.selected_stops()==Vector2i(8,5),"manual setting preserved")
	if DisplayServer.get_name()!="headless":
		await press("sync3")
		expect(g.selected_stops()==Vector2i(8,8),"sync click")
		await press("sync5")
		await press("hero+")
		expect(g.selected_stops()==Vector2i(6,8),"custom click")
		await press("settings")
		expect(not g.timing_panel,"settings panel")
		await press("timing")
		expect(g.timing_panel,"return to timing")
	print("Hit stop: ",checks," checks, ",errors," failures")
	quit(int(errors>0))
