extends SceneTree
# Each rendered frame corresponds to one 60 Hz tick. Encode at 30 fps for half speed.
func _initialize():
	call_deferred("run")

func run():
	var ui=load("res://main.tscn").instantiate()
	root.add_child(ui)
	ui.set_process(false)
	root.size=Vector2i(1600,960)
	for mode in 2:
		var s=preload("res://sequence.gd").new()
		ui.seq=s
		s.mode=mode
		var folder="res://.local/take%d/"%mode
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
		for t in range(s.total()+s.current().rest):
			s.tick=t
			ui.queue_redraw()
			await process_frame
			await RenderingServer.frame_post_draw
			var image=root.get_texture().get_image()
			if image.save_png(folder+"%03d.png"%t)!=OK:
				quit(1)
				return
	quit()
