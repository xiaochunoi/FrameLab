extends RefCounted
const Sequence=preload("res://sequence.gd")
const NAMES=["原版","快速收拳","压住再收","分段回防","缓慢收拳"]
const NOTES=["沿用研究室原始时长","快速拉回，尽早接下一拳","拳留在前方，最后快速收回","先拉回胸前，再稳住架势","均匀放慢整个回收过程"]
# Unfrozen ticks after contact. All lanes share the same initial
# impact and recoil. The rest weights master poses 6 through 11.
const COMMON=[5,5,5,6,6]
const TAIL=[
	[],
	[1,1,1,1,1,2],
	[7,1,1,1,1,2],
	[1,1,1,6,1,3],
	[3,3,3,3,3,4]
]
var style=0
var tracks=[[]]

func _init():
	for i in range(1,TAIL.size()):
		var track=COMMON.duplicate()
		for j in TAIL[i].size():
			for n in TAIL[i][j]: track.append(6+j)
		tracks.append(track)

func duration(p,index):
	if index>0: return tracks[index].size()
	return p.move.end-p.move.recoil_tick if p.move.has("recoil_tick") else 0

func sync(p,grid):
	if p.state!="heavy" or not p.move.has("recoil_tick"): return
	# In the grid, let every lane finish before the next synchronized trial.
	p.duration=p.move.recoil_tick+duration(p,4 if grid else style)

func frame(p,index)->int:
	if not p.move.has("recoil_tick"): return p.frame()
	var age=p.tick-p.move.recoil_tick
	if age>=duration(p,index): return -1
	if index==0: return p.frame()
	# Sparse strips keep their preceding available drawing.
	var picks=Sequence.PICKS[p.last_row]
	var phase=tracks[index][age]
	for j in range(picks.size()-1,-1,-1):
		if picks[j]<=phase: return j
	return p.frame()

func beat(p,index)->String:
	if p.state!="heavy" or not p.move.has("recoil_tick"): return ""
	var age=p.tick-p.move.recoil_tick
	if age==0: return "接触"
	if age>=duration(p,index): return "可行动"
	if age<COMMON.size(): return "跟进"
	return "%02d F"%[duration(p,index)-age]
