extends SceneTree
# Render each preset through the same arena, including contact, stun and recovery.
func _initialize():
	call_deferred("run")

func run():
	var folder="res://.local/stop-demo/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var lab=preload("res://main.tscn").instantiate()
	root.add_child(lab)
	lab.seq=preload("res://sequence.gd").new()
	lab.start_fight()
	var g=lab.arena
	g.set_physics_process(false)
	g.muted=true
	var trials=g.PRESETS+[Vector2i(0,12)]
	var tiles=[]
	for t in 48:
		var img=Image.create(1936,588,false,Image.FORMAT_RGBA8)
		img.fill(Color("111626"))
		tiles.append(img)
	var captions=Control.new()
	g.ring.add_child(captions)
	captions.draw.connect(func():
		var pair=g.selected_stops()
		var age=g.clock-g.hit_at if g.hit_at>=0 else -1
		captions.draw_rect(Rect2(240,164,480,41),Color("171f30"))
		for i in 2:
			var x=257+240*i
			var col=Color("6af5d5") if i==0 else Color("ffbd63")
			var title=("主角  " if i==0 else "Boss  ")+"%d F"%pair[i]
			captions.draw_string(lab.bold,Vector2(x,191),title,HORIZONTAL_ALIGNMENT_LEFT,-1,19,col)
			for j in 12:
				var shade=Color("303e53") if j>=pair[i] else col if age>=0 and age<pair[i] and j>=age else Color(col,0.32)
				captions.draw_rect(Rect2(x+108+j*9,179,7,12),shade)
	)
	for i in trials.size():
		g.reset()
		g.choose_stops(trials[i])
		var pos=Vector2i(i%4*484,i/4*294)
		for t in tiles.size():
			if t==3: g.activate("punch")
			g.step()
			g.refresh()
			captions.queue_redraw()
			await process_frame
			await RenderingServer.frame_post_draw
			tiles[t].blit_rect(g.ring.get_texture().get_image(),Rect2i(240,164,480,290),pos)
	for t in tiles.size():
		if tiles[t].save_png(folder+"%03d.png"%t)!=OK:
			quit(1)
			return
	quit()
