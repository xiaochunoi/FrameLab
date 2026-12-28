extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var trio="--trio" in OS.get_cmdline_user_args()
	var power="--force" in OS.get_cmdline_user_args()
	var stride="--stride" in OS.get_cmdline_user_args()
	var chase="--chase" in OS.get_cmdline_user_args()
	var stun="--stun" in OS.get_cmdline_user_args()
	var cancel="--cancel" in OS.get_cmdline_user_args()
	var windows="--buffer" in OS.get_cmdline_user_args()
	var links="--links" in OS.get_cmdline_user_args()
	var recovery="--recovery" in OS.get_cmdline_user_args()
	var recoil="--recoil" in OS.get_cmdline_user_args()
	var push="--push" in OS.get_cmdline_user_args()
	var fast="--speed" in OS.get_cmdline_user_args()
	var camera="--camera" in OS.get_cmdline_user_args()
	var effects="--effects" in OS.get_cmdline_user_args()
	var folder="res://.local/trio/" if trio else "res://.local/poses/"
	if power: folder="res://.local/force/"
	if stride: folder="res://.local/stride/"
	if chase: folder="res://.local/chase/"
	if stun: folder="res://.local/stun/"
	if cancel: folder="res://.local/cancel/"
	if windows: folder="res://.local/buffer/"
	if links: folder="res://.local/links/"
	if recovery: folder="res://.local/recovery/"
	if recoil: folder="res://.local/recoil/"
	if push: folder="res://.local/push-speed/" if fast else "res://.local/push/"
	if camera: folder="res://.local/camera/"
	if effects: folder="res://.local/effects/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var lab=preload("res://main.tscn").instantiate()
	root.add_child(lab)
	lab.seq=preload("res://sequence.gd").new()
	root.size=Vector2i(1600,960)
	lab.start_fight()
	var g=lab.arena
	g.set_physics_process(false)
	if power: g.activate("tab_force")
	elif stride: g.activate("tab_stride")
	elif chase: g.activate("tab_chase")
	elif stun: g.activate("stun_panel")
	elif cancel: g.activate("cancel_panel")
	elif windows:
		g.activate("input_panel")
		g.activate("early5")
	elif links: g.activate("links_panel")
	elif recovery:
		g.activate("row3")
		g.activate("recoil4")
		g.activate("recovery_grid")
	elif recoil: g.activate("recoil_grid")
	elif push: g.activate("push_speed" if fast else "push_distance")
	elif camera: g.activate("camera")
	else: g.activate("effects" if effects else ("trio" if trio else "compare"))
	g.activate("rate1")
	for t in (82 if stride or chase or links or windows or cancel or stun else 48):
		if t==4: g.activate("punch")
		g.step()
		g.refresh()
		await process_frame
		await RenderingServer.frame_post_draw
		var frame=root.get_texture().get_image()
		if power and t==14: frame.save_png("res://.local/force-ui.png")
		if stride and t==34: frame.save_png("res://.local/stride-ui.png")
		if chase and t==34: frame.save_png("res://.local/chase-ui.png")
		if stun and t==34: frame.save_png("res://.local/stun-ui.png")
		if cancel and t==31: frame.save_png("res://.local/cancel-ui.png")
		if windows and t==39: frame.save_png("res://.local/buffer-ui.png")
		if links and t==35: frame.save_png("res://.local/links-ui.png")
		if recovery and t==30: frame.save_png("res://.local/recovery-ui.png")
		if recoil and t==20: frame.save_png("res://.local/recoil-ui.png")
		if push and t==25: frame.save_png("res://.local/push-ui.png")
		if camera and t==13: frame.save_png("res://.local/camera-ui.png")
		if effects and t==15: frame.save_png("res://.local/effects-ui.png")
		var scale=minf(frame.get_width()/1600.0,frame.get_height()/960.0)
		var origin=(Vector2(frame.get_size())-Vector2(1600,960)*scale)*0.5
		var rect=Rect2i((origin+Vector2(28,92)*scale).round(),(Vector2(1200,598)*scale).round())
		var grid=frame.get_region(rect)
		if grid.get_size()!=Vector2i(1200,598): grid.resize(1200,598,Image.INTERPOLATE_LANCZOS)
		var result=grid.save_png(folder+"%03d.png"%t)
		if result!=OK:
			quit(1)
			return
	quit()
