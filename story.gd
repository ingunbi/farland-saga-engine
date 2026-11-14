extends RefCounted
var definitions:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://events.json"))
var nodes:Array=[]
var cursor:=0
var chapter:=1
var part:="begin"
var active:=false
var skipping:=false
func begin(number:int,phase:String):
	chapter=number;part=phase;nodes=definitions[str(number)][phase];cursor=0;active=true;skipping=false
func next() -> Dictionary:
	if cursor>=nodes.size():return {"type":"end"}
	var n:Dictionary=nodes[cursor];cursor+=1;return n
func pages() -> int:return nodes.filter(func(n):return n.type=="dialogue").size()
