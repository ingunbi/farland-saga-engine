extends RefCounted
# APD "(n)" annotations as consumed by the original battle-sequence path. Confirmed by x86
# function checks (local_private/analysis/2026-11-23/06_APD_효과음_큐_소비_해독.txt):
# - a cue fires when its frame is first shown (frame-0 cues at sequence start); cues are
#   one-shot and never refire on loops or rewinds;
# - one buffer per WAV number: a WAV that is already playing restarts from 0 instead of
#   overlapping; different WAVs mix freely; no looping, centre pan, full volume;
# - at the end of the attack sequence every battle buffer is released, cutting playing sounds;
# - magic presentation does not use APD cues (it plays its own magic WAV).
# Cue seconds are derived from APD S timing (frame start = sum of earlier frames' S).
var players:Dictionary={} # wave file -> AudioStreamPlayer
var streams:Dictionary={}
var parent:Node
var bus:="Master"

func attach(node:Node):parent=node

static func playable_cues(seq:Dictionary) -> Array:
	var cues:Array=[]
	for cue in seq.get("soundCues",[]):
		if str(cue.get("resolution",""))=="resolved" and str(cue.get("wave","")).ends_with(".wav"):cues.append(cue)
	return cues

# Cues whose frame start falls inside (previous, now]; a negative previous includes time 0.
# Several cues of one WAV on the same frame restart the same buffer, so they collapse to one.
static func due(cues:Array,previous:float,now:float) -> Array:
	var result:Array=[];var seen:Dictionary={}
	for cue in cues:
		var t=float(cue.get("time",0))
		if t<=previous or t>now:continue
		var key=str(cue.wave)+"@"+str(snappedf(t,0.0001))
		if seen.has(key):continue
		seen[key]=true;result.append(cue)
	return result

# Advances one opted-in animation state. state.sfx_elapsed stores the last processed elapsed time.
func advance(state:Dictionary,seq:Dictionary,elapsed:float) -> Array:
	if not state.get("sfx",false):return []
	var previous=float(state.get("sfx_elapsed",-1.0))
	if elapsed<=previous:return []
	state.sfx_elapsed=elapsed
	var fired=due(playable_cues(seq),previous,elapsed)
	for cue in fired:play(str(cue.wave))
	return fired

func player_for(wave:String) -> AudioStreamPlayer:
	var key=wave.to_lower()
	if not players.has(key):
		var player=AudioStreamPlayer.new();player.bus=bus;players[key]=player
		if parent:parent.add_child(player)
	return players[key]

func play(wave:String):
	var path="res://audio/"+wave.to_lower()
	if not streams.has(path):streams[path]=load(path) if ResourceLoader.exists(path) else null
	if streams[path]==null:return # missing WAV: the original drops the cue
	var player=player_for(wave)
	if player.stream!=streams[path]:player.stream=streams[path]
	if player.is_inside_tree():player.play(0.0) # restarts if already playing

func stop_all():
	for player in players.values():
		if player.is_inside_tree():player.stop()
