extends "res://tests/reactions.gd"

func run():
	var path="res://.local/idle_demo/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	ui=preload("res://main.tscn").instantiate()
	root.add_child(ui)
	ui.set_process(false)
	root.size=Vector2i(1600,960)
	var s=ui.studio
	s.open(ui,"idle")
	var idle=s.idle
	for j in 6:
		idle.seek(idle.START[j])
		ui.queue_redraw()
		await settle()
		var frame=root.get_texture().get_image()
		var scale=minf(frame.get_width()/1600.0,frame.get_height()/960.0)
		var origin=(Vector2(frame.get_size())-Vector2(1600,960)*scale)*0.5
		var rect=Rect2i((origin+Vector2(28,92)*scale).round(),(Vector2(1200,598)*scale).round())
		var grid=frame.get_region(rect)
		for t in range(idle.START[j],idle.START[j+1]):
			if grid.save_png(path+"%03d.png"%t)!=OK:
				quit(1)
				return
	quit()
