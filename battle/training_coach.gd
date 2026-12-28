extends RefCounted
# All demonstrations go through the normal input buffer, hit tests and fixed
# simulation. Even the half-speed option only skips alternate training ticks.
const ROUTES=[
	["jab","straight","tail","tide","finisher"],
	["jab","upper","jump","air_punch","fly"],
	["jab","straight"]]
const COMMANDS={"jab":[KEY_J],"straight":[KEY_D,KEY_J],"tail":[KEY_L],"tide":[KEY_D,KEY_L],
	"finisher":[KEY_O],"upper":[KEY_D,KEY_U],"jump":[KEY_W],"air_punch":[KEY_J],"fly":[KEY_K]}
const DRILLS=["","jab","cross","kick","burst"]
const ATTACKS={"":"自由对练","jab":"快拳","cross":"追拳","kick":"重踢","burst":"爆发"}
const LESSONS=["挡住快拳","闪开重踢","轻拳接直拳","精准格挡与反击","击破玄角防御"]
const SPOTS=["中场","左角","右角","中场换边"]
var u
var b:
	get: return u.arcade
var profile=preload("res://battle/player_profile.gd").new()
var spot=0
var phase_start=1
var previous={}
var damage_by={}
var last_error=""
var breaks=0
var top_combo=0
var top_damage=0
var first_win=false
var tip_drill=""
var played=false
var inputs=[]
var presses={}
var failure=""
var lesson=-1
var route=-1
var index=0
var demo=0
var half_skip=false
var next_input=0
var awaiting=false
var jump_at=-1
var failed_step=-1
var retry_from=-1
var passed=false
var lesson_wait=0
var dodged=false
var kick_seen=false
var miss=""
var too_far=false
var last_match=""
var raw_outcome=""

func round_start():
	top_combo=0
	top_damage=0
	damage_by.clear()
	breaks=0
	last_error=""
	tip_drill=""
	first_win=false
	played=false
	inputs.clear()
	presses.clear()
	index=0
	awaiting=false
	half_skip=false
	next_input=10
	jump_at=-1
	passed=false
	lesson_wait=0
	dodged=false
	kick_seen=false
	failure=""
	miss=""
	raw_outcome=""
	last_match=""
	if not b.practice:
		stop_lesson()
		return
	if b.workshop or b.ocean: return
	var p=b.a.fighters[0]
	var c=b.a.fighters[1]
	b.phase=phase_start
	if spot in [1,2,3]:
		var center=[240,86,394,240][spot]
		p.face=-1 if spot in [1,3] else 1
		c.face=-p.face
		p.x=center-36.5*p.face
		c.x=center+36.5*p.face
		b.a.stance.reset(p.face)
	if lesson>=0: b.a.cooldown=72
	if lesson in [3,4]:
		p.x=210
		c.x=270

func stop_lesson():
	route=-1
	lesson=-1
	demo=0
	retry_from=-1
	failed_step=-1
	lesson_wait=0
	failure=""
	passed=false

func remember_round():
	previous={"hits":b.a.hits,"damage":b.a.damage,"combo":top_combo,"feel":"分招" if b.feedback else "原版","partner":b.AI_NAMES[b.a.behavior]}

func begin_lesson(i):
	stop_lesson()
	lesson=i
	if i==2: route=2
	spot=0
	phase_start=1
	b.infinite_meter=true
	b.drill_random=false
	b.drill=["jab","kick","","jab",""][i]
	b.partner([2,2,0,2,3][i])

func counter_hint():
	return profile.caption("松开防御按 J")+"  ·  轻拳起手 %d 帧"%u.studio.book.by_id.jab.start

func guard_hint():
	var c=b.a.fighters[1]
	if passed:
		if lesson==3: return "精准格挡后轻拳命中！    "+counter_hint()
		return "破防成功！贴身可用 "+profile.caption("J 轻拳")+"  ·  起手 %d 帧"%u.studio.book.by_id.jab.start
	if lesson==3:
		if index==1: return "现在反击！    "+counter_hint()
		if c.state=="jab" and c.tick>=c.move.start-6 and c.tick<c.move.start:
			return profile.caption("现在按 空格 ！")
		return profile.caption("拳头碰到前 6 帧内按 空格 ，松开后按 J 反击")
	if index==1:
		if not b.a.fighters[0].free_to_act(): return "挡下第一击  ·  等大肥鱼收招再按一次"
		return profile.caption("现在再按 O 破防")
	return profile.caption("按 O 打掉防御值，收招后再按一次 O")

func begin_combo(i,rate=0,from_step=-1):
	stop_lesson()
	route=i
	demo=rate
	retry_from=from_step
	b.infinite_meter=true
	b.partner(0)

func send_key(k,pressed):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=pressed
	b.keyboard(e)

func input_command(k,down):
	var observe=b.practice and not b.rest and not b.guide and k in profile.KEYS
	if observe and down:
		var row={"key":profile.caption(profile.name_for(k)),"at":b.a.clock,"end":-1,"state":"已接收","id":""}
		presses[k]=row
		inputs.append(row)
		if inputs.size()>48: inputs.pop_front()
	if observe and not down and presses.has(k):
		presses[k].end=b.a.clock
		presses.erase(k)
	send_key(k,down)
	if not observe or not down: return
	var row=presses[k]
	if not b.queue.is_empty() and b.queue.back().key==k and b.queue.back().at==b.a.clock:
		var q=b.queue.back()
		row.id=q.id
		row.state="等待"
		q.input_row=row
		if q.id in ["throw","super_wave"] and k in b.PARTNER:
			for i in range(inputs.size()-2,-1,-1):
				if inputs[i].state=="等待" and b.a.clock-inputs[i].at<=3:
					inputs[i].state="组合"
					break
	elif k==KEY_H:
		row.state="失效"
		row.id="throw"
		explain("距离不够，贴近后再投")
	elif k in [KEY_A,KEY_D,KEY_S,KEY_SPACE]:
		row.state={KEY_A:"向左",KEY_D:"向右",KEY_S:"下蹲",KEY_SPACE:"防御"}[k]

func title(id):
	if id in ["jump","dash","heavy",""]: return {"jump":"起跳","dash":"冲刺","heavy":"重拳","":""}[id]
	return u.studio.book.by_id[id].title if u.studio.book.by_id.has(id) else id

func current():
	if route<0 or index>=ROUTES[route].size(): return ""
	return ROUTES[route][index]

func forward_key():
	return KEY_D if b.a.fighters[1].x>b.a.fighters[0].x else KEY_A

func key_text(id):
	var words=[]
	for code in COMMANDS[id]:
		words.append(profile.caption(profile.name_for(forward_key() if code==KEY_D else code)))
	return "+".join(words)

func explain(why):
	if failure!="" or passed: return
	failed_step=index
	failure=why
	if route>=0: failure="第 %d 步 · "%(index+1)+why
	if lesson>=0: lesson_wait=84

func expired(q,reason=""):
	if q.has("input_row"): q.input_row.state="失效"
	if not b.practice: return
	var msg={"能量不足":"能量不足，先积蓄能量","已落地":"按晚了，在空中出招","空中不可用":"动作不符，落地后再按","闪避冷却":"等待闪避恢复"}.get(reason,"按早了，看到上一击命中再按")
	if route>=0: explain(msg)
	raw_outcome=msg

func executed(q):
	if q.has("input_row"): q.input_row.state="执行"
	if not b.practice: return
	if q.id in ["dodge_in","dodge_out","roll"] and b.a.fighters[1].state=="kick": dodged=true
	if route<0 or passed or failure!="": return
	if current()!=q.id:
		var wrong=(q.key==COMMANDS[current()].back())
		explain("方向不对，按 "+key_text(current()) if wrong else "顺序不对，下一步按 "+key_text(current()))
		return
	if q.id=="jump":
		index+=1
		jump_at=b.a.clock
		next_input=jump_at+10
		awaiting=false
		return
	miss=q.id
	too_far=true

func contact(src,dst,outcome,m):
	if src.cpu:
		if lesson==3:
			if outcome=="parry":
				index=1
				last_match="parry"
			elif outcome=="block": explain("按早了，等玄角出拳后再按防御")
			else: explain("按晚了，在拳头碰到前按防御")
			return
		if outcome in ["hit","break"]:
			var move_id=src.state
			damage_by[move_id]=damage_by.get(move_id,0)+dst.last_damage
			if outcome=="break": breaks+=1
			last_error=move_id
			if lesson in [0,1]: explain("看到起手就防御" if lesson==0 else "看到抬腿再向后闪避")
		elif lesson==0 and outcome in ["parry","block"]: succeed()
		elif lesson==1: explain("试试闪开，别只防御")
		return
	raw_outcome={"hit":"命中","block":"对方已防","parry":"被格挡","break":"破防"}.get(outcome,outcome)
	if outcome in ["hit","break"]:
		top_combo=maxi(top_combo,src.combo)
		top_damage=maxi(top_damage,src.combo_dmg)
	if lesson==3:
		if index==1 and m.get("id","")=="jab" and outcome=="hit": succeed()
		else: explain(profile.caption("先精准格挡，再按 J 反击"))
		return
	if lesson==4:
		if m.get("id","")!="finisher": explain(profile.caption("用 O 连打两次，观察橙色防御条"))
		elif outcome=="block":
			index=1
			next_input=b.a.clock+165
		elif outcome=="break" and index==1: succeed()
		else: explain("对手正在收招，等他防御后再打")
		return
	if not b.practice or route<0 or passed or failure!="": return
	miss=""
	if outcome not in ["hit","break"]:
		explain("对方已防，等对手收招再打")
		return
	var count=index+1-int(jump_at>=0)
	if src.combo<count:
		explain("按晚了，命中后立即接招")
		return
	index+=1
	awaiting=false
	next_input=b.a.clock+1
	if current()=="": succeed()

func succeed():
	if passed or failure!="": return
	passed=true
	if lesson in [0,1,2]: lesson_wait=62

func before_tick():
	if not b.practice: return true
	if lesson in [3,4] and passed:
		if lesson_wait>=35 and b.a.fighters[1].y>=0 and b.a.fighters[0].free_to_act(): return false
		lesson_wait+=1
		return true
	if lesson_wait>0:
		lesson_wait-=1
		if lesson_wait>0: return false
		if lesson_wait==0:
			if not passed: b.restart(false)
			elif lesson<2: begin_lesson(lesson+1)
			else: finish_tutorial()
			return false
	if demo==2:
		half_skip=not half_skip
		if half_skip: return false
	if route<0 or passed or failure!="": return true
	if retry_from>=0 and index>=retry_from:
		retry_from=-1
		demo=0
		b.tell("现在轮到你了")
	if demo and not awaiting and b.a.clock>=next_input:
		var buttons=COMMANDS[current()].duplicate()
		if buttons.front()==KEY_D: buttons[0]=forward_key()
		awaiting=true
		for k in buttons: input_command(k,true)
		for k in buttons: input_command(k,false)
	return true

func finish_tutorial():
	stop_lesson()
	b.partner(0)
	b.tell("三课完成！试试正式对战")

func after_tick():
	if not b.practice:
		if b.result!="" and not played:
			played=true
			first_win=profile.remember(b,top_combo,top_damage)
			for id in damage_by:
				if id in DRILLS and damage_by[id]>damage_by.get(tip_drill,0): tip_drill=id
			if breaks>=2 and "burst" in damage_by: tip_drill="burst"
		return
	if passed or failure!="": return
	var p=b.a.fighters[0]
	var c=b.a.fighters[1]
	if lesson==3 and index==1 and c.state!="hurt":
		explain(profile.caption("反击晚了，格挡后立即松开并按 J"))
	elif lesson==4 and index==1 and b.a.clock>next_input:
		explain(profile.caption("第二次出招太晚，收招后立即再按 O"))
	if lesson==1:
		if c.state=="kick":
			kick_seen=true
			if p.invul>0 and c.tick>=c.move.start: dodged=true
		elif kick_seen:
			if dodged: succeed()
			else: explain("看到抬腿再向后闪避")
	if route<0: return
	if miss!="":
		if not p.move.is_empty() and p.tick>=p.move.start:
			for box in p.attack_boxes(true):
				if box.end.x>=c.hurtbox().position.x and box.position.x<=c.hurtbox().end.x: too_far=false
			if p.tick>=p.move.start+p.move.active: explain("距离不够，先靠近" if too_far else "没打中，调整出手高度")
		elif p.move.is_empty(): explain("没打中，先等对手收招")
	elif index>0 and b.queue.is_empty() and c.state!="hurt" and not awaiting:
		explain("按晚了，命中后立即接招")
