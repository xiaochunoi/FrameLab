extends "res://battle/training_coach.gd"
const Panels=preload("res://battle/player_panels.gd")
const Sound=preload("res://battle/sound.gd")
const NAV=["go1","go0","intro","difficulty","go2","go3","go4","settings","records","quit"]
const HOME_ROWS=[["go1"],["go0"],["intro","difficulty"],["go2","go3","go4"],["settings","records","quit"]]
const PAD_KEYS={JOY_BUTTON_A:KEY_K,JOY_BUTTON_B:KEY_I,JOY_BUTTON_X:KEY_J,JOY_BUTTON_Y:KEY_U,
	JOY_BUTTON_LEFT_SHOULDER:KEY_SPACE,JOY_BUTTON_RIGHT_SHOULDER:KEY_SHIFT,JOY_BUTTON_LEFT_STICK:KEY_H,
	JOY_BUTTON_RIGHT_STICK:KEY_E,JOY_BUTTON_DPAD_LEFT:KEY_A,JOY_BUTTON_DPAD_RIGHT:KEY_D,
	JOY_BUTTON_DPAD_UP:KEY_W,JOY_BUTTON_DPAD_DOWN:KEY_S,JOY_BUTTON_START:KEY_ESCAPE,JOY_BUTTON_BACK:KEY_TAB}
var menu=""
var selected=0
var focus_id="go1"
var home_column=0
var listening=-1
var info=""
var intro_pending=false
var should_resume=false
var interface_audio
var rival_portrait
var pad_device=-1
var pad_down={}
var axis_key={}
var game_path=false
var timeline_visible=false
var previous_page=""
var status=""
var status_until=0

func setup(host):
	u=host
	# SceneTree tests instantiate the root manually. They deliberately never
	# load a user's bindings or write their matches to the player's history.
	game_path=u.get_tree().current_scene==u and DisplayServer.get_name()!="headless"
	if game_path:
		profile.restore(profile.PATH)
		intro_pending=not profile.seen
	interface_audio=Sound.new()
	var face=Image.load_from_file("res://art/xuanjiao.png")
	if face and not face.is_empty():
		rival_portrait=ImageTexture.create_from_image(face.get_region(Rect2i(67,0,204,204)))
	u.add_child(interface_audio)
	Input.joy_connection_changed.connect(on_joy_changed)
	b.easy=profile.prefs.easy
	b.cursor=1
	timeline_visible=profile.prefs.timeline
	apply_settings(true)

func on_joy_changed(device,connected):
	if connected or device!=pad_device: return
	pad_down.clear()
	axis_key.clear()
	pad_device=-1
	profile.pad=false
	if b.playing() and not b.workshop and not b.ocean:
		b.focus_lost()
		status="手柄已断开 · 重连后按确认继续"
		status_until=Time.get_ticks_msec()+5000
	u.queue_redraw()

func apply_settings(display=false):
	var prefs=profile.prefs
	if game_path and display:
		u.get_window().mode=Window.MODE_FULLSCREEN if prefs.full else Window.MODE_WINDOWED
	if interface_audio.has_method("set_volume"):
		for id in profile.CHANNELS: interface_audio.set_volume(id,prefs[id]*0.01)
	if b.a:
		b.a.jolt=prefs.shake>0
		b.a.reduced=prefs.reduced
		if "shake_strength" in b.a.sound:
			b.a.sound.shake_strength=prefs.shake*0.01
			b.a.sound.flash_strength=prefs.flash*0.01
	b.easy=prefs.easy
	u.queue_redraw()

func cue(id):
	if b.a and b.a.muted: return
	if interface_audio and interface_audio.has_method("ui_cue"): interface_audio.ui_cue(id)

func round_start():
	super()
	apply_settings()
	selected=0
	menu=""
	listening=-1
	should_resume=false
	pad_down.clear()
	axis_key.clear()

func after_tick():
	super()
	if b.result!="" and b.a.fighters[0].hp>0 and b.a.fighters[1].hp>0:
		for f in b.a.fighters:
			if f.state=="down": f.change("idle")

func overlay(id):
	should_resume=b.playing() and not b.rest and b.result==""
	if should_resume: b.click("pause")
	menu=id
	selected=0
	listening=-1
	info=""
	b.clear_hover()

func close_overlay():
	if menu=="keys":
		menu="settings"
		selected=0
	else:
		menu=""
		if should_resume and b.rest: b.click("pause")
		should_resume=false
		selected=0
	listening=-1
	info=""
	b.clear_hover()

func route_home(id):
	focus_id=id
	if id.begins_with("go"):
		var i=int(id[-1])
		b.cursor=i
		previous_page=id
		stop_lesson()
		previous={}
		spot=0
		phase_start=1
		b.choose(i)
		if i==1 and intro_pending:
			intro_pending=false
			profile.seen=true
			profile.save()
			overlay("story")
	elif id=="intro":
		previous_page=id
		b.choose(0)
		begin_lesson(0)
	elif id=="difficulty":
		profile.prefs.easy=not profile.prefs.easy
		b.easy=profile.prefs.easy
		profile.save()
		u.queue_redraw()
	elif id in ["settings","records","quit"]: overlay(id)

func choose_drill(id):
	stop_lesson()
	b.drill=id
	b.partner(2 if id!="" else 0)

func step_setting(id,dir):
	if id=="keys":
		menu="keys"
		selected=0
		info=""
	elif id=="reset_keys":
		profile.mapping=profile.KEYS.duplicate()
		info="已恢复默认键位"
	elif id.begins_with("bind_"):
		listening=int(id.trim_prefix("bind_"))
		info=""
	elif id=="defaults":
		var easy=profile.prefs.easy
		profile.prefs=profile.DEFAULTS.duplicate()
		# Difficulty belongs to the current challenge, not the display settings.
		profile.prefs.easy=easy
		timeline_visible=false
		apply_settings(true)
	elif profile.prefs.has(id):
		if profile.prefs[id] is bool: profile.prefs[id]=not profile.prefs[id]
		else: profile.prefs[id]=clampi(profile.prefs[id]+dir*10,0,100)
		if id=="timeline": timeline_visible=profile.prefs.timeline
		apply_settings(id=="full")
	profile.save()
	u.queue_redraw()

func click(id,dir=1):
	if id=="" or listening>=0: return
	if b.workshop or b.ocean:
		b.click(id)
		return
	cue("back" if id in ["close","home"] else "confirm")
	if menu!="":
		if id=="close":
			close_overlay()
			return
		match menu:
			"settings","keys":
				if id.begins_with("less_"): step_setting(id.trim_prefix("less_"),-1)
				else: step_setting(id,dir)
			"quit":
				if id=="confirm": u.get_tree().quit()
			"restart":
				if id=="confirm": b.restart()
			"story":
				if id=="tutorial":
					close_overlay()
					b.enter(true)
					begin_lesson(0)
			"train":
				if id in ["spot","phase","energy","random","opponent","drill"]:
					remember_round()
					stop_lesson()
					match id:
						"spot": spot=posmod(spot+dir,4)
						"energy": b.infinite_meter=not b.infinite_meter
						"phase": phase_start=3-phase_start
						"random": b.drill_random=not b.drill_random
						"opponent":
							b.drill=""
							b.a.behavior=posmod(b.a.behavior+dir,4)
						"drill":
							b.drill=DRILLS[posmod(DRILLS.find(b.drill)+dir,DRILLS.size())]
							b.a.behavior=2 if b.drill!="" else 0
					var focus=selected
					var resume=should_resume
					b.restart(false)
					overlay("train")
					should_resume=resume
					selected=focus
				elif id=="free":
					stop_lesson()
					b.partner(0)
				elif id=="tutorial": begin_lesson(0)
				elif id=="parry": begin_lesson(3)
				elif id=="break": begin_lesson(4)
				elif id=="timeline": step_setting("timeline",1)
				elif id.begins_with("combo"):
					var parts=id.split("_")
					begin_combo(int(parts[1]),int(parts[2]))
		u.queue_redraw()
		return
	if b.page=="home":
		route_home(id)
		return
	selected=0
	match id:
		"partner","feedback":
			remember_round()
			if id=="partner":
				stop_lesson()
				b.drill=""
				b.partner((b.a.behavior+1)%4)
			else: b.click(id)
			b.tell("上轮 · %s   %d 命中   %d 伤害   最长 %d 连"%[previous.feel,previous.hits,previous.damage,previous.combo])
		"train","settings": overlay(id)
		"tip":
			var drill=tip_drill
			b.enter(true)
			phase_start=2 if drill=="cross" else 1
			spot=0
			choose_drill(drill)
		"retry":
			if route>=0: begin_combo(route,1 if failed_step>0 else 0,failed_step)
		"switch","home":
			stop_lesson()
			previous={}
			phase_start=1
			spot=0
			b.click(id)
			if id=="home" and previous_page!="": focus_id=previous_page
		"restart":
			if not b.practice and b.result=="": overlay("restart")
			else:
				if b.practice: remember_round()
				retry_from=-1
				demo=0
				b.click(id)
		"pause":
			cue("resume" if b.rest else "pause")
			b.click(id)
		_: b.click(id)

func focus_list():
	if b.page=="home" and menu=="": return NAV
	var ids=[]
	for pair in u.buttons:
		if not pair[0].begins_with("less_"): ids.append(pair[0])
	return ids

func focused():
	var ids=focus_list()
	if ids.is_empty(): return ""
	return ids[posmod(selected,ids.size())]

func move_home(k,dir):
	var row=0
	for i in HOME_ROWS.size():
		if focus_id in HOME_ROWS[i]:
			row=i
			break
	var current_row=HOME_ROWS[row]
	if k in [KEY_LEFT,KEY_RIGHT]:
		if current_row.size()==1:
			row=posmod(row+dir,HOME_ROWS.size())
		else:
			home_column=posmod(current_row.find(focus_id)+dir,current_row.size())
	else:
		if current_row.size()>1: home_column=current_row.find(focus_id)
		row=posmod(row+dir,HOME_ROWS.size())
	focus_id=HOME_ROWS[row][mini(home_column,HOME_ROWS[row].size()-1)]
	if focus_id.begins_with("go"): b.cursor=int(focus_id[-1])

func navigate(k):
	var home=b.page=="home" and menu==""
	var ids=focus_list()
	if ids.is_empty(): return
	if k in [KEY_DOWN,KEY_S,KEY_UP,KEY_W,KEY_LEFT,KEY_RIGHT]:
		var dir=-1 if k in [KEY_UP,KEY_W,KEY_LEFT] else 1
		if k in [KEY_LEFT,KEY_RIGHT] and menu in ["train","settings"] and focused() in profile.prefs.keys()+["spot","phase","drill","random","energy","opponent"]:
			click(focused(),dir)
			return
		if home: move_home(k,dir)
		else: selected=posmod(selected+dir,ids.size())
		u.hovered=""
		cue("select")
		u.queue_redraw()
	elif k in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:
		click(focus_id if home else focused())

func keyboard(k,down,pad=false):
	if b.workshop or b.ocean:
		if pad and down and k in [KEY_ESCAPE,KEY_I]:
			b.home(u)
		else: send_key(k,down)
		return
	profile.pad=pad
	if listening>=0:
		if not down: return
		if pad or k==KEY_ESCAPE:
			listening=-1
			info="已取消"
		else:
			info=profile.assign(listening,k)
			if info=="":
				info="已保存 · 输入与教学同步更新"
				listening=-1
		u.queue_redraw()
		return
	if menu!="":
		if not down: return
		var toggle=(menu=="train" and k==KEY_F4) or (menu=="settings" and k==KEY_F10)
		if toggle or k in [KEY_ESCAPE,KEY_BACKSPACE] or menu=="story" and k not in [KEY_DOWN,KEY_UP,KEY_ENTER,KEY_LEFT,KEY_RIGHT]:
			close_overlay()
		else: navigate(k)
		return
	if b.page=="home":
		if not down: return
		if k>=KEY_1 and k<=KEY_5: click("go"+str(k-KEY_1))
		elif k==KEY_ESCAPE: click("quit")
		elif k==KEY_F10: click("settings")
		else: navigate(k)
		return
	if b.guide:
		if down and k in [KEY_TAB,KEY_ESCAPE,KEY_F1,KEY_ENTER]: click("guide")
		return
	if b.rest or b.result!="":
		if not down: return
		if b.result!="" and b.outro<36 and k in [KEY_SPACE,KEY_ENTER]:
			b.outro=40
			u.queue_redraw()
			return
		if k in [KEY_DOWN,KEY_UP,KEY_LEFT,KEY_RIGHT]: navigate(k)
		elif k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
			click(focused() if selected!=0 else "pause" if b.rest else "restart")
		elif k==KEY_BACKSPACE or (b.result!="" and k==KEY_ESCAPE): click("home")
		elif k in [KEY_ESCAPE,KEY_P] and b.rest: click("pause")
		elif k==KEY_R: click("restart")
		elif k==KEY_TAB: click("guide")
		return
	if b.practice and down and pad and k==KEY_TAB and (demo or lesson>=0):
		click("train")
		return
	if down:
		if k==KEY_BACKSPACE: click("home"); return
		if k in [KEY_ESCAPE,KEY_P]: click("pause"); return
		if k in [KEY_TAB,KEY_F1]: click("guide"); return
		if k==KEY_F10: click("settings"); return
		if k==KEY_M: click("mute"); return
		if k==KEY_R: click("restart"); return
		if b.practice:
			if k==KEY_F2: click("partner"); return
			if k==KEY_F3: click("feedback"); return
			if k==KEY_F4: click("train"); return
			if k==KEY_F5: step_setting("timeline",1); return
			if k==KEY_F7:
				var motion=b.a.stage.motion
				motion.enabled=not motion.enabled
				b.tell("新版美术   ·   F7 对比原版" if motion.enabled else "原版美术   ·   F7 切回新版")
				b.a.refresh()
				return
			if k==KEY_F6 and route>=0 and failure!="" and lesson<0: click("retry"); return
	if demo and not passed and failure=="": return
	if lesson in [3,4] and passed:
		if pad and down and k==KEY_K: click("restart")
		return
	var code=k if pad else profile.translate(k)
	code={KEY_LEFT:KEY_A,KEY_RIGHT:KEY_D,KEY_UP:KEY_W,KEY_DOWN:KEY_S}.get(code,code)
	if code in profile.KEYS: input_command(code,down)

func pad_event(event):
	pad_device=event.device
	var menu_mode=b.page=="home" or menu!="" or b.rest or b.guide or b.result!=""
	var k=0
	var pressed=false
	if event is InputEventJoypadMotion:
		var axis=event.axis
		var next=0
		if absf(event.axis_value)>0.55:
			match axis:
				JOY_AXIS_LEFT_X: next=KEY_A if event.axis_value<0 else KEY_D
				JOY_AXIS_LEFT_Y: next=KEY_W if event.axis_value<0 else KEY_S
				JOY_AXIS_TRIGGER_LEFT: next=KEY_L
				JOY_AXIS_TRIGGER_RIGHT: next=KEY_O
		elif absf(event.axis_value)>0.32: return
		var prev=axis_key.get(axis,0)
		if prev==next: return
		if prev: keyboard(prev,false,true)
		axis_key[axis]=next
		k=next
		pressed=true
	elif event is InputEventJoypadButton:
		k=PAD_KEYS.get(event.button_index,0)
		pressed=event.pressed
	if not k: return
	if menu_mode:
		k={KEY_A:KEY_LEFT,KEY_D:KEY_RIGHT,KEY_W:KEY_UP,KEY_S:KEY_DOWN,KEY_K:KEY_ENTER,KEY_I:KEY_ESCAPE}.get(k,k)
		if k in [KEY_SPACE,KEY_SHIFT]: pad_down.erase(k)
	elif k in [KEY_SPACE,KEY_SHIFT]:
		pad_down[k]=pressed
		if pressed and pad_down.get(KEY_SPACE,false) and pad_down.get(KEY_SHIFT,false):
			keyboard(KEY_SPACE,false,true)
			k=KEY_Y
	keyboard(k,pressed,true)

func event(e):
	if e is InputEventKey and not e.echo:
		keyboard(e.keycode if e.keycode else e.physical_keycode,e.pressed)
	elif e is InputEventJoypadButton or e is InputEventJoypadMotion:
		pad_event(e)
	else: return false
	return true

func paint():
	if b.workshop or b.ocean: return
	if menu!="": Panels.draw(u,self)
	elif (b.rest or b.result!="") and not b.guide:
		Panels.focus(u,self)
	if profile.save_error:
		var warning="其他窗口已保存，请重开后再改" if profile.get("conflict") else "保存失败，请检查存档目录"
		u.panel(u.size.x/2-201,8,402,44,Color("261525f5"),u.GOLD,8)
		u.mid(warning,0,30,u.size.x,19,u.GOLD,u.bold)
	elif profile.recovered and b.page=="home":
		u.mid("已从备份恢复设置和战绩",0,28,u.size.x,18,u.GOLD,u.bold)
