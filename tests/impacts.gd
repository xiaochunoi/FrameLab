extends "res://tests/reactions.gd"
const Impact=preload("res://battle/impact_frames.gd")

func distinct_views():
	var seen={}
	for v in g.views:
		var frame=v.get_texture().get_image()
		seen[hash(frame.get_data())]=true
	return seen.size()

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
	expect(g.reaction==5,"default combination")
	for style in range(1,Impact.NAMES.size()):
		expect(g.sparks.frames[style].size()==Impact.LENGTH[style],"frame count")
		if graphics:
			for sprite in g.sparks.frames[style]:
				var box=sprite.get_image().get_used_rect()
				expect(box.has_area() and box.position.x>0 and box.position.y>0 and box.end.x<120 and box.end.y<120,"uncropped frame")
	key(KEY_H)
	key(KEY_E)
	expect(g.layout=="effects","effects grid")
	for i in 4:
		var replica=g.views[i].get_child(0)
		expect(replica.reaction_override==5 and replica.spark_override==i+1,"only effect varies")
	for direction in [false,true]:
		g.mirrored=direction
		for row in 4:
			g.reset()
			g.activate("row"+str(row))
			key(KEY_J)
			for t in 24: g._physics_process(1.0/60)
			expect(g.paused and g.stop==5 and g.hits==1 and g.damage==16,"one hit, one freeze")
			var hits=g.fx.filter(func(a): return a.player_hit)
			expect(hits.size()==1 and hits[0].age==0 and hits[0].face==g.fighters[0].face,"oriented hit")
			if not direction: await snap("fist"+str(row))
	g.mirrored=false
	g.reset()
	g.activate("row2")
	key(KEY_J)
	for t in 10: g._physics_process(1.0/60)
	var start=g.clock
	if graphics:
		await settle()
		expect(distinct_views()==4,"four different impact images")
		key(KEY_F2)
		await settle()
		expect(distinct_views()==1,"same body, hidden effects")
		key(KEY_F2)
		await settle()
		expect(distinct_views()==4,"unhide on paused frame")
		var click=InputEventMouseButton.new()
		click.position=Vector2(940,547)
		click.pressed=true
		click.button_index=MOUSE_BUTTON_LEFT
		ui._gui_input(click)
		expect(not g.compare and g.spark_style==4,"select quadrant D")
		await snap("solo-fx")
	else: g.activate("fx4")
	for i in 5:
		key(KEY_F)
		expect(g.spark_style==i and g.clock==start and g.damage==16,"cycle on frozen hit")
	key(KEY_E)
	for i in range(1,13):
		key(KEY_N)
		expect(g.fx[-1].age==i and g.fighters[1].tick==maxi(0,i-5),"effect clock advances through stop")
	if graphics:
		await settle()
		expect(distinct_views()==1,"all effects gone")
	key(KEY_G)
	for v in g.views: expect(v.get_child(0).spark_override==-1,"no persistent overrides")
	key(KEY_E)
	for action in ["ai1","distance2"]:
		g.activate("ai0")
		g.activate(action)
		key(KEY_J)
		for i in 15: g.step()
		expect(g.hits==0 and not g.paused,"no hit on whiff or guard")
		for a in g.fx: expect(not a.player_hit,"no heavy on guard")
	g.reset()
	var cpu=g.fighters[1]
	cpu.attack("jab")
	g.impact(cpu,g.fighters[0],cpu.move,g.fighters[0].pos())
	expect(not g.fx[-1].player_hit,"opponent retains old spark")
	print("Heavy impact: ",checks," checks, ",errors," failures")
	quit(int(errors>0))
