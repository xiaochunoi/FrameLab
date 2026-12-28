extends SceneTree
# One frame per simulation tick. At 30 fps, the result shows half-speed motion.

func _initialize():
	call_deferred("run")

func run():
	var lab=load("res://main.tscn").instantiate()
	root.add_child(lab)
	lab.seq=preload("res://sequence.gd").new()
	root.size=Vector2i(1600,960)
	lab.start_fight()
	var arena=lab.arena
	arena.set_physics_process(false)
	arena.speed=2
	var folder="res://.local/fight/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	for t in 48:
		if t==7: arena.activate("punch")
		arena.step()
		arena.refresh()
		await process_frame
		await RenderingServer.frame_post_draw
		var im=root.get_texture().get_image()
		if im.save_png(folder+"%03d.png"%t)!=OK:
			quit(1)
			return
	quit()
