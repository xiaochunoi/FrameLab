extends RefCounted
# Local preferences and personal bests. The labs remain independent.
const PATH="user://tide_player.cfg"
const KEYS=[KEY_A,KEY_D,KEY_W,KEY_S,KEY_SPACE,KEY_SHIFT,KEY_E,KEY_J,KEY_K,KEY_U,KEY_I,KEY_L,KEY_O,KEY_H,KEY_Y]
const NAMES=["向左","向右","起跳","下蹲","防御","闪避","冲刺","轻拳","轻踢","重拳","重踢","特殊技","必杀技","投技","超必杀"]
const LABELS=["A","D","W","S","空格","Shift","E","J","K","U","I","L","O","H","Y"]
const PAD=["←","→","↑","↓","LB","RB","R摇杆","X","A","Y","B","LT","RT","L摇杆","LB+RB"]
const RESERVED=[KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_F1,KEY_F2,KEY_F3,KEY_F4,KEY_F5,KEY_F6,KEY_F7,KEY_F8,KEY_F9,KEY_F10,KEY_F11,KEY_F12,KEY_M,KEY_R,KEY_P,KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER,KEY_BACKSPACE,KEY_TAB,KEY_ALT,KEY_META,KEY_CTRL]
const CHANNELS=["master","sfx","music","ambience","ui"]
const DEFAULTS={"master":100,"sfx":100,"music":70,"ambience":65,"ui":85,"shake":100,"flash":100,
	"reduced":false,"clear":false,"full":false,"hints":true,"detail":true,"easy":false,"timeline":false}
var prefs=DEFAULTS.duplicate()
var mapping=KEYS.duplicate()
var seen=false
var records={}
var path=""
var save_error=false
var recovered=false
var pad=false
var conflict=false
var store=preload("res://battle/safe_settings.gd").new()
var baseline={}

func valid_config(file):
	if not FileAccess.file_exists(file): return null
	var cfg=ConfigFile.new()
	if cfg.load(file)!=OK: return null
	var version=cfg.get_value("player","version",0)
	if not version is int or version!=1: return null
	if not cfg.get_value("player","intro","") is bool: return null
	var keys=cfg.get_value("player","keys",[])
	if not keys is Array or keys.size()!=KEYS.size(): return null
	var check=[]
	for key in keys:
		if not key is int or key<=0 or key in RESERVED or key in check: return null
		check.append(key)
	if not cfg.has_section("settings"): return null
	for id in DEFAULTS:
		if typeof(cfg.get_value("settings",id,DEFAULTS[id]))!=typeof(DEFAULTS[id]): return null
	for level in ["easy","normal"]:
		var rec=cfg.get_value("records",level,{})
		if not rec is Dictionary: return null
		for field in rec:
			if not rec[field] is int or rec[field]<0: return null
	return cfg

func snapshot():
	return {"prefs":prefs.duplicate(),"mapping":mapping.duplicate(),"records":records.duplicate(true),"seen":seen}

func restore(file):
	path=file
	if file=="": return
	store.observe(path)
	var cfg=valid_config(path)
	prefs=DEFAULTS.duplicate()
	mapping=KEYS.duplicate()
	records={}
	seen=false
	recovered=false
	conflict=false
	save_error=false
	if not cfg:
		cfg=valid_config(path+".bak")
		recovered=cfg!=null
		store.restored=true
	if cfg:
		seen=cfg.get_value("player","intro")
		for id in prefs:
			var v=cfg.get_value("settings",id,prefs[id])
			prefs[id]=clampi(v,0,100) if typeof(v)==TYPE_INT else v
		mapping=cfg.get_value("player","keys")
		for level in ["easy","normal"]:
			if cfg.has_section_key("records",level):
				records[level]=cfg.get_value("records",level)
	baseline=snapshot()

func reconcile(local,old,incoming):
	if local==old: return incoming
	if incoming!=old and incoming!=local:
		conflict=true
		return incoming
	return local

func merge_latest(cfg):
	# Keep changes to unrelated settings. Treat key bindings as one unit so
	# independent assignments cannot combine into duplicate mappings.
	for id in prefs:
		prefs[id]=reconcile(prefs[id],baseline.prefs[id],cfg.get_value("settings",id,DEFAULTS[id]))
	mapping=reconcile(mapping,baseline.mapping,cfg.get_value("player","keys"))
	seen=seen or cfg.get_value("player","intro")
	for level in ["easy","normal"]:
		var remote=cfg.get_value("records",level,{})
		var old=baseline.records.get(level,{})
		var local=records.get(level,{})
		var combined=remote.duplicate()
		for id in local:
			match id:
				"wins","timeouts":
					combined[id]=remote.get(id,0)+maxi(0,local[id]-old.get(id,0))
				"damage","combo":
					combined[id]=maxi(remote.get(id,0),local[id])
				"first","lost","fastest":
					combined[id]=mini(remote.get(id,local[id]),local[id])
		if not combined.is_empty(): records[level]=combined

func save():
	if path=="": return
	save_error=true
	conflict=false
	if store.changed(path):
		var newest=store.stamp(path)
		var updated=valid_config(path)
		if not updated or newest!=store.stamp(path) or baseline.is_empty():
			conflict=true
			return
		merge_latest(updated)
		# Keep a disk baseline, even if another writer intervenes before commit.
		baseline.records={}
		for level in ["easy","normal"]:
			baseline.records[level]=updated.get_value("records",level,{})
		store.revision=newest
		store.restored=false
	var cfg=ConfigFile.new()
	cfg.set_value("player","version",1)
	cfg.set_value("player","intro",seen)
	cfg.set_value("player","keys",mapping)
	for id in prefs: cfg.set_value("settings",id,prefs[id])
	for level in records: cfg.set_value("records",level,records[level])
	var text=cfg.encode_to_text()
	if not store.commit(path,text,valid_config):
		conflict=conflict or store.conflict
		return
	var written=valid_config(path)
	if not written or written.encode_to_text()!=text: return
	baseline=snapshot()
	save_error=conflict
	recovered=false

func remember(b,combo,damage):
	if b.practice or b.result=="": return false
	var key="easy" if b.easy else "normal"
	var rec=records.get(key,{})
	rec.combo=maxi(rec.get("combo",0),combo)
	rec.damage=maxi(rec.get("damage",0),damage)
	var first=b.result=="胜利" and not rec.has("first")
	if b.result=="胜利":
		if first: rec.first=int(Time.get_unix_time_from_system())
		rec.wins=rec.get("wins",0)+1
		rec.lost=mini(rec.get("lost",100),100-b.a.fighters[0].hp)
		if b.a.fighters[1].hp<=0:
			rec.fastest=mini(rec.get("fastest",5940),5940-b.remaining)
		else: rec.timeouts=rec.get("timeouts",0)+1
	records[key]=rec
	save()
	return first

func assign(i,k):
	if k in RESERVED or k<=0: return "系统或菜单快捷键，换一个键"
	var at=mapping.find(k)
	if at!=-1 and at!=i: return "已分配给「%s」，换一个键"%NAMES[at]
	mapping[i]=k
	save()
	return ""

func translate(k):
	var at=mapping.find(k)
	if at>=0: return KEYS[at]
	return 0 if k in KEYS else k

func name_for(k):
	if k in KEYS: return LABELS[KEYS.find(k)]
	return OS.get_keycode_string(k)

func caption(text):
	# Split once to avoid cascading substitutions after swapping two keys.
	var words=text.replace("+"," + ").split(" ",false)
	for i in words.size():
		var at=LABELS.find(words[i])
		if at>=0: words[i]=PAD[at] if pad else name_for(mapping[at])
	return " ".join(words)
