extends RefCounted
# Original 442005/441dfd: palette progress = floor(elapsed / period), capped at 128.
var fade_alpha:=0.0
var fade_active:=false
var fade_from:=0.0
var fade_to:=0.0
var fade_start:=0
var fade_period:=0
var music_gain:=1.0
var music_active:=false
var music_from:=1.0
var music_to:=1.0
var music_start:=0
var music_interval:=10
func reset():
	fade_alpha=0;fade_active=false;fade_from=0;fade_to=0;fade_start=0;fade_period=0
	music_gain=1;music_active=false;music_from=1;music_to=1;music_start=0;music_interval=10
func start_fade(fade_in:bool,period_ms:int,now:int):
	update(now);fade_from=fade_alpha;fade_to=0.0 if fade_in else 1.0;fade_start=now;fade_period=maxi(0,period_ms)
	fade_active=fade_period>0
	if not fade_active:fade_alpha=fade_to
func start_music_fade(duration_arg:int,direction:int,now:int):
	update(now);music_from=music_gain;music_to=1.0 if direction!=0 else 0.0;music_start=now
	# MIDI backend steps 50/1000 on SetTimer(arg/50); Windows clamps a zero interval to 10ms.
	music_interval=maxi(10,int(duration_arg/50.0));music_active=duration_arg>0
	if not music_active:music_gain=music_to
func update(now:int):
	if fade_active:
		var level=mini(128,maxi(0,int((now-fade_start)/float(fade_period))))
		fade_alpha=lerpf(fade_from,fade_to,level/128.0);fade_active=level<128
	if music_active:
		var steps=maxi(0,int((now-music_start)/float(music_interval)))
		music_gain=move_toward(music_from,music_to,steps*0.05);music_active=not is_equal_approx(music_gain,music_to)
func finish_fade():fade_alpha=fade_to;fade_active=false
func finish_music_fade():music_gain=music_to;music_active=false
