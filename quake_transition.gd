extends RefCounted
# 4136b5 / 41379c / 41359a: palette wave -> restore -> four-second debris.
func start() -> Dictionary:
	var palette:Array=[]
	for i in range(112):palette.append([0,0,0])
	return {"phase":2,"epoch":0,"palette":palette,"restore_start":-1,"fall_end":-1,"mode":"wave","done":false}
func advance(state:Dictionary,now:int):
	if state.done:return
	if int(state.phase)==-1:
		state.restore_start=now;state.fall_end=now+4000;state.phase=-2;state.mode="debris";return
	if int(state.phase)==-2:
		if now>int(state.fall_end):state.done=true;state.mode="done"
		return
	if int((now-int(state.epoch))/20.0)<int(state.phase):return
	for i in range(mini(90,int(state.phase))+1):
		if state.palette[i][0]>0:state.palette[i][0]=posmod(int(state.palette[i][0])-2,256)
		if state.palette[i][1]>0:state.palette[i][1]-=1
	if int(state.phase)<=90:
		state.palette[int(state.phase)]=[254,127,0];state.phase+=1
	elif state.palette[90][0]==0:state.phase=-1
# 441e5c..441f39: each channel uses integer interpolation at 128 steps.
func restore_channel(dimmed:int,original:int,elapsed_ms:int) -> int:
	var progress=mini(128,maxi(0,int(elapsed_ms/8.0)))
	return dimmed+int((original-dimmed)*progress/128.0)
