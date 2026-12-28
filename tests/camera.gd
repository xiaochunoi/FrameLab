extends "res://tests/hitstop.gd"
const Kick=preload("res://battle/camera_kick.gd")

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
	var graphics=DisplayServer.get_name()!="headless"
	for style in range(1,5):
		for stop in [0,5,8,20]:
			var end=Kick.duration(style,stop)
			for frame in range(end+2):
				var v=Kick.sample(style,frame,1,stop,2,10)
				var swapped=Kick.sample(style,frame,-1,stop,2,10)
				expect(v==v.round() and abs(v.x)<=8 and abs(v.y)<=8,"bounded pixel offset")
				expect(swapped==Vector2(-v.x,v.y),"mirror horizontal only")
				if frame>=end: expect(v==Vector2.ZERO,"returns to zero")
			if style==4:
				expect(Kick.sample(style,maxi(4,stop+1),1,stop,1,10)==Vector2(4,-2),"follow-up impulse")
	key(KEY_Q)
	expect(g.layout=="camera" and g.camera_panel and g.jolt,"camera grid")
	key(KEY_H)
	key(KEY_J)
	for t in 10: g._physics_process(1.0/60)
	expect(g.paused and g.hit_at==10 and g.hits==1 and g.stop==5,"freeze a single impact")
	var initial=g.clock
	if graphics:
		await settle()
		var seen={}
		var aligned={}
		for i in 4:
			var v=g.views[i]
			var shift=g.camera_offset(i+1)
			expect(v.get_child(0).offset==shift and v.get_child(0).get_child(0).position==shift,"body and backdrop move together")
			var img=v.get_texture().get_image()
			seen[hash(img.get_data())]=true
			var rect=Rect2i(Vector2i(16,16)+Vector2i(shift*2),Vector2i(564,264))
			aligned[hash(img.get_region(rect).get_data())]=true
		expect(seen.size()==4,"distinct panels")
		expect(aligned.size()==1,"same image after undoing displacement")
		await press("cam3")
		expect(g.camera_style==3 and not g.compare,"click to enlarge")
		await press("power2")
		expect(g.camera_offset()==Vector2(8,-5),"150 percent")
		await snap("maxshake")
		await press("power1")
		key(KEY_Q)
	key(KEY_Z)
	expect(g.camera_style==1 and g.layout=="","Z starts with short impulse")
	for i in [2,3,4,5,0,1]:
		key(KEY_Z)
		expect((g.camera_style if g.jolt else 0)==i and g.clock==initial,"cycle paused")
	key(KEY_0)
	expect(g.camera_offset()==Vector2.ZERO,"instant disable")
	key(KEY_0)
	expect(g.camera_offset()==Vector2(4,0),"instant enable")
	for t in range(1,13):
		key(KEY_N)
		expect(g.fighters[1].tick==maxi(0,t-5) and g.hits==1 and g.damage==16,"unchanged time and damage")
		if t>=4: expect(g.camera_offset()==Vector2.ZERO,"short shake done")
		if t==6: expect(g.camera_offset(4)==Vector2(4,-2),"echo at boss release")
	key(KEY_X)
	expect(g.camera_offset()==Vector2.ZERO,"reset")
	key(KEY_J)
	for t in 10: g.step()
	expect(g.camera_offset()==Vector2(-4,0),"opposite direction")
	key(KEY_Q)
	key(KEY_E)
	for v in g.views: expect(v.get_child(0).camera_override==-1,"no override leak")
	for action in ["ai1","distance2"]:
		g.activate("ai0")
		g.activate(action)
		key(KEY_J)
		for t in 13: g.step()
		expect(g.hits==0 and g.camera_offset()==Vector2.ZERO,"guard / miss")
	print("Camera: ",checks," checks, ",errors," failures")
	quit(int(errors>0))
