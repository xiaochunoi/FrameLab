extends SceneTree
# Run against an exported PCK with --main-pack; never shipped inside it.
var errors=0
var checks=0

func check(ok,tag):
	checks+=1
	if not ok:
		errors+=1
		printerr("FAIL ",tag)

func _initialize():
	call_deferred("run")

func run():
	var args=OS.get_cmdline_user_args()
	var files=FileAccess.get_file_as_string(args[0]).strip_edges().split("\n")
	for entry in files:
		var pair=entry.strip_edges().split("|")
		var path="res://"+pair[0]
		check(FileAccess.file_exists(path) and FileAccess.get_sha256(path)==pair[1],"missing or different "+path)
		if path.ends_with(".wav"):
			var clip=AudioStreamWAV.load_from_file(path)
			check(clip and clip.get_length()>0,"empty audio "+path)
		if path.ends_with(".png"):
			var image=Image.new()
			check(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK and not image.is_empty(),"empty image "+path)
	var cjk=FontFile.new()
	check(cjk.load_dynamic_font("res://fonts/NotoSansCJKsc-Regular.otf")==OK,"CJK font")
	for c in "潮汐对决玄角大肥鱼云海深渊觉醒∞←→↑↓":
		check(cjk.has_char(c.unicode_at(0)),"missing glyph "+c)
	var ui=load("res://main.tscn").instantiate()
	root.add_child(ui)
	ui.set_process(false)
	var b=ui.arcade
	b.home(ui)
	check(b.page=="home" and ui.studio.menu.ITEMS.size()==34,"lobby and 34 research entries")
	var book=ui.studio.book
	check(book.moves.size()==30,"move count")
	for move in book.moves:
		var texture=book.texture(move.id)
		check(texture and texture.get_size()==Vector2(2304,288),move.id)
	for i in 4:
		check(ui.sheets[i].size()==[4,6,8,12][i],"heavy strip "+str(i))
	b.choose(0)
	b.a.set_physics_process(false)
	check(b.practice and b.loadout.choices==[1,1,0,0,1,0],"training defaults")
	for state in ["idle","walk","jump","dash","guard","hurt","down","win"]:
		check(b.a.stage.sheets.has("hero/"+state),"hero "+state)
	for id in b.a.stage.motion.FILES+b.a.stage.RivalCue.FILES:
		check(b.a.stage.motion.count(id)>=2,"hero motion "+id)
	for id in b.a.stage.exchange.FILES:
		check(b.a.stage.exchange.count(id)>=4,"defence / throw "+id)
	for id in b.a.stage.xuan.files():
		check(b.a.stage.xuan.sheets.has(id),"Xuanjiao "+id)
	check(b.a.stage.tide.tiles.has_all(["harbor","foam","leviathan"]),"harbor and ocean FX")
	for i in 6: check(b.loadout.fx.cells[i].size()==12,"VFX pair "+str(i))
	check(b.a.sound.clips.deep_call.get_length()>3.0,"long whale")
	b.home(ui)
	b.choose(3)
	for i in 4:
		b.ocean.variant=i
		b.ocean.replay(b)
		for tick in 95: b.tick()
		check(b.a.hits==1 and b.ocean.sprites.size()==8,"super variant "+"ABCD"[i])
	b.home(ui)
	b.choose(1)
	b.rng.seed=31
	for tick in 6300:
		b.tick()
		if b.result!="": break
	check(b.result!="","match result")
	b.restart()
	check(b.result=="" and b.phase==1,"replay")
	b.home(ui)
	check(preload("res://battle/art_data.gd").missing.is_empty(),"all available")
	check(preload("res://battle/sound.gd").missing.is_empty(),"audio loaded")
	check(files.size()>=114,"full asset manifest")
	# The simulation can enqueue thousands of audio operations in one tick.
	# Drain the mixer after freeing the game, as the arcade tests do.
	ui.queue_free()
	await process_frame
	var until=Time.get_ticks_msec()+450
	while Time.get_ticks_msec()<until: await process_frame
	print("PACKAGE ",checks," checks, ",errors," failures")
	quit(int(errors>0))
