extends RefCounted
const Arena=preload("res://battle/arena.gd")
const Screen=preload("res://battle/arcade_screen.gd")
const Feel=preload("res://battle/impact_profiles.gd")
const Ocean=preload("res://battle/ocean_study.gd")
const Workshop=preload("res://battle/vfx_study.gd")
const Brain=preload("res://battle/boss_brain.gd")
var brain=Brain.new()
var loadout=preload("res://battle/vfx_loadout.gd").new()
var workshop
var ocean
var sea
var feedback=true
var last_strike={}
var focus=Vector2.ZERO
var last_player_hit={}
var finish_delay=0
const COST={"finisher":50,"super_wave":150}
const MODES=["自由训练场","正式对战","动作研究室"]
const AI_NAMES=["木桩","无限防御","主动对战","真实防御"]
var phase=1
var phase_flash=0
var easy=false
var drill=""
var drill_random=false
var infinite_meter=true
var events=[]
var front
var milestones={}

func partner(mode):
	if not practice: return
	a.behavior=clampi(mode,0,3)
	if mode!=2: drill=""
	restart()

func record_event(actor,id,outcome):
	if events.size()>=256: events.pop_front()
	events.append({"actor":actor,"id":id,"outcome":outcome,"tick":a.clock})

func expire(q,reason=""):
	if not front or not front.has_method("expired"): return
	if reason=="": front.expired(q)
	else: front.expired(q,reason)
const PARTNER={KEY_J:KEY_K,KEY_K:KEY_J,KEY_L:KEY_O,KEY_O:KEY_L}
const RANK={"jab":1,"light_kick":1,"low_punch":1,"low_kick":1,"straight":2,"hook":2,"knee":2,
	"heavy":3,"upper":3,"swing":3,"side_kick":3,"sweep":3,"heavy_kick":3,"spin":4,
	"tail":5,"tide":6,"geyser":6,"finisher":7,"super_wave":8}
var u
var a
var page=""
var cursor=0
var time=0.0
var practice=false
var guide=false
var rest=false
var result=""
var result_reason=""
var outro=0
var countdown=0
var remaining=0
var meter=0
var queue=[]
var keys={}
var banner=""
var notice=0
var history=[]
var last_combo=0
var rng=RandomNumberGenerator.new()
var heavy_hold=false

func abyss_enabled():
	return feedback and (not ocean or ocean.variant==3)

func ocean_layer():
	if ocean: return ocean
	return sea if sea and sea.live and not a.reduced else null

func skill_layer():
	if workshop: return workshop
	if ocean or not feedback or not loadout.loaded or a.reduced: return null
	return loadout

func advance_live_fx():
	sea.advance_live(self)
	if skill_layer(): loadout.fx.update(self,loadout.IDS)

func cue(id):
	if not a.muted and a.sound.has_method("ui_cue"): a.sound.ui_cue(id)

func swing_audio(f):
	if not feedback or a.muted: return
	if f.cpu and a.sound.has_method("boss_cue"):
		a.sound.boss_cue(f)
		return
	if f.move.is_empty(): return
	var id=f.state if f.cpu else f.move.get("id",f.state)
	if f.cpu: id=Feel.CPU_SWINGS.get(id,"")
	if not Feel.SWINGS.has(id): return
	var cue=Feel.SWINGS[id]
	var t=f.tick
	if id=="charge" and t==7:
		f.move.charge_voice=a.sound.impact([["strike_focus",0.90,-9.0]])
	if f.cpu and f.state=="burst" and t==0:
		f.move.charge_voice=a.sound.impact([["strike_focus",1.90,-10.0]])
	var start=maxi(0,f.move.start-cue[3])
	if id=="heavy":
		# The same button can still turn into a charged punch.
		if heavy_hold and keys.get(KEY_U,false): return
		if t<start or t>=f.move.start or f.move.has("aired"): return
		f.move.aired=true
	elif t!=start: return
	if f.move.has("charge_voice"): stop_charging(f.move)
	a.sound.impact([["strike_"+cue[0],cue[1]*(0.90 if f.cpu else 1.0),cue[2]]])

func stop_charging(move):
	var voice=move.get("charge_voice")
	if voice and voice.stream==a.sound.clips.strike_focus: voice.stop()
	move.erase("charge_voice")

func playing(): return page=="game"
func paint():
	if workshop: workshop.paint(u,self)
	else: Screen.paint(u,self)
func update(dt):
	if page=="home":
		time+=dt
		u.queue_redraw()

func home(host):
	u=host
	u.get_window().content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	if workshop:
		workshop.close(self)
		workshop=null
	if sea: sea.clear()
	ocean=null
	if playing(): a.close()
	u.studio.page=""
	u.studio.prepare(u)
	u.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	page="home"
	u.get_window().title="潮汐对决  ·  "+ProjectSettings.get_setting("application/config/version","1.0.0")
	clear_hover()

func clear_hover():
	u.buttons.clear()
	u.hovered=""
	u.detail=""
	u.mouse_default_cursor_shape=Control.CURSOR_ARROW
	u.queue_redraw()

func choose(i):
	if i==4:
		open_vfx()
		return
	if i==3:
		open_ocean()
		return
	cursor=i
	if i==2:
		page=""
		u.studio.open(u,"menu")
	else: enter(i==0)

func open_vfx():
	enter(true,true)
	workshop=Workshop.new()
	workshop.open(self)
	u.get_window().title="潮汐对决  ·  技能特效研究室"

func open_ocean():
	enter(true,true)
	ocean=sea
	ocean.variant=3
	ocean.slow=false
	ocean.auto_play=true
	ocean.replay(self)
	u.get_window().title="潮汐对决  ·  超必杀特效对比"

func enter(free,study=false):
	u.get_window().content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP if study else Window.CONTENT_SCALE_ASPECT_EXPAND
	if not playing():
		var s=u.studio
		s.walk.load_art()
		for m in s.book.moves: s.book.texture(m.id)
		if not a:
			a=Arena.new()
			u.add_child(a)
			a.setup(u)
			a.matchplay=self
			a.stage.motion.load_art()
			a.stage.exchange.load_art()
			a.stage.xuan.load_art()
			a.stage.tide.load_art()
			sea=Ocean.new()
			sea.attach(self)
		a.open()
	# Show scenery beyond the movement boundaries on wide displays.
	var margin=0 if study else 240
	a.ring.size=Vector2i(960+margin*2,540)
	a.stage.position.x=margin
	sea.veil.position.x=-2-margin*0.5
	sea.veil.size.x=484+margin
	practice=free
	a.stage.motion.enabled=true
	drill=""
	drill_random=false
	infinite_meter=true
	feedback=true
	cursor=0 if free else 1
	page="game"
	u.get_window().title="潮汐对决  ·  "+MODES[cursor]
	a.behavior=0 if free else 2
	restart(not study)

func restart(reload_skills=true):
	# A separate study window may have committed a new loadout since round start.
	# Do not change graphics mid-strike or read disk during a preview loop.
	if reload_skills and not workshop and not ocean and loadout.load_choices():
		loadout.fx.load_sheets(loadout.IDS)
	loadout.fx.reset()
	sea.clear()
	front=u.get("front")
	phase=1
	phase_flash=0
	events.clear()
	milestones.clear()
	last_strike={}
	last_player_hit={}
	finish_delay=0
	a.reaction=Arena.Reaction.COMBINED
	a.camera_strength=1
	a.recoil.style=0
	a.immortal=[practice,practice]
	a.pinned=false
	a.jolt=true
	a.camera_style=1
	a.reset()
	var gap=(73 if practice else 186)*a.fighters[0].face
	a.fighters[0].x=240-gap*0.5
	a.fighters[1].x=240+gap*0.5
	countdown=0 if practice else 90
	remaining=99*60
	meter=150 if practice and infinite_meter else 0
	result=""
	result_reason=""
	if not practice: cue("round")
	outro=0
	guide=false
	rest=false
	notice=0
	history.clear()
	last_combo=0
	brain=Brain.new()
	clear_input()
	if front and front.has_method("round_start"): front.round_start()
	clear_hover()

func clear_input():
	keys.clear()
	queue.clear()
	heavy_hold=false
	a.held.clear()
	a.sprint.clear_input()
	a.fighters[0].buffered=""
	a.fighters[0].dash_intent=0

func focus_lost():
	if not playing() or result!="": return
	if ocean:
		ocean.pause(self,true)
		return
	clear_input()
	if not guide: rest=true
	sea.freeze(true)
	a.sound.silence()
	u.queue_redraw()

func click(id):
	if workshop:
		workshop.click(self,id)
		return
	if ocean:
		ocean.click(self,id)
		return
	if page=="home":
		if id.begins_with("go"): choose(int(id[-1]))
		return
	match id:
		"home": home(u)
		"switch": enter(not practice)
		"restart": restart()
		"pause":
			rest=not rest
			sea.freeze(rest)
			a.sound.pause_abyss(rest)
			clear_input()
		"guide":
			guide=not guide
			sea.freeze(guide or rest)
			a.sound.pause_abyss(guide or rest)
			clear_input()
		"partner":
			if practice: partner((a.behavior+1)%3)
		"feedback":
			if practice:
				feedback=not feedback
				restart()
				tell("分招反馈" if feedback else "原版反馈")
		"mute":
			a.muted=not a.muted
			a.sound.silence()
	clear_hover()

func keyboard(e):
	if e.echo: return
	var k=e.keycode if e.keycode else e.physical_keycode
	if workshop and workshop.handle(self,k,e.pressed): return
	if ocean:
		if e.pressed: ocean.key(self,k)
		return
	if page=="home":
		if not e.pressed: return
		if k in [KEY_UP,KEY_W,KEY_DOWN,KEY_S]:
			cursor=posmod(cursor+(1 if k in [KEY_DOWN,KEY_S] else -1),5)
		elif k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]: choose(cursor)
		elif k in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5]: choose(k-KEY_1)
		u.queue_redraw()
		return
	if e.pressed:
		if k==KEY_BACKSPACE: click("home"); return
		if result!="":
			if k in [KEY_ENTER,KEY_KP_ENTER,KEY_R]: restart()
			elif k==KEY_ESCAPE: home(u)
			return
		if k in [KEY_TAB,KEY_F1] or (guide and k==KEY_ESCAPE): click("guide"); return
		if guide: return
		if k in [KEY_ESCAPE,KEY_P] or (rest and k==KEY_ENTER): click("pause"); return
		if k==KEY_R:
			if practice: restart()
			elif front and front.has_method("click"): front.click("restart")
			else: click("pause")
			return
		if k==KEY_M: click("mute"); return
		if k==KEY_F2 and practice: click("partner"); return
		if k==KEY_F3 and practice: click("feedback"); return
	if rest or guide or finish_delay>0 or a.ended or a.fighters[1].hp<=0: return
	# Keep the lab's bindings local to the lab. Translate only movement/guard.
	k={KEY_LEFT:KEY_A,KEY_RIGHT:KEY_D,KEY_UP:KEY_W,KEY_DOWN:KEY_S}.get(k,k)
	if countdown>0 and k not in [KEY_A,KEY_D,KEY_SPACE,KEY_S]: return
	keys[k]=e.pressed
	if k in [KEY_A,KEY_D,KEY_SPACE,KEY_S,KEY_U]:
		a.held[{KEY_S:KEY_CTRL,KEY_SPACE:KEY_S}.get(k,k)]=e.pressed
	if countdown>0: return
	if not e.pressed:
		if k==KEY_U:
			heavy_hold=false
			for q in queue:
				if q.id=="heavy": q.hold=false
		return
	if k in [KEY_A,KEY_D]:
		a.sprint.press(1 if k==KEY_D else -1,a.clock)
		return
	var p=a.fighters[0]
	var c=a.fighters[1]
	var dir=int(keys.get(KEY_D,false))-int(keys.get(KEY_A,false))
	var side=dir*(1 if c.x>p.x else -1)
	var low=keys.get(KEY_S,false)
	var air=a.flight.airborne or p.y<0 or p.move.get("id","")=="air_punch"
	if not queue.is_empty() and queue.back().id=="jump": air=true
	var gap=absf(p.x-c.x)
	var id=""
	if PARTNER.has(k) and not queue.is_empty():
		var prev=queue.back()
		if prev.key==PARTNER[k] and a.clock-prev.at<=3 and not air and (k in [KEY_L,KEY_O] or gap<=80):
			queue.pop_back()
			id="throw" if k in [KEY_J,KEY_K] else "super_wave"
	if id=="":
		match k:
			KEY_W: id="jump"
			KEY_E: id="dash"
			KEY_H:
				if gap>80:
					tell("投技需要贴近对手")
					return
				id="throw"
			KEY_Y: id="super_wave"
			KEY_SHIFT: id="roll" if low else "dodge_out" if side<0 else "dodge_in"
			KEY_J: id="air_punch" if air else "low_punch" if low else "straight" if side>0 else "swing" if side<0 else "jab"
			KEY_K: id="fly" if air else "low_kick" if low else "side_kick" if side>0 else "light_kick"
			KEY_U: id="upper" if side>0 else "hook" if side<0 else "heavy"
			KEY_I: id="sweep" if low else "spin" if side<0 else "knee" if side>0 and gap<=82 else "heavy_kick"
			KEY_L: id="geyser" if low else "tide" if side>0 else "tail"
			KEY_O: id="finisher"
			_: return
	var chord=PARTNER.has(k) and id not in ["throw","super_wave"] and not air
	queue.append({"id":id,"key":k,"at":a.clock,"delay":4 if chord else 0,"hold":id=="heavy",
		"direction":dir if dir else (1 if c.x>p.x else -1)})
	if queue.size()>3: expire(queue.pop_front())

func tell(text):
	banner=text
	notice=52

func can_chain(p,id):
	if not p.connected or p.combo<=0 or p.juggle_hits>=3 or p.combo>=8 or a.fighters[1].state!="hurt": return false
	var prev=p.move.get("id","heavy")
	if prev=="upper": return id=="jump"
	if prev=="air_punch": return id=="fly"
	if not RANK.has(prev) or not RANK.has(id): return false
	return RANK[id]>RANK[prev] and RANK[prev]<7

func execute(p,c):
	if p.state=="heavy" and heavy_hold and keys.get(KEY_U,false) and p.tick+1>=mini(8,p.move.start) and not p.connected:
		p.change("idle")
		a.kit.start(a,p,c,u.studio.book.by_id.charge)
		p.tick=6
		heavy_hold=false
		record_event(0,"charge","start")
		if history.size(): history[-1]="蓄力重击"
	while not queue.is_empty() and a.clock-queue.front().at>18: expire(queue.pop_front())
	# Do not let a grounded command at the head of the buffer stall an air attack.
	# A late ground input can remain for landing until superseded by an air input.
	if p.state=="jump" or p.y<0 or a.flight.airborne:
		for i in queue.size():
			if queue[i].id not in ["air_punch","fly"]: continue
			for j in i: expire(queue.pop_front(),"空中不可用")
			break
	elif p.free_to_act():
		while not queue.is_empty() and queue.front().id in ["air_punch","fly"]:
			expire(queue.pop_front(),"已落地")
	if queue.is_empty(): return
	var q=queue.front()
	if a.clock-q.at<q.delay: return
	var id=q.id
	var cancel=can_chain(p,id)
	if not p.free_to_act() and not cancel: return
	if id in ["air_punch","fly"]:
		if p.state!="jump" and not cancel: return
	elif p.y<0 or a.flight.airborne: return
	queue.pop_front()
	var cost=COST.get(id,0)
	if meter<cost:
		tell("能量不足   ·   需要 %d 格"%(cost/50))
		expire(q,"能量不足")
		return
	if id in ["dash","dodge_in","dodge_out","roll"] and p.dash_cool>0:
		tell("闪避恢复中")
		expire(q,"闪避冷却")
		return
	if front and front.has_method("executed"): front.executed(q)
	record_event(0,id,"start")
	if cancel: p.change("jump" if p.y<0 else "idle")
	p.face=1 if c.x>p.x else -1
	if id in ["jump","dash"]:
		if id=="dash": p.dash_intent=q.get("direction",p.face)
		p.store(id)
		return
	if not practice or not infinite_meter: meter-=cost
	notice=0
	heavy_hold=q.hold
	if id=="heavy":
		p.attack("heavy")
		p.tick=-1
		if cancel: p.move.advance=2.8
	else:
		a.kit.start(a,p,c,u.studio.book.by_id[id])
		if cancel and id not in ["fly","super_wave"]: p.move.travel+=minf(26,maxf(0,absf(p.x-c.x)-54))
	var name="重拳" if id=="heavy" else u.studio.book.by_id[id].title
	if id=="super_wave" and abyss_enabled(): name="深渊觉醒"
	if history.size()==5: history.pop_front()
	history.append(name)

func impact(src,dst,outcome,m,point):
	if not src.cpu and outcome=="block" and a.behavior==2: brain.blocked()
	record_event(int(src.cpu),m.get("id",src.state if src.cpu else "heavy"),outcome)
	if front and front.has_method("contact"): front.contact(src,dst,outcome,m)
	if not practice or not infinite_meter:
		var gain=0
		if src.cpu: gain={"parry":30,"hit":13,"break":13,"block":6}.get(outcome,0)
		elif not COST.has(m.get("id","")): gain=16 if outcome in ["hit","break"] else 5
		if meter<150 and meter+gain>=150: cue("full")
		meter=mini(150,meter+gain)
		for amount in [50,150]:
			if meter>=amount and not milestones.has(amount): milestones[amount]=a.clock
	if outcome=="parry": tell("完美格挡  ·  反击！" if src.cpu else "对手格挡")
	if outcome=="break":
		cue("guard_break")
		tell("防御崩溃")
	if outcome not in ["hit","break"]: return {}
	if not src.cpu: last_combo=src.combo_dmg
	if feedback:
		var id=src.state if src.cpu else m.get("id","heavy")
		var f=Feel.resolve(id,src.cpu,a.kit.charge_ticks)
		if not f.is_empty():
			if id=="super_wave" and ocean and ocean.variant!=3:
				f.sound=ocean.contact_sound()
			Feel.response(f,src,dst,outcome)
			if not src.cpu:
				a.reaction=f.reaction
				last_player_hit=f
				a.recoil.style=2 if id=="heavy" else 0
			m.contact_at=a.clock
			m.feedback=f
			set_focus(f,point,src.face)
			return f
	if src.cpu or not dst.hp: return {}
	# Original training reference, including its original combo routes.
	match m.get("id",""):
		"upper":
			dst.vy=-5.8
			dst.vx=1.3*src.face
			dst.duration=36
		"air_punch":
			if dst.y<0:
				dst.vy=-1.4
				dst.vx=src.face*1.8
		"tail","tide","straight","jab":
			dst.vx=src.face*minf(2.6,m.push)
		"finisher","super_wave": pass
		_:
			if src.state=="heavy": dst.duration=maxi(25,dst.duration)
	return {}

func set_focus(f,point,face):
	last_strike=f
	focus=point
	a.camera_style=f.camera
	a.camera_strength=f.strength
	a.hit_at=a.clock
	a.punch_dir=face
	a.hit_pair=Vector2i(f.stop,f.stop+f.lag)

func slam(c):
	record_event(0,"throw","slam")
	if not feedback: return
	var f=Feel.resolve("heavy")
	f.sound=[["strike_slam",0.92,-3.5]]
	f.camera=2
	f.stop=5
	f.lag=0
	f.scale=Vector2(1.35,0.48)
	var point=c.pos()-Vector2(0,6)
	set_focus(f,point,a.kit.grab_side)
	a.freeze_left=a.hit_pair
	a.effect("hit",point,a.kit.grab_side,1.0,true,f)
	if not a.muted: a.sound.impact(f.sound)

func zoom_region():
	if sea and sea.live and not a.reduced: return sea.region()
	# Only the super gets a brief camera push. Keep the HUD at native scale.
	var area=Rect2(0,0,960,540)
	if last_strike.get("kind","")!="final" or a.reduced or result!="": return area
	var age=a.clock-a.hit_at
	if age<0 or age>=24: return area
	var push=0.085*a.sound.shake_strength*smoothstep(0.0,3.0,float(age))*(1.0-smoothstep(10.0,24.0,float(age)))
	var trim=(area.size*push).round()
	return Rect2((trim*(focus/Vector2(480,270))).round().clamp(Vector2.ZERO,trim),area.size-trim)

func rival(c,p):
	brain.step(self,c,p)

func tick():
	if workshop:
		workshop.tick(self)
		return
	if ocean:
		ocean.tick(self)
		return
	if rest or guide: return
	if result!="":
		if outro<40:
			outro+=1
			if sea.live: sea.advance_live(self)
			for f in a.fighters: f.tick+=1
			a.refresh()
		return
	if countdown>0:
		countdown-=1
		if countdown in [60,30]: cue("countdown")
		elif countdown==0: cue("go")
		if countdown==0 and keys.get(KEY_SPACE,false):
			a.fighters[0].guard_cool=23
		a.refresh()
		return
	if front and front.has_method("before_tick") and not front.before_tick(): return
	notice=maxi(0,notice-1)
	if finish_delay>0:
		finish_delay-=1
		a.clock+=1
		for fx in a.fx: fx.age+=1
		advance_live_fx()
		a.refresh()
		if finish_delay>0: return
	else:
		phase_flash=maxi(0,phase_flash-1)
		a.step()
		advance_live_fx()
		if a.kit.grabbed>0 and a.fighters[1].hp==0:
			clear_input()
			a.refresh()
			return
		if a.ended and feedback and a.stop>0:
			# Preserve the deciding hit before changing both actors to result poses.
			finish_delay=a.stop
			clear_input()
			a.refresh()
			return
	if not practice:
		remaining=maxi(0,remaining-1)
		if a.ended or remaining==0:
			# Compare fractions exactly so an undamaged 100 vs 500 is a draw.
			var hero=a.fighters[0]
			var boss=a.fighters[1]
			var diff=hero.hp*boss.max_hp-boss.hp*hero.max_hp
			result="平局" if not diff else "胜利" if diff>0 else "败北"
			result_reason="ko" if hero.hp<=0 or boss.hp<=0 else "time"
			if diff!=0: cue("victory" if diff>0 else "defeat")
			a.ended=true
			loadout.fx.reset()
			a.freeze_left=Vector2i.ZERO
			clear_input()
			a.kit=Arena.Play.new()
			a.flight=Arena.Flight.new()
			a.sprint=Arena.Sprint.new()
			a.stance.reset(a.fighters[0].face)
			a.fx.clear()
			for i in 2:
				var f=a.fighters[i]
				f.y=0
				f.flash=0
				f.change("idle" if diff==0 else "win" if (i==0)==(diff>0) else "down" if f.hp<=0 else "idle")
	if front and front.has_method("after_tick"): front.after_tick()
	a.refresh()
