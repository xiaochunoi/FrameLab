extends "res://tests/hitstop.gd"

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
	var m=g.push
	key(KEY_F7)
	expect(g.panel=="push" and not m.enabled and g.pinned,"opening controls alone leaves physics intact")
	for reverse in [false,true]:
		g.mirrored=reverse
		var sign_x=-1 if reverse else 1
		for group in 2:
			key(KEY_6 if group else KEY_5)
			expect(g.layout=="push" and m.group==group and not g.pinned,"comparison")
			for i in 4:
				g.activate("push"+str(i))
				g.reset()
				var c=g.fighters[1]
				var x=c.x
				var target=m.GROUPS[group][i][0]
				var time=m.GROUPS[group][i][1]
				key(KEY_J)
				for t in 15:
					g.step()
					expect(c.x==x,"no movement through startup and freeze")
				expect(g.hits==1 and g.damage==16 and m.tick==0,"one hit")
				for t in range(1,23):
					var before=c.x
					g.step()
					var delta=(c.x-before)*sign_x
					expect(delta>=0 and is_equal_approx(delta,m.speed(i)),"monotonic speed")
					if t<time and target: expect((c.x-x)*sign_x<target,"not early")
					if t>=time: expect(is_equal_approx(c.x,x+target*sign_x) and c.vx==0,"exact endpoint")
					if group==1 and i==3 and t<=time: expect(is_equal_approx(delta,3.5),"constant")
				expect(g.hits==1 and c.state=="idle","recovery")
				key(KEY_J)
				for t in 10: g.step()
				expect(g.hits==2 and c.x==x,"next punch restored range")
		g.activate("push_distance")
		g.activate("push3")
		g.reset()
		g.fighters[1].x=48 if reverse else 432
		g.fighters[0].x=g.fighters[1].x-73*sign_x
		key(KEY_J)
		for t in 42: g.step()
		expect(m.travel(3,20)==10 and g.fighters[1].x==(38 if reverse else 442),"wall truncates measured distance")
	g.mirrored=false
	g.reset()
	key(KEY_5)
	g.choose_stops(Vector2i(3,8))
	key(KEY_H)
	key(KEY_J)
	for t in 10: g._physics_process(1.0/60)
	expect(g.paused and m.tick==0,"auto pause")
	for t in 8: key(KEY_N)
	expect(m.tick==0 and g.fighters[1].x==m.origin,"boss clock gates the motion")
	for t in 6: key(KEY_N)
	var x0=m.origin
	var clock=g.clock
	expect(g.fighters[1].x==x0+31.5,"halfway in time, 75% travel")
	var graphics=DisplayServer.get_name()!="headless"
	if graphics:
		await snap("pushmid")
		var poses={}
		for i in 4:
			var v=g.views[i]
			var replica=v.get_child(0)
			expect(replica.world_pos(g.fighters[1]).x==round(m.position(i)),"correct grid projection")
			var image=v.get_texture().get_image().get_region(Rect2i(245,110,335,130))
			poses[hash(image.get_data())]=true
		expect(poses.size()==4,"visually distinct boss locations")
		await press("push3")
	else: g.activate("push3")
	expect(g.layout=="" and g.fighters[1].x==x0+58.5 and g.clock==clock and g.hits==1,"paused selection changes real body")
	key(KEY_7)
	expect(m.lane==0 and g.fighters[1].x==x0,"cycle")
	key(KEY_6)
	expect(g.clock==clock and m.group==1 and m.tick==6,"switch groups same frame")
	for i in 4:
		expect(is_equal_approx(m.travel(i,6),[42.0,31.5,21.42,21.0][i]),"speed sample")
	key(KEY_Y)
	key(KEY_H)
	g.reset()
	g.repeat=true
	for t in 360: g.step()
	expect(g.hits==6 and g.swings==6,"repeat from same range")
	g.repeat=false
	g.activate("home")
	g.reset()
	key(KEY_J)
	for t in 45: g.step()
	key(KEY_J)
	for t in 15: g.step()
	expect(g.hits==1 and g.last=="挥空","real separation without return")
	g.activate("ai1")
	key(KEY_J)
	for t in 20: g.step()
	expect(g.blocks==1 and m.tick<0,"guard no displacement")
	g.activate("ai0")
	g.activate("pinned")
	expect(not m.enabled and g.pinned,"restore immunity")
	print("Knockback: ",checks," checks, ",errors," failures")
	quit(int(errors>0))
