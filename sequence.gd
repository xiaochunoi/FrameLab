extends RefCounted
# 60 Hz, zero-based time. Indices into the 12-drawing master double as phase IDs.
const COUNTS=[4,6,8,12]
const PICKS=[[0,2,5,9],[0,2,4,5,9,11],[0,2,3,4,5,6,9,11],[0,1,2,3,4,5,6,7,8,9,10,11]]
const HIT=[2,3,4,5]
const FISTS=[Vector2(335,166),Vector2(329,153),Vector2(317,152),Vector2(322,146)]
const PHASE=["预备","下沉","蓄力","蹬地","加速","打点","跟进","卸力","回拉","收拳","回防","复位"]
const SPANS=[2,1,3,1,2,3,2,1,2,2,2,3]
const SPEED=[0.1,0.25,0.5,0.75,1.0,1.5,2.0]
const PATH="user://timing.json"
const LEGACY="res://timing.json"
var store=preload("res://battle/safe_settings.gd").new()
var save_message=""
var mode=0
var row=2
var tick=0
var speed=2
var running=true
var looped=true
var onion=false
var ground=true
var trace=false
var boxes=false
var prefs=[]
var acc=0.0
var dirty=false

func defaults():
	var tracks=[]
	for picks in PICKS:
		var frames=[]
		for i in picks.size():
			var span=0
			for j in range(picks[i],picks[i+1] if i+1<picks.size() else 12):
				span+=SPANS[j]
			frames.append({"ticks":span,"x":0,"y":0})
		tracks.append(frames)
	return {"tracks":tracks,"stop":5,"rest":12}

func _init():
	prefs=[defaults(),defaults()]

func current():
	return prefs[mode]

func track(r):
	return current().tracks[r]

func source(r,i):
	return Vector2i(r,i) if not mode else Vector2i(3,PICKS[r][i])

func span(r,i):
	return track(r)[i].ticks+(current().stop if HIT[r]==i else 0)

func start(r,i):
	var val=0
	for j in i: val+=span(r,j)
	return val

func length(r):
	return start(r,COUNTS[r])

func total():
	var top=0
	for r in 4: top=maxi(top,length(r))
	return top

func frame(r):
	for i in COUNTS[r]:
		if tick<start(r,i+1): return i
	return COUNTS[r]-1

func freeze(r):
	return tick>=start(r,HIT[r]) and tick<start(r,HIT[r])+current().stop

func phase(r):
	if tick>=length(r): return "间隔" if tick>=total() else "结束"
	if freeze(r): return "停顿"
	return PHASE[PICKS[r][frame(r)]]

func seek(t):
	tick=clampi(t,0,total()-1)
	running=false
	acc=0.0

func pose(d):
	seek(start(row,posmod(frame(row)+d,COUNTS[row])))

func play():
	if not running and (tick>=total() or (tick==total()-1 and not looped)): seek(0)
	running=not running

func update(dt):
	if not running: return false
	acc+=dt*60.0*SPEED[speed]
	if acc<1.0: return false
	var step=floori(acc)
	acc-=step
	tick+=step
	if not looped and tick>=total():
		seek(total()-1)
	else:
		tick%=total()+current().rest
	return true

func hit_stops()->Vector2i:
	var t=current()
	return Vector2i(t.stop,t.get("boss_stop",t.stop))

func set_hit_stops(pair:Vector2i):
	var now=frame(row)
	var t=current()
	t.stop=clampi(pair.x,0,20)
	var boss=clampi(pair.y,0,20)
	if boss==t.stop: t.erase("boss_stop")
	else: t.boss_stop=boss
	dirty=true
	seek(start(row,now))

func edit(key,d):
	var i=frame(row)
	var f=track(row)[i]
	if key=="stop":
		var value=current().stop+d
		set_hit_stops(Vector2i(value,value))
		return
	if key=="rest":
		current()[key]=clampi(current()[key]+d,0,60)
	elif key=="ticks":
		f.ticks=clampi(f.ticks+d,1,24)
	elif key in ["x","y"]:
		f[key]=clampi(f[key]+d,-20,20)
	else: return
	dirty=true
	seek(start(row,i))

func restore():
	prefs[mode]=defaults()
	dirty=true
	seek(0)

func save_settings(path=PATH):
	var content=JSON.stringify({"version":1,"hz":60,"modes":prefs,"mode":mode,"speed":speed,"ground":ground,"trace":trace,"boxes":boxes,"onion":onion,"looped":looped,"picks":PICKS,"impact":HIT}, "  ")
	if not store.commit(path,content):
		save_message="其他窗口已保存，请重开研究室后再编辑" if store.conflict else "保存失败，请检查用户目录权限"
		return false
	dirty=false
	return true

func load_settings(path=PATH,legacy=""):
	store.observe(path)
	if FileAccess.file_exists(path) and read_settings(path): return true
	if FileAccess.file_exists(path+".bak") and read_settings(path+".bak"):
		store.restored=true
		return true
	if legacy=="" and path==PATH:
		legacy=LEGACY if OS.has_feature("editor") else OS.get_executable_path().get_base_dir().path_join("timing.json")
	if legacy!="" and FileAccess.file_exists(legacy):
		if not read_settings(legacy): return false
		# Preserve the legacy file unchanged and place the migrated copy in user://.
		if not save_settings(path): push_warning(save_message)
		return true
	store.restored=true
	return not FileAccess.file_exists(path)

func read_settings(path):
	var obj=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not obj is Dictionary or obj.get("version")!=1 or not obj.get("modes") is Array or obj.modes.size()!=2: return false
	var fresh=[defaults(),defaults()]
	for index in 2:
		var item=obj.modes[index]
		if not item is Dictionary or not item.get("tracks") is Array or item.tracks.size()!=4: return false
		for k in ["stop","rest"]:
			if not is_number(item.get(k)): return false
			fresh[index][k]=clampi(int(item[k]),0,20 if k=="stop" else 60)
		if item.has("boss_stop"):
			if not is_number(item.boss_stop): return false
			fresh[index].boss_stop=clampi(int(item.boss_stop),0,20)
		for r in 4:
			if not item.tracks[r] is Array or item.tracks[r].size()!=COUNTS[r]: return false
			for i in COUNTS[r]:
				var f=item.tracks[r][i]
				if not f is Dictionary: return false
				for k in ["ticks","x","y"]:
					if not is_number(f.get(k)): return false
					fresh[index].tracks[r][i][k]=clampi(int(f[k]),1 if k=="ticks" else -20,24 if k=="ticks" else 20)
	prefs=fresh
	if is_number(obj.get("mode")): mode=clampi(int(obj.mode),0,1)
	if is_number(obj.get("speed")): speed=clampi(int(obj.speed),0,SPEED.size()-1)
	for k in ["ground","trace","boxes","onion","looped"]:
		if obj.get(k) is bool: set(k,obj[k])
	dirty=false
	seek(0)
	running=true
	return true

func is_number(v):
	return typeof(v) in [TYPE_INT,TYPE_FLOAT]
