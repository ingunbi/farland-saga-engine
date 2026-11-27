extends RefCounted
var definitions:Dictionary=read_definitions()
var nodes:Array=[]
var cursor:=0
var chapter:=1
var part:="begin"
var active:=false
var skipping:=false
static func read_definitions() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://events.json"))
	return parsed if parsed is Dictionary else {}

func phase_nodes(number: int, phase: String) -> Array:
	var definition: Variant = definitions.get(str(number))
	if not definition is Dictionary:
		return []
	var entries: Variant = definition.get(phase)
	var timeline: Array = entries if entries is Array else []
	if phase != "begin" or timeline.any(is_terminal_node):
		return timeline
	var sections: Variant = definition.get("sections")
	if not sections is Dictionary:
		return timeline
	var continuation: Variant = sections.get("start")
	if not continuation is Array:
		return timeline
	for index in range(continuation.size()):
		var node: Variant = continuation[index]
		if not is_terminal_node(node):
			continue
		if node.type == "battle":
			return timeline + continuation.slice(0, index + 1)
		break
	return timeline

static func is_terminal_node(node: Variant) -> bool:
	return node is Dictionary and node.get("type") in ["battle", "end"]

func begin(number: int, phase: String, extra_pages: Array = []) -> void:
	chapter = number
	part = phase
	# Keep map, music and scene commands in the chapter timeline.
	nodes = extra_pages + phase_nodes(number, phase)
	cursor = 0
	active = true
	skipping = false
func next() -> Dictionary:
	if cursor>=nodes.size():return {"type":"end"}
	var n:Dictionary=nodes[cursor];cursor+=1;return n
func pages() -> int:return nodes.filter(func(n):return n.type=="dialogue").size()
