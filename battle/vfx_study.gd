extends "res://battle/vfx_loadout.gd"

const View=preload("res://battle/vfx_screen.gd")
const INPUTS=["L","前 + L","S + L","长按 U","近身 J + K","O"]
const GAPS=[93,104,82,86,61,115]
const SPEEDS=[1,2,4]
const HOLD=22
const LEAD=9
enum {SPLIT, SOLO, LIVE}
var mode=SPLIT
var skill=0
var partner=0
var rate=0
var fraction=0
var looping=true
var second
var save_status=0

func open(b):
	load_choices()
	fx=b.loadout.fx
	fx.load_sheets(IDS)
	# Two views, only one simulation. Neither rendering pass can issue a strike.
	second=SubViewport.new()
	second.size=b.a.ring.size
	second.canvas_item_default_texture_filter=Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	b.a.add_child(second)
	var replica=b.a.Stage.new()
	replica.game=b.a
	replica.study_lane=1
	replica.scale=b.a.stage.scale
	second.add_child(replica)
	change_mode(b,SPLIT)

func close(b):
	b.a.stage.study_lane=-1
	second.render_target_update_mode=SubViewport.UPDATE_DISABLED
	second.queue_free()
	b.a.sound.pause_abyss(false)
	b.clear_input()

func redraw(b):
	b.a.refresh()
	if mode==SPLIT: second.get_child(0).queue_redraw()

func change_mode(b,next):
	var reset=mode==LIVE or next==LIVE or b.a.clock==0
	mode=next
	b.a.stage.study_lane=0 if mode==SPLIT else -1
	second.render_target_update_mode=SubViewport.UPDATE_ALWAYS if mode==SPLIT else SubViewport.UPDATE_DISABLED
	if reset: replay(b)
	else: redraw(b)

func replay(b):
	b.a.behavior=partner if mode==LIVE else 0
	b.restart()
	b.a.sound.pause_abyss(false)
	var gap=GAPS[skill]*b.a.fighters[0].face
	b.a.fighters[0].x=240-gap*0.5
	b.a.fighters[1].x=240+gap*0.5
	fx.reset()
	fraction=0
	redraw(b)

func duration(b):
	return LEAD+b.u.studio.book.by_id[IDS[skill]].end+(HOLD if skill==3 else 0)+47

func pause(b,value):
	b.rest=value
	b.sea.freeze(value)
	b.a.sound.pause_abyss(value)
	if value: b.clear_input()
	b.u.queue_redraw()

func cast(b):
	b.queue.append({"id":IDS[skill],"at":b.a.clock,"key":KEY_ENTER,"delay":0,"hold":false})
	if b.queue.size()>3: b.queue.pop_front()

func advance(b):
	var a=b.a
	if mode!=LIVE:
		if a.clock>=duration(b):
			replay(b)
			return
		if a.clock==LEAD: cast(b)
		if skill==3: a.held[KEY_U]=a.kit.charge_ticks<HOLD
	b.notice=maxi(0,b.notice-1)
	a.step()
	b.sea.advance_live(b)
	fx.update(b,IDS)
	if mode==LIVE and fx.index>=0 and fx.life==0: skill=fx.index
	if mode!=LIVE and not looping and a.clock>=duration(b): pause(b,true)
	redraw(b)

func tick(b):
	if b.rest: return
	fraction+=1
	if fraction<SPEEDS[rate]: return
	fraction=0
	advance(b)

func handle(b,k,down):
	if not down: return mode!=LIVE
	var action={KEY_ESCAPE:"home",KEY_BACKSPACE:"home",KEY_P:"pause",KEY_PERIOD:"step",
		KEY_F:"rate",KEY_R:"replay",KEY_M:"mute",KEY_Q:"swap",KEY_TAB:"toggle",
		KEY_F2:"partner",KEY_V:"view",KEY_T:"loop",KEY_BRACKETLEFT:"pick0",KEY_BRACKETRIGHT:"pick1"}
	if k>=KEY_1 and k<=KEY_6:
		click(b,"move"+str(k-KEY_1))
	elif action.has(k): click(b,action[k])
	elif mode==LIVE:
		if k in [KEY_ENTER,KEY_KP_ENTER]: click(b,"cast")
		else: return k in [KEY_F1,KEY_F3]
	elif k in [KEY_A,KEY_B]: click(b,"pick"+str(k-KEY_A))
	elif k in [KEY_LEFT,KEY_RIGHT]: click(b,"move"+str(posmod(skill+(1 if k==KEY_RIGHT else -1),6)))
	elif k in [KEY_SPACE,KEY_ENTER]: click(b,"replay")
	return true

func click(b,id):
	if id=="": return
	if id=="home":
		b.home(b.u)
		return
	if id.begins_with("move"):
		skill=int(id[-1])
		if mode!=LIVE: replay(b)
	elif id.begins_with("pick") or id=="swap":
		choices[skill]=1-choices[skill] if id=="swap" else int(id[-1])
		save_status=0
	elif id.begins_with("mode"): change_mode(b,int(id[-1]))
	else:
		match id:
			"toggle": change_mode(b,SPLIT if mode==LIVE else LIVE)
			"view": change_mode(b,SOLO if mode==SPLIT else SPLIT)
			"replay": replay(b)
			"cast":
				if mode==LIVE and not b.rest: cast(b)
			"pause": pause(b,not b.rest)
			"step":
				pause(b,true)
				var muted=b.a.muted
				b.a.muted=true
				advance(b)
				b.a.muted=muted
				pause(b,true)
			"loop":
				looping=not looping
				if looping and mode!=LIVE and b.a.clock>=duration(b): replay(b)
			"rate":
				rate=(rate+1)%3
				fraction=0
			"partner":
				if mode==LIVE:
					partner=(partner+1)%3
					replay(b)
			"mute":
				b.a.muted=not b.a.muted
				b.a.sound.silence()
			"save":
				if save_status==2:
					load_choices()
					save_status=3
				else:
					save_status=1 if save_choices() else (2 if store.conflict else 4)
	redraw(b)

func paint(u,b):
	View.paint(u,b,self)
