extends Node
const Fighter=preload("res://battle/fighter.gd")
const Stage=preload("res://battle/stage.gd")
const Sound=preload("res://battle/sound.gd")
const Sequence=preload("res://sequence.gd")
const HUD=preload("res://battle/overlay.gd")
const RATES=[0.1,0.25,0.5,1.0]
const DISTANCES=[60,73,110]
var ui
var seq
var ring
var stage
var sound
var links=preload("res://battle/punch_links.gd").new()
var active=false
var fighters=[]
var fx=[]
var held={}
const Play=preload("res://battle/move_play.gd")
var kit=Play.new()
var training=false
var matchplay
var stance=preload("res://battle/stance.gd").new()
const Sprint=preload("res://battle/sprint.gd")
var sprint=Sprint.new()
const Flight=preload("res://battle/flight.gd")
var flight=Flight.new()
var clock=0
const Kick=preload("res://battle/camera_kick.gd")
const Push=preload("res://battle/knockback.gd")
var push=Push.new()
var recoil=preload("res://battle/recoil.gd").new()
var recovery=preload("res://battle/recovery.gd").new()
var panel="settings"
var camera_panel:bool:
	get: return panel=="camera"
var camera_style=Kick.ORIGINAL
var camera_strength=1
var punch_dir=1
const PRESETS=[Vector2i(0,0),Vector2i(3,3),Vector2i(5,5),Vector2i(8,8),Vector2i(12,12),Vector2i(5,8),Vector2i(8,5)]
var timing_panel:bool:
	get: return panel=="timing"
var freeze_left=Vector2i.ZERO
var stop:int:
	get: return maxi(freeze_left.x,freeze_left.y)
var hit_at=-1
var hit_pair=Vector2i.ZERO
var touring=false
var tour_index=-1
var tour_next=0
var paused=false
var ended=false
var speed=3
var acc=0.0
var behavior=0
var pinned=true
var immortal=[true,true]
var armor=false
var diagnostic=false
var jolt=false
var reduced=false
var muted=false
var repeat=false
var mirrored=false
var spacing=1
var force_id=-1
var force_data
var hits=0
var blocks=0
var swings=0
var damage=0
var last="准备"
var cooldown=0

const Reaction=preload("res://battle/reactions.gd")
const Impact=preload("res://battle/impact_frames.gd")
var sparks
var spark_style=1
var reaction=Reaction.COMBINED
var freeze_hit=false
var layout=""
var compare:bool:
	get: return layout!=""
var views=[]

# Each panel projects a variation of the same combat event.
func update_views():
	if not fighters.is_empty() and recoil.age(fighters[0])>=0:
		recovery.sync(fighters[0],layout=="recovery")
		recoil.apply(fighters[0])
	if active and compare and views.is_empty():
		for i in 4:
			var v=SubViewport.new()
			v.size=Vector2i(596,296)
			v.canvas_item_default_texture_filter=Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
			add_child(v)
			var replica=Stage.new()
			replica.reaction_override=i+1
			replica.game=self
			v.add_child(replica)
			views.append(v)
	stage.game=links.lanes[links.focus] if links.active else self
	ring.render_target_update_mode=SubViewport.UPDATE_ALWAYS if active and not compare else SubViewport.UPDATE_DISABLED
	for i in views.size():
		var v=views[i]
		var large=layout=="trio" and i==2
		var replica=v.get_child(0)
		replica.game=links.lanes[i] if links.active else self
		replica.reaction_override=Reaction.COMBINED if large or layout=="effects" else i+1
		if layout in ["camera","push","recoil","recovery"]: replica.reaction_override=reaction
		if links.active: replica.reaction_override=Reaction.COMBINED
		replica.recovery_override=i+1 if layout=="recovery" else -1
		replica.recoil_override=i+1 if layout=="recoil" else -1
		replica.push_override=i if layout=="push" else -1
		replica.spark_override=i+1 if layout=="effects" else -1
		replica.camera_override=i+1 if layout=="camera" else -1
		v.size=Vector2i(596,444 if large else 296)
		var visible=active and compare and (layout!="trio" or i<3)
		v.render_target_update_mode=SubViewport.UPDATE_ALWAYS if visible else SubViewport.UPDATE_DISABLED

func frame_views():
	var pair=links.lanes[0].fighters if links.active else fighters
	var p=pair[0]
	var c=pair[1]
	var height=maxf(148,139-minf(p.y,c.y))
	var root_x=p.move.recoil_x if recoil.age(p)>=0 else p.x
	var left=minf(root_x,c.x)
	var right=maxf(root_x,c.x)
	var span=maxf(148,right-left+152)
	if layout=="push":
		# Frame the entire sweep before contact, with the same fixed scale for every lane.
		var start=push.origin if push.tick>=0 else c.x
		var facing=push.face if push.tick>=0 else p.face
		var target=clampf(start+78*facing,38.0,442.0)
		left=minf(left,minf(start,target))
		right=maxf(right,maxf(start,target))
		span=right-left+145
	for v in views:
		if v.render_target_update_mode==SubViewport.UPDATE_DISABLED: continue
		var zoom=clampf(minf(596.0/span,v.size.y/height),1.26,2.7 if v.size.y>296 else 2.0)
		var half=298/zoom
		var cx=clampf((left+right)/2,half,480-half)
		var tx=roundf(298-cx*zoom)
		var ty=roundf(minf(0,v.size.y-235*zoom))
		var replica=v.get_child(0)
		replica.scale=Vector2.ONE*zoom
		replica.position=Vector2(tx,ty)
		replica.queue_redraw()

func setup(host):
	for study in host.studio.poses.values(): study.load_art()
	ring=SubViewport.new()
	stage=Stage.new()
	sound=Sound.new()
	sparks=Impact.new()
	ui=host
	seq=host.seq
	recoil.build(host.sheets)
	ring.size=Vector2i(960,540)
	stage.scale=Vector2(2,2)
	ring.canvas_item_default_texture_filter=Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	ring.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(ring)
	stage.game=self
	ring.add_child(stage)
	add_child(sound)

func open():
	active=true
	ui.dragging=false
	ui.detail=""
	ui.hovered=""
	ui.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	update_views()
	reset()

func close():
	touring=false
	sound.silence()
	active=false
	held.clear()
	update_views()
	ui.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	ui.detail=""
	ui.hovered=""
	ui.queue_redraw()

func reset():
	sound.silence()
	kit=Play.new()
	sprint=Sprint.new()
	flight=Flight.new()
	fighters=[Fighter.new(false),Fighter.new(true)]
	var dir=-1 if mirrored else 1
	stance.reset(dir)
	for i in 2:
		var f= fighters[i]
		f.seq=seq
		f.face=dir if not i else -dir
		f.x=240.0-f.face*DISTANCES[spacing]*0.5
		f.immortal=immortal[i]
	fighters[1].fixed_guard=behavior==1
	fighters[1].no_push=pinned
	fighters[1].armor=armor
	if behavior in [1,3]: fighters[1].change("guard")
	cooldown=28
	last="准备"
	clock=0
	freeze_left=Vector2i.ZERO
	push.reset()
	hit_at=-1
	tour_index=-1
	tour_next=0
	punch_dir=fighters[0].face
	paused=false
	ended=false
	acc=0.0
	swings=0
	hits=0
	blocks=0
	damage=0
	fx.clear()
	held.clear()
	refresh()

func refresh():
	if not active: return
	if compare: frame_views()
	else: stage.queue_redraw()
	ui.queue_redraw()

func lost_focus():
	held.clear()
	sprint.clear_input()
	kit.queued=false
	if links.active and links.playing:
		links.lanes[0].sprint.clear_input()
		links.lanes[0].kit.queued=false
	if not fighters.is_empty() and not links.active: fighters[0].buffered=""
	if links.active:
		if links.playing or links.running or links.looping: paused=true
	elif not ended: paused=true
	refresh()

func _physics_process(_delta):
	if active and matchplay:
		matchplay.tick()
		return
	if not active or paused or (ended and not links.active): return
	acc+=RATES[speed]
	if acc<0.99999: return
	acc=maxf(0,acc-1.0)
	step()
	refresh()

func keyboard(e):
	if not e is InputEventKey or e.echo: return
	var k=e.keycode if e.keycode else e.physical_keycode
	if e.pressed and not held.get(k,false) and k in [KEY_A,KEY_D,KEY_LEFT,KEY_RIGHT]:
		var direction=1 if k in [KEY_D,KEY_RIGHT] else -1
		if not links.active: sprint.press(direction,clock)
		elif links.playing and k in [KEY_A,KEY_D]:
			var lane=links.lanes[0]
			lane.sprint.press(direction,lane.clock)
	held[k]=e.pressed
	if not e.pressed: return
	if (not links.active or links.playing) and k in [KEY_K,KEY_MINUS,KEY_EQUAL]:
		var actor=links.lanes[0] if links.active else self
		if k==KEY_K:
			if not actor.ended and (not links.active or not links.live.busy):
				actor.kit.queued=true
				if paused: step()
		else:
			var book=ui.studio.book
			book.equip(book.selected+(1 if k==KEY_EQUAL else -1))
		refresh()
		return
	if links.active:
		var extra={KEY_O:"toggle_cancel",KEY_U:"toggle_window",KEY_LEFT:"page_prev",KEY_RIGHT:"page_next",KEY_UP:"choice_prev",KEY_DOWN:"choice_next",KEY_BRACKETLEFT:"lead_more",KEY_BRACKETRIGHT:"lead_less",KEY_ENTER:"edit_choice",KEY_W:"jump",KEY_SHIFT:"dash",KEY_I:"manual",KEY_L:"links_grid",KEY_K:"links_cycle",KEY_SPACE:"replay"}
		if extra.has(k):
			activate(extra[k])
			return
	var actions={KEY_HOME:"tab_force",KEY_F5:"stun_panel",KEY_F12:"cancel_panel",KEY_F11:"input_panel",KEY_F10:"links_panel",KEY_COMMA:"recovery_grid",KEY_PERIOD:"recovery_cycle",KEY_F9:"recovery_panel",KEY_8:"recoil_grid",KEY_9:"recoil_cycle",KEY_F8:"recoil_panel",KEY_F7:"push_panel",KEY_Y:"push_grid",KEY_5:"push_distance",KEY_6:"push_speed",KEY_7:"push_cycle",KEY_Q:"camera",KEY_Z:"cycle_camera",KEY_0:"jolt",KEY_F6:"camera_panel",KEY_F4:"timing",KEY_O:"tour",KEY_BRACKETLEFT:"prev_stop",KEY_BRACKETRIGHT:"next_stop",KEY_C:"cycle_pose",KEY_G:"compare",KEY_E:"effects",KEY_F:"cycle_fx",KEY_T:"trio",KEY_H:"freeze_hit",KEY_V:"cycle_audio",KEY_B:"preview_audio",KEY_J:"punch",KEY_R:"reset",KEY_X:"swap",KEY_P:"pause",KEY_ESCAPE:"pause",KEY_N:"step",KEY_F3:"diagnostic",KEY_F2:"reduced",KEY_M:"muted",KEY_1:"row0",KEY_2:"row1",KEY_3:"row2",KEY_4:"row3",KEY_TAB:"back",KEY_F1:"back"}
	if actions.has(k):
		activate(actions[k])
	elif not ended and not links.active:
		if k==KEY_SPACE: fighters[0].store("dash")
		if k in [KEY_UP,KEY_W]: fighters[0].store("jump")

func selected_stops()->Vector2i:
	if touring: return PRESETS[maxi(0,tour_index)]
	return seq.hit_stops()

func choose_stops(pair:Vector2i):
	touring=false
	seq.set_hit_stops(pair)

func camera_offset(style:int=-1)->Vector2:
	if not jolt or hit_at<0 or (ended and not (matchplay and matchplay.finish_delay>0)): return Vector2.ZERO
	if matchplay and matchplay.feedback and reduced: return Vector2.ZERO
	return Kick.sample(camera_style if style<0 else style,clock-hit_at,punch_dir,hit_pair.y,camera_strength,hit_at)

func select_push(id):
	panel="push"
	touring=false
	var grid=id in ["push_distance","push_speed"] or (id=="push_grid" and layout!="push")
	var reset_setup=grid and (behavior!=0 or spacing!=1 or armor)
	if reset_setup:
		behavior=0
		spacing=1
		armor=false
	if id in ["push_distance","push_speed"]:
		push.group=1 if id=="push_speed" else 0
		push.lane=1 if push.group else 2
	elif id=="push_cycle": push.lane=(push.lane+1)%4
	elif id!="push_grid": push.lane=int(id[-1])
	layout="push" if grid else ""
	pinned=false
	fighters[1].no_push=false
	push.enabled=true
	if reset_setup:
		reset()
	elif push.tick>=0 and behavior==0:
		# Select a projection on the paused frame without replaying the hit.
		fighters[1].x=push.position(push.lane)
	update_views()

func activate(id):
	if links.active:
		links.command(self,id)
		return
	if id in links.Tabs.IDS:
		links.enter(self,links.Tabs.IDS.find(id))
		refresh()
		return
	match id:
		"stun_panel": links.enter(self,3)
		"cancel_panel": links.enter(self,2)
		"input_panel": links.enter(self,1)
		"links_panel": links.enter(self)
		"recovery_panel": panel="settings" if panel=="recovery" else "recovery"
		"recovery_grid","recovery_cycle","recovery0","recovery1","recovery2","recovery3","recovery4":
			panel="recovery"
			touring=false
			if id=="recovery_grid":
				layout="" if layout=="recovery" else "recovery"
			else:
				recovery.style=(recovery.style+1)%recovery.NAMES.size() if id=="recovery_cycle" else int(id[-1])
				layout=""
			update_views()
		"guide": recoil.guide=not recoil.guide
		"recoil_panel": panel="settings" if panel=="recoil" else "recoil"
		"recoil_grid","recoil_cycle","recoil0","recoil1","recoil2","recoil3","recoil4":
			panel="recoil"
			touring=false
			if id=="recoil_grid":
				layout="" if layout=="recoil" else "recoil"
			else:
				recoil.style=(recoil.style+1)%recoil.NAMES.size() if id=="recoil_cycle" else int(id[-1])
				layout=""
				recoil.apply(fighters[0])
			update_views()
		"push_panel": panel="settings" if panel=="push" else "push"
		"push_grid","push_distance","push_speed","push_cycle","push0","push1","push2","push3":
			select_push(id)
		"home": push.auto_home=not push.auto_home
		"ruler": push.ruler=not push.ruler
		"camera_panel": panel="settings" if camera_panel else "camera"
		"timing": panel="settings" if timing_panel else "timing"
		"settings": panel="settings"
		"camera":
			panel="camera"
			if layout=="camera":
				layout=""
			else:
				layout="camera"
				if not jolt: camera_style=1
				jolt=true
				touring=false
			update_views()
		"cycle_camera","cam0","cam1","cam2","cam3","cam4","cam5":
			var current=camera_style if jolt and layout!="camera" else 0
			var pick=(current+1)%Kick.NAMES.size() if id=="cycle_camera" else int(id[-1])
			panel="camera"
			touring=false
			jolt=pick!=0
			if jolt: camera_style=pick
			if layout=="camera": layout=""
			update_views()
		"power0","power1","power2":
			camera_strength=int(id[-1])
			jolt=true
		"tour":
			if ended: return
			panel="timing"
			touring=not touring
			if touring:
				repeat=false
				tour_index=-1
				tour_next=clock
		"prev_stop","next_stop":
			panel="timing"
			var idx=PRESETS.find(selected_stops())
			if idx<0: idx=-1 if id=="next_stop" else 0
			choose_stops(PRESETS[posmod(idx+(1 if id=="next_stop" else -1),PRESETS.size())])
		"sync0","sync1","sync2","sync3","sync4","sync5","sync6":
			choose_stops(PRESETS[int(id[-1])])
		"hero-","hero+","boss-","boss+":
			var pair=selected_stops()
			pair[0 if id.begins_with("hero") else 1]+=1 if id.ends_with("+") else -1
			choose_stops(pair)
		"swap_stop":
			var pair=selected_stops()
			choose_stops(Vector2i(pair.y,pair.x))
		"cycle_pose":
			reaction=(reaction+1)%Reaction.NAMES.size()
			layout=""
			update_views()
		"pose0","pose1","pose2","pose3","pose4","pose5":
			reaction=int(id[-1])
			layout=""
			update_views()
		"cycle_fx","fx0","fx1","fx2","fx3","fx4":
			spark_style=(spark_style+1)%Impact.NAMES.size() if id=="cycle_fx" else int(id[-1])
			if layout=="effects": layout=""
			update_views()
		"compare","trio","effects":
			layout="" if layout==id else id
			if layout in ["trio","effects"]: reaction=Reaction.COMBINED
			update_views()
		"freeze_hit": freeze_hit=not freeze_hit
		"back":
			close()
			return
		"reset": reset()
		"swap":
			mirrored=not mirrored
			reset()
			stance.turn(ui.studio,fighters[0].face)
		"pause":
			if not ended: paused=not paused
		"step":
			paused=true
			step()
		"punch":
			touring=false
			if not ended and fighters[0].y==0:
				fighters[0].store("heavy")
				if paused: step()
		"pinned":
			pinned=not pinned
			fighters[1].no_push=pinned
			if pinned:
				fighters[1].vx=0
				push.reset()
				push.enabled=false
				if layout=="push":
					layout=""
					update_views()
		"armor":
			armor=not armor
			fighters[1].armor=armor
		"muted":
			muted=not muted
			if muted: sound.silence()
		"cycle_audio":
			sound.style=(sound.style+1)%sound.STYLES.size()
		"audio0","audio1","audio2":
			sound.style=int(id[-1])
		"preview_audio":
			if not muted:
				sound.silence()
				play("heavy")
		"diagnostic","reduced","jolt","repeat":
			if id=="repeat": touring=false
			set(id,not get(id))
		"hp0","hp1":
			var i=int(id[-1])
			immortal[i]=not immortal[i]
			fighters[i].immortal=immortal[i]
			if immortal[i] and not ended:
				fighters[i].hp=fighters[i].max_hp
				fighters[i].trail=float(fighters[i].max_hp)
		"stop-","stop+":
			var value=selected_stops().x+(1 if id=="stop+" else -1)
			choose_stops(Vector2i(value,value))
		_:
			if id.begins_with("row"):
				seq.row=int(id[-1])
			elif id.begins_with("mode"):
				seq.mode=int(id[-1])
				seq.dirty=true
			elif id.begins_with("rate"): speed=int(id[-1])
			elif id.begins_with("ai"):
				behavior=int(id[-1])
				if behavior!=0 and layout=="push":
					layout=""
					update_views()
				reset()
			elif id.begins_with("distance"):
				spacing=int(id[-1])
				reset()
	refresh()

func think(c,p):
	if matchplay and behavior==2:
		matchplay.rival(c,p)
		return
	if behavior!=2:
		c.step(p,0,behavior in [1,3])
		c.step_clock=0
		if behavior in [1,3]: c.perfect=0
		return
	cooldown-=1
	var gap=absf(c.x-p.x)
	var dir=0
	if c.free_to_act() and c.y==0:
		if gap>77:
			dir=signi(roundi(p.x-c.x))
		elif cooldown<=0:
			c.store("kick" if gap>70 or clock%3==0 else "jab")
			cooldown=55
	c.step(p,dir,false)

func play(id):
	if not muted: sound.cue(id)

func effect(kind,point,face,power,player_hit=false,feedback={}):
	if reduced and not player_hit: return
	fx.append({"player_hit":player_hit,"kind":kind,"face":face,"size":power,"seed":clock%97,"age":0,"p":point,"feedback":feedback})

func impact(src,dst,data,point):
	src.connected=true
	if matchplay and dst.move.has("charge_voice"): matchplay.stop_charging(dst.move)
	var result=dst.receive(src,data)
	if matchplay and not src.cpu and result=="block" and data.get("id","")=="tide":
		src.duration+=6
	kit.impact(self,src,dst,result,data)
	var feel=matchplay.impact(src,dst,result,data,point) if matchplay else {}
	if matchplay and dst.hp>0 and result in ["hit","break"] and (src.juggle_hits>=3 or src.combo>=8):
		# Finish a long juggle even at a wall. The landing and first actionable
		# ticks are protected, with no extra damage or change to either sample combo.
		dst.vy=maxf(0.0,dst.vy)
		dst.duration=28
		dst.invul=38
		dst.swept=true
	var hold=feel.get("stop",data.stop)
	if src.cpu:
		if result=="block": hold=3
		if result=="parry": hold=10
	freeze_left=Vector2i(hold,hold)
	if not feel.is_empty(): freeze_left[0 if src.cpu else 1]+=feel.lag
	if not src.cpu:
		if result=="hit" or result=="break":
			if feel.is_empty(): freeze_left.y=data.get("boss_stop",hold)
			hit_at=clock
			punch_dir=src.face
			hit_pair=freeze_left
			if src.state=="heavy":
				recoil.start(src)
				recovery.sync(src,layout=="recovery")
			if push.enabled and not pinned and dst.hp>0 and not dst.armor:
				push.start(src,dst)
			hits+=1
			damage+=dst.last_damage
			last="命中  +%d"%dst.last_damage
			if freeze_hit and dst.state=="hurt" and not dst.armor: paused=true
		else:
			blocks+=1
			last="被挡"
	effect(result,point,src.face,1.0 if result=="hit" else 0.56,not src.cpu and result=="hit",feel)
	if result=="hit" and not feel.is_empty():
		if not muted: sound.impact(feel.sound)
		if feel.kind=="sweep": effect("dust",dst.pos(),src.face,1.0)
	else:
		if result=="break" and not feel.is_empty() and not muted:
			sound.impact(feel.sound)
		play(("hit" if src.cpu else "heavy") if result=="hit" else result)

func step():
	if links.active:
		links.step(self)
		return
	if ended: return
	clock+=1
	for f in fighters:
		f.trail=maxf(f.hp,f.trail-0.55)
		f.combo_clock=maxi(0,f.combo_clock-1)
		f.tag_time=maxi(0,f.tag_time-1)
	for a in fx: a.age+=1
	while not fx.is_empty() and fx[0].age>=24: fx.pop_front()
	var hold_p=freeze_left.x>0
	var hold_c=freeze_left.y>0
	if hold_p: freeze_left.x-=1
	if hold_c: freeze_left.y-=1
	if hold_p and hold_c: return
	var p=fighters[0]
	var c=fighters[1]
	var before_walk=p.x
	var walk_input=0
	# A lethal throw owns the stage until its one landing. Do not advance input,
	# AI, other strikes or the round timer during this short finishing animation.
	if matchplay and c.hp==0 and kit.grabbed>0:
		if not hold_p: p.tick=mini(p.tick+1,p.duration-1)
		if not hold_c:
			c.tick+=1
			kit.toss(c)
			if kit.grabbed==0:
				matchplay.slam(c)
				ended=true
		return
	if not hold_p:
		var reposition=push.auto_home and push.tick>=0 and behavior==0
		if p.free_to_act() and p.y==0 and p.buffered=="":
			if touring and clock>=tour_next:
				tour_index=(tour_index+1)%PRESETS.size()
				tour_next=clock+60
				p.store("heavy")
			elif repeat and (not reposition or clock-hit_at>=51): p.store("heavy")
		var next_trial=reposition and p.free_to_act() and p.buffered=="heavy" and p.y==0
		var wait_home=next_trial and (hold_c or c.state=="hurt")
		if wait_home:
			# Keep the queued punch until the previous reaction finishes.
			p.buffered=""
		elif next_trial:
			p.x=push.fighter_x
			c.x=push.origin
			c.vx=0
			push.reset()
		var dir=int(held.get(KEY_D,false) or held.get(KEY_RIGHT,false))-int(held.get(KEY_A,false) or held.get(KEY_LEFT,false))
		walk_input=dir
		kit.before(self,p,c)
		if matchplay:
			matchplay.execute(p,c)
			if held.get(KEY_CTRL,false) and not flight.airborne: dir=0
		kit.hold_charge(p,held.get(KEY_U if matchplay else KEY_K,false))
		var guard_key=held.get(KEY_S,false) or held.get(KEY_DOWN,false)
		p.step(c,dir,kit.guard_input(self,p,guard_key),self)
		recoil.apply(p)
		if wait_home: p.store("heavy")
		if p.state=="heavy" and p.tick==0:
			if touring:
				p.move.stop=selected_stops().x
				p.move.boss_stop=selected_stops().y
			swings+=1
			last="出拳"
	if not hold_c:
		think(c,p)
		var landing=kit.grabbed==1 and c.state=="hurt"
		kit.toss(c)
		if landing and matchplay: matchplay.slam(c)
		push.advance(c)
	var roll_through=matchplay and p.move.get("id","")=="roll" and p.invul>0
	if matchplay:
		# Combo HUD and cancels end as soon as a defender can act again.
		for i in 2:
			if fighters[1-i].state!="hurt":
				fighters[i].combo_clock=0
				fighters[i].combo=0
		if not hold_p and p.move.get("id","") in ["tail","geyser"] and not p.connected and p.tick==p.move.start+p.move.active:
			p.duration+=5 if p.move.id=="tail" else 8
	if not roll_through and kit.grabbed==0 and absf(p.x-c.x)<55 and absf(p.y-c.y)<63:
		# Never let a walking player push a stationary target.
		var d=signf(c.x-p.x)
		if d==0: d=p.face
		if hold_p:
			var side=-d if p.x+55*d<38 or p.x+55*d>442 else d
			c.x=p.x+55*side
		elif behavior!=2 or hold_c:
			if c.x-55*d<38 or c.x-55*d>442: d=-d
			p.x=c.x-55*d
		else:
			var center=clampf((c.x+p.x)/2,65.5,414.5)
			p.x=center-27.5*d
			c.x=center+27.5*d
	if not hold_p: p.track_walk(before_walk,walk_input)
	if matchplay and matchplay.feedback and not matchplay.ocean:
		if not hold_p: matchplay.swing_audio(p)
		if not hold_c: matchplay.swing_audio(c)
	for f in fighters:
		for ev in f.events:
			if ev in ["swing","power"] and matchplay and matchplay.feedback: continue
			if ev in ["dash","dust"]:
				if matchplay and not f.cpu:
					# A skid sheds dust behind the supporting shoe, a jump
					# pushes outwards at takeoff and on the first grounded tick.
					var travel=f.dash_sign if f.state=="dash" else 0
					if f.y==0: effect("dust",f.pos(),f.face,1.0,false,{"skid":travel*f.face})
				else:
					effect("dust",f.pos(),f.face,1.0)
			play(ev)
		f.events.clear()
	# Resolve the player's strike first. An interrupted boss cannot hit after losing its pose.
	for i in 2:
		if (i==0 and hold_p) or (i==1 and hold_c): continue
		var src=fighters[i]
		var dst=fighters[1-i]
		var overlap=src.contact(dst)
		if overlap.has_area():
			var point=overlap.get_center()
			if matchplay and not src.cpu and stage.motion.enabled:
				point=stage.motion.contact_point(src,overlap)
			impact(src,dst,src.move,point)
	if p.state=="heavy" and not p.connected and p.tick>=p.move.start+p.move.active-1:
		last="挥空"
	if not hold_p:
		sprint.finish(p,before_walk)
		flight.finish(p,sprint,held.get(KEY_CTRL,false))
		if flight.action!="": stance.reset(p.face)
		elif sprint.action!="": stance.reset(sprint.side if sprint.action=="brake" else p.face)
		elif matchplay and p.state=="tech" and p.move.id in ["low_punch","low_kick"]:
			# Preserve the loaded knees through recovery. Releasing down can
			# start a rise directly, without a standing frame in between.
			stance.facing=p.face
			stance.action="crouch"
			stance.tick=stance.LAST
		else: stance.advance(ui.studio,p,held.get(KEY_CTRL,false),matchplay!=null)
	if p.hp==0 or (c.hp==0 and kit.grabbed==0):
		ended=true
		held.clear()
		if not matchplay: freeze_left=Vector2i.ZERO
		repeat=false
		touring=false
