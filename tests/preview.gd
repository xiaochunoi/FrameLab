extends SceneTree
var lab
func _initialize():
	call_deferred("run")

func shot(name):
	await process_frame
	await RenderingServer.frame_post_draw
	var im=root.get_texture().get_image()
	im.save_png("res://.local/"+name+".png")

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.local"))
	lab=load("res://main.tscn").instantiate()
	root.add_child(lab)
	root.size=Vector2i(1600,960)
	lab.invoke("impact")
	await shot("impact")
	lab.invoke("boxes")
	lab.invoke("trace")
	await shot("boxes")
	lab.invoke("mode1")
	lab.invoke("cell1_1")
	lab.invoke("onion")
	lab.invoke("zoom")
	await shot("solo")
	quit()
