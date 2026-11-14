extends Control
const Battle=preload("res://battle.gd")
const OriginalAnimations=preload("res://animation_library.gd")
const SceneCamera=preload("res://scene_camera.gd")
var scene_camera=SceneCamera.new()
var terrain_entries:Array=[]
var animation_depths:Dictionary={}
var effect_cloud:Dictionary={}
var projectile:Dictionary={}
var quake_restore:ColorRect
var quake_view:TextureRect
var quake_palette:ImageTexture
var effect_callbacks=preload("res://effect_callbacks.gd").new()
var ballistics=preload("res://ballistics.gd").new()
var collecting_overlays:=false
var collected_overlays:Array=[]
const Story=preload("res://story.gd")
var animation_library=OriginalAnimations.new()
var story=Story.new()
var active_map:Dictionary={}
var world_cells:Dictionary={}
var scene_units:Array=[]
var map_cache:Dictionary={}
var placements:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://stages/placements.json"))
var animation_states:Dictionary={}
var display_hp:Dictionary={}
var play_speed:=1.0
var carried_party:Array=[]
var story_running:=false
var story_token:=0
var story_panel:PanelContainer
var story_portrait:TextureRect
var story_name:Label
var story_text:RichTextLabel
var story_next:Button
var story_caption:Label
var scene_generation:=0
var scene_walks:Dictionary={}
var story_page:=0
var loop_sound:=false
var story_audio:AudioStreamPlayer
var story_sfx:AudioStreamPlayer
var header_title:Label
var phase_checkpoint:=false
var prop_classes:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://animations/props.json"))
var battle=Battle.new()
var sprites:Dictionary={}
var portraits:Dictionary={}
var map_texture:Texture2D
var selected:=1
var busy:=false
var zoom:=1.45
var offset:=Vector2.ZERO
var grid:=false
var hover:=Vector2i(-99,-99)
var font:Font
var status:Label
var details:Label
var logs:Label
var roster:HBoxContainer
var end_button:Button
var animation_positions:Dictionary={}
var flash_id:=-1
var result_panel:PanelContainer
var dragging:=false
var autoplay:=false
var ui_root:Control
var top:PanelContainer
var hero_card:PanelContainer
var action_bar:HBoxContainer
var menu_panel:PanelContainer
var target_panel:PanelContainer
var portrait:TextureRect
var hp_bar:ProgressBar
var objective:Label
var target_label:Label
var confirm_button:Button
var move_button:Button
var magic_button:Button
var magic_menu:PopupMenu
var chosen_spell:Dictionary={}
var attack_button:Button
var wait_button:Button
var mode:="select"
var pending:=Vector2i(-99,-99)
var touch_points:Dictionary={}
var pointer_start:=Vector2.ZERO
var pointer_last:=Vector2.ZERO
var pointer_down:=false
var pointer_dragged:=false
var screen_ready:=false
var last_landscape:=true
var known_hp:Dictionary={}
var movement_cache:Dictionary={}
var undo_button:Button
var hint_label:Label
var journal_panel:PanelContainer
var journal_text:Label
var help_panel:PanelContainer
var turn_dialog:ConfirmationDialog
var restart_dialog:ConfirmationDialog
var camera_tween:Tween
var notice_text:=""
var notice_until:=0
var verifying:=false
func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	Engine.max_fps=60
	story_audio=AudioStreamPlayer.new();add_child(story_audio)
	story_sfx=AudioStreamPlayer.new();add_child(story_sfx)
	story_audio.finished.connect(func():
		if loop_sound:story_audio.play())
	DisplayServer.window_set_title("파랜드 택틱스 · Mac 0.12")
	set_scene_map(1)
	for id in [1,2,3,4,5,6,9,11,12,13,19,20]:
		var path="res://portraits/characters/%d.png"%id
		if ResourceLoader.exists(path):portraits[id]=load(path)

	var system_font=SystemFont.new();system_font.font_names=PackedStringArray(["Apple SD Gothic Neo","Noto Sans CJK KR","Arial"]);font=system_font
	var theme=Theme.new();theme.default_font=font;theme.default_font_size=16;self.theme=theme
	RenderingServer.set_default_clear_color(Color("25392f"))
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	get_window().min_size=Vector2i(1100,700)
	build_ui();screen_ready=true;resized.connect(layout_ui);layout_ui();focus_party();refresh()
	if "--verify-mac" in OS.get_cmdline_user_args():verifying=true;battle.save_path="user://mac-ui-verification.json";call_deferred("verify_mac")
	if "--verify-campaign" in OS.get_cmdline_user_args():verifying=true;call_deferred("verify_campaign")
	if "--verify-animations" in OS.get_cmdline_user_args():verifying=true;call_deferred("verify_animations")
	if not Array(OS.get_cmdline_user_args()).any(func(a):return a.begins_with("--verify")):call_deferred("start_new_game")
	if "--verify-play" in OS.get_cmdline_user_args():call_deferred("verify_play")

func label_for(text:String,size:int=16) -> Label:
	var l=Label.new();l.text=text;l.add_theme_font_size_override("font_size",size);return l
func style(color:String,border:String="40616b",margin:int=12) -> StyleBoxFlat:
	var s=StyleBoxFlat.new();s.bg_color=Color(color);s.border_color=Color(border);s.set_border_width_all(1);s.set_corner_radius_all(10);s.set_content_margin_all(margin);return s
func panel() -> PanelContainer:
	var p=PanelContainer.new();p.add_theme_stylebox_override("panel",style("132a32ee"));ui_root.add_child(p);return p
func button(text:String,action:Callable,parent:Node,accent:bool=false) -> Button:
	var b=Button.new();b.focus_mode=Control.FOCUS_NONE;b.text=text;b.custom_minimum_size=Vector2(76,48);b.add_theme_font_size_override("font_size",17)
	b.add_theme_stylebox_override("normal",style("196078" if accent else "213d48","65b4c9" if accent else "45616b",10))
	b.add_theme_stylebox_override("hover",style("33768a","b9e8ed",10));b.add_theme_stylebox_override("pressed",style("478a9a","f5d88a",10));b.add_theme_stylebox_override("disabled",style("1a2b32","33464e",10))
	b.add_theme_color_override("font_color",Color("f4f4e6"));b.add_theme_color_override("font_disabled_color",Color("74898c"));b.pressed.connect(action);parent.add_child(b);return b
func build_ui():
	ui_root=Control.new();ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);ui_root.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(ui_root)
	top=panel();var row=HBoxContainer.new();row.add_theme_constant_override("separation",10);top.add_child(row)
	var titles=VBoxContainer.new();titles.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(titles)
	header_title=label_for("FARLAND / 첫 전투",14);titles.add_child(header_title);status=label_for("",22);titles.add_child(status)
	objective=label_for("",16);row.add_child(objective)
	undo_button=button("되돌리기 ⌘Z",undo_action,row);button("전체 지도 M",fit_map,row);button("확대 +",func():zoom_at(1.2,field_center()),row);button("축소 −",func():zoom_at(1/1.2,field_center()),row);button("메뉴",func():menu_panel.visible=not menu_panel.visible,row)
	roster=HBoxContainer.new();roster.add_theme_constant_override("separation",8);ui_root.add_child(roster)
	hero_card=panel();row=HBoxContainer.new();row.add_theme_constant_override("separation",12);hero_card.add_child(row)
	portrait=TextureRect.new();portrait.custom_minimum_size=Vector2(72,84);portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;row.add_child(portrait)
	var info=VBoxContainer.new();info.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(info)
	details=label_for("",18);info.add_child(details)
	hp_bar=ProgressBar.new();hp_bar.custom_minimum_size=Vector2(170,10);hp_bar.show_percentage=false;hp_bar.add_theme_stylebox_override("background",style("081c24","081c24",0));hp_bar.add_theme_stylebox_override("fill",style("61c99c","61c99c",0));info.add_child(hp_bar)
	logs=label_for("",13);logs.modulate=Color("b2d2d7");info.add_child(logs)
	action_bar=HBoxContainer.new();action_bar.add_theme_constant_override("separation",8);ui_root.add_child(action_bar)
	move_button=button("이동 V",func():set_mode("move"),action_bar,true)
	attack_button=button("공격 A",func():set_mode("attack"),action_bar,true)
	magic_button=button("마법·특수기 S",open_magic_menu,action_bar,true)
	magic_menu=PopupMenu.new();add_child(magic_menu);magic_menu.id_pressed.connect(func(id):chosen_spell=battle.magic[id];set_mode("magic");notice(chosen_spell.name+" · 대상 선택 후 Enter"))
	wait_button=button("대기 W",wait_selected,action_bar)
	end_button=button("턴 종료 Space",request_end_turn,action_bar,true)
	for b in action_bar.get_children():b.custom_minimum_size=Vector2(91,70)
	target_panel=panel();var v=VBoxContainer.new();v.add_theme_constant_override("separation",8);target_panel.add_child(v)
	target_label=label_for("",17);target_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;target_label.custom_minimum_size=Vector2(280,50);v.add_child(target_label);row=HBoxContainer.new();v.add_child(row)
	confirm_button=button("이동 확정",confirm_pending,row,true);confirm_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	button("취소 Esc",cancel_action,row);target_panel.hide()
	menu_panel=panel();var scroll=ScrollContainer.new();scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;menu_panel.add_child(scroll);v=VBoxContainer.new();v.size_flags_horizontal=Control.SIZE_EXPAND_FILL;v.add_theme_constant_override("separation",8);scroll.add_child(v)
	v.add_child(label_for("전투 메뉴",22))
	button("저장  ⌘S",save_action,v)
	button("불러오기  ⌘O",load_action,v)
	button("행동 되돌리기  ⌘Z",undo_action,v)
	button("격자 표시",func():grid=not grid;queue_redraw(),v)
	button("아군 위치로",focus_party,v);button("전체 지도",fit_map,v)
	button("전체 화면  ⌃⌘F",toggle_fullscreen,v)
	button("전투 속도 전환 · T",cycle_speed,v);button("새 게임 · 서장부터",start_new_game,v);button("전투 기록  L",toggle_journal,v);button("조작 안내  ?",toggle_help,v);button("처음부터",request_restart,v);button("닫기",func():menu_panel.hide(),v);menu_panel.hide()
	result_panel=panel();result_panel.add_theme_stylebox_override("panel",style("142b32","cfbf83",24));result_panel.hide()
	hint_label=label_for("",16);hint_label.add_theme_constant_override("outline_size",4);hint_label.add_theme_color_override("font_outline_color",Color("0b1a22"));hint_label.clip_text=true;hint_label.mouse_filter=Control.MOUSE_FILTER_IGNORE;ui_root.add_child(hint_label)
	journal_panel=panel();var log_scroll=ScrollContainer.new();journal_panel.add_child(log_scroll);journal_text=label_for("",15);journal_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;journal_text.custom_minimum_size.x=330;log_scroll.add_child(journal_text);journal_panel.hide()
	help_panel=panel();var help_box=VBoxContainer.new();help_box.add_theme_constant_override("separation",14);help_panel.add_child(help_box)
	help_box.add_child(label_for("Mac 조작 안내",26))
	help_box.add_child(label_for("클릭: 선택·이동/공격 미리보기   Enter: 확정\n우클릭: 취소   드래그: 지도 이동\n휠·핀치·+/−: 확대/축소   트랙패드 두 손가락: 이동\n1·2·3·4: 아군 선택   Tab / Shift Tab: 행동할 아군 순회\nV: 이동(가려진 칸 우선)   A: 공격(적 우선)   S: 마법·특수기   W: 대기   R: 회전\n방향키: 지도 이동   F: 선택 유닛 보기   M: 전체 지도\n⌘S: 저장   ⌘O: 불러오기   ⌘Z: 되돌리기\nSpace: 턴 종료   L: 전투 기록   G: 격자\n⌃⌘F: 전체 화면   Esc: 취소·창 닫기",17))
	button("닫기 Esc",func():help_panel.hide(),help_box);help_panel.hide()
	turn_dialog=ConfirmationDialog.new();turn_dialog.title="아군 행동이 남았습니다";turn_dialog.ok_button_text="턴 종료";turn_dialog.cancel_button_text="계속 행동";turn_dialog.confirmed.connect(enemy_turn);add_child(turn_dialog)
	restart_dialog=ConfirmationDialog.new();restart_dialog.title="첫 전투를 다시 시작할까요?";restart_dialog.dialog_text="저장하지 않은 현재 전투 진행은 초기화됩니다.";restart_dialog.ok_button_text="다시 시작";restart_dialog.cancel_button_text="취소";restart_dialog.confirmed.connect(restart);add_child(restart_dialog)
	build_story_ui()
func layout_ui():
	if not screen_ready:return
	get_window().content_scale_size=Vector2i(1280,800)
	var w=size.x;var h=size.y
	top.position=Vector2(12,12);top.size=Vector2(w-24,66)
	objective.visible=true
	roster.position=Vector2(16,88)
	hero_card.position=Vector2(12,h-122);hero_card.size=Vector2(370,110)
	action_bar.position=Vector2(w-510,h-76)
	for b in action_bar.get_children():b.custom_minimum_size=Vector2(116,52)
	target_panel.position=Vector2(w-340,h-234);target_panel.size=Vector2(328,144)
	menu_panel.position=Vector2(w-300,88);menu_panel.size=Vector2(288,minf(h-106,640))
	result_panel.position=Vector2(w/2-240,h/2-125);result_panel.size=Vector2(480,250)
	hint_label.position=Vector2(400,h-114);hint_label.size=Vector2(w-750,32)
	journal_panel.position=Vector2(12,150);journal_panel.size=Vector2(360,minf(360,h-290))
	help_panel.position=Vector2(w/2-330,h/2-235);help_panel.size=Vector2(660,470)
	story_panel.position=Vector2(20,h-260);story_panel.size=Vector2(w-40,240)
	story_caption.position=Vector2(24,20);story_caption.size=Vector2(w-48,38)
	clamp_camera();queue_redraw()

func field_center() -> Vector2:return play_rect().get_center()
func play_rect() -> Rect2:return Rect2(0,145,size.x,size.y-280)
func clamp_camera():
	var bounds=play_rect();var map_size=map_texture.get_size()*zoom
	for axis in range(2):
		if map_size[axis]>bounds.size[axis]:offset[axis]=clampf(offset[axis],bounds.end[axis]-map_size[axis],bounds.position[axis])
		else:offset[axis]=bounds.get_center()[axis]-map_size[axis]/2
func camera_to(world:Vector2,smooth:bool=true):
	if camera_tween and camera_tween.is_valid():camera_tween.kill()
	var old=offset;offset=field_center()-world*zoom;clamp_camera();var destination=offset
	if smooth and not autoplay and not verifying:
		offset=old;camera_tween=create_tween();camera_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		camera_tween.tween_method(func(v):offset=v;queue_redraw(),old,destination,0.18)
	else:queue_redraw()
func ensure_visible(u:Dictionary):
	var safe=play_rect().grow(-96)
	if not safe.has_point(screen_point(battle.pos(u))):camera_to(point(battle.pos(u)))

func set_mode(value:String):
	if busy or battle.phase!="blue" or battle.result!="":return
	mode=value;pending=Vector2i(-99,-99);refresh()
func refresh():
	header_title.text="FARLAND / %s · 속도 ×%s"%["첫 전투" if battle.stage_no==1 else "두 번째 전투",str(play_speed)]
	status.text=("전투 승리" if battle.result=="victory" else "전투 패배") if battle.result!="" else "%02d TURN  ·  %s"%[battle.round_no,"아군 차례" if battle.phase=="blue" else "적군 차례"]
	objective.text="남은 적  %d / %d"%[battle.living("red").size(),battle.data.units.filter(func(u):return u.team=="red").size()]
	for child in roster.get_children():roster.remove_child(child);child.queue_free()
	for u in battle.living("blue"):
		var id=int(u.id)
		var b=button("%d  %s  %d%s"%[id,u.name,u.hp," ✓" if u.waited or (u.moved and u.acted) else ""],func():select_hero(id),roster,id==selected)
		b.icon=portraits.get(int(u.characterId));b.expand_icon=true;b.custom_minimum_size=Vector2(148,48);b.add_theme_constant_override("icon_max_width",34)
	var u=battle.by_id(selected)
	if u.is_empty() or u.hp<=0:
		var party=battle.living("blue")
		if not party.is_empty():selected=party[0].id;u=party[0]
	if not u.is_empty():
		portrait.texture=portraits.get(int(u.characterId))
		details.text="%s  Lv.%d  ·  %s\nHP %d / %d   MP %d / %d   공격 %d  방어 %d"%[u.name,u.level,u.className,u.hp,u.max,int(u.get("mp",0)),int(u.get("max_mp",0)),battle.magic_rules.stat(u,"atk"),battle.magic_rules.stat(u,"defense")]
		hp_bar.max_value=u.max;hp_bar.value=u.hp
		logs.text=battle.magic_rules.state_name(u)+"  ·  "+("이동 완료" if u.moved else "이동 가능")+"  ·  "+("공격 완료" if u.acted else "공격 가능")
	move_button.disabled=busy or battle.result!="" or u.is_empty() or u.hp<=0 or u.moved
	magic_button.disabled=busy or battle.result!="" or u.is_empty() or u.hp<=0 or u.acted
	attack_button.disabled=busy or battle.result!="" or u.is_empty() or u.hp<=0 or u.acted
	wait_button.disabled=busy or battle.result!="" or u.is_empty() or u.hp<=0 or u.waited
	end_button.disabled=busy or battle.result!=""
	move_button.text="이동 V ●" if mode=="move" else "이동 V";attack_button.text="공격 A ●" if mode=="attack" else "공격 A"
	undo_button.disabled=busy or battle.phase!="blue" or battle.history.is_empty()
	movement_cache=battle.paths(u) if not u.is_empty() and u.hp>0 and not u.moved and not u.waited else {"costs":{},"previous":{}}
	journal_text.text="전투 기록 · 최신 순\n\n"+"\n".join(battle.log_lines)
	update_hint()
	target_panel.visible=battle.cells.has(pending) and not busy and battle.result==""
	if target_panel.visible:
		var t=battle.magic_anchor(pending,chosen_spell,u) if mode=="magic" and not chosen_spell.is_empty() else battle.unit_at(pending)
		if mode=="magic" and not chosen_spell.is_empty():
			target_label.text="%s · %s\n%s"%[chosen_spell.name,t.get("name","빈 칸"),"회복/피해 %d · Enter로 사용"%battle.spell_amount(u,t,chosen_spell) if not t.is_empty() and battle.can_cast(u,t,chosen_spell) else "MP · 대상 · 사거리를 확인하세요"]
			confirm_button.text="마법 확정 Enter";confirm_button.disabled=t.is_empty() or not battle.can_cast(u,t,chosen_spell)
		elif not t.is_empty() and t.team=="red":
			var forecast="기본 피해 %d (치명타·회피 별도)"%battle.damage(u,t)
			if u.acted:forecast="이번 턴의 공격을 이미 사용했습니다."
			elif not battle.can_attack(u,t):forecast="사거리·높이 조건을 확인하세요."
			target_label.text="%s  HP %d/%d\n%s"%[t.name,t.hp,t.max,forecast]
			confirm_button.text="공격 확정 Enter";confirm_button.disabled=u.acted or not battle.can_attack(u,t)
		else:
			target_label.text="이동 비용 %d / %d\nEnter 확정 · Esc 취소"%[movement_cache.costs.get(pending,0),u.mov*4]
			confirm_button.text="이동 확정 Enter";confirm_button.disabled=u.moved or not movement_cache.costs.has(pending)
	if battle.result=="" or busy or story.active:result_panel.hide()
	if battle.result!="" and not busy and not story.active and not result_panel.visible:
		for child in result_panel.get_children():result_panel.remove_child(child);child.queue_free()
		var v=VBoxContainer.new();v.add_theme_constant_override("separation",16);result_panel.add_child(v)
		var title=label_for(("첫 전투 승리" if battle.stage_no==1 else "두 번째 전투 승리") if battle.result=="victory" else "전투 패배",30);title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;v.add_child(title)
		var t=label_for("%d턴에 전투를 마쳤습니다."%battle.round_no,19);t.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;v.add_child(t)
		if battle.result=="victory":button("이야기 계속 · 두 번째 전투로" if battle.stage_no==1 else "전투 후 이야기",continue_story,v,true)
		button("현재 전투 다시",restart,v);button("전장 보기",func():result_panel.hide(),v);result_panel.show()
	for unit in battle.units:known_hp[unit.id]=unit.hp
	set_battle_ui(not story.active)
	queue_redraw()
func select_hero(id:int):
	if busy or battle.by_id(id).is_empty() or battle.by_id(id).hp<=0:return
	selected=id;mode="select" if not battle.by_id(id).moved else "attack";pending=Vector2i(-99,-99);focus_selected();refresh()
func point(p:Vector2i) -> Vector2:
	var c=world_cells.get(p,{"height":0})
	return Vector2((p.x-p.y)*32+active_map.originX,(p.x+p.y)*16+active_map.originY-c.height*8)
func screen_point(p:Vector2i) -> Vector2:return point(p)*zoom+offset
func diamond(p:Vector2i,color:Color,outline:bool=false):
	if collecting_overlays:collected_overlays.append({"cell":p,"color":color,"outline":outline});return
	var center=screen_point(p)
	var vertices=PackedVector2Array([center+Vector2(0,-16)*zoom,center+Vector2(32,0)*zoom,center+Vector2(0,16)*zoom,center+Vector2(-32,0)*zoom])
	if outline:vertices.append(vertices[0]);draw_polyline(vertices,color,2.0)
	else:draw_colored_polygon(vertices,color)
func text_center(text:String,p:Vector2,sz:int,color:Color):
	var width=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	draw_string(font,p-Vector2(width/2,0),text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,color)
func _draw():
	if map_texture==null:return
	var resting_offset=offset
	if effect_cloud.has("runtime"):offset+=Vector2(effect_cloud.runtime.get("shake",Vector2i.ZERO))*zoom
	# Extend the map-edge ground colour behind the full-screen battlefield.
	draw_rect(Rect2(Vector2.ZERO,size),Color("304532"))
	if terrain_entries.is_empty():
		draw_set_transform(offset,0,Vector2(zoom,zoom));draw_texture(map_texture,Vector2.ZERO);draw_set_transform(Vector2.ZERO)
	var u=battle.by_id(selected)
	collected_overlays.clear();collecting_overlays=true
	if grid and not story.active:
		for p in battle.cells:diamond(p,Color(0.7,0.9,0.9,0.18),true)
	if not story.active and not busy and battle.phase=="blue" and battle.result=="" and not u.is_empty() and u.hp>0 and not u.waited:
		if mode in ["select","move"] and not u.moved:
			for p in movement_cache.costs:diamond(p,Color(0.2,0.75,1,0.28));diamond(p,Color(0.4,0.85,1,0.45),true)
		if mode=="magic" and not chosen_spell.is_empty() and not u.acted:
			for c in battle.cells:
				var d=battle.distance(battle.pos(u),c)
				if int(chosen_spell.shape) in [3,4,5] or (d>=int(chosen_spell.minimum) and d<=int(chosen_spell.reach)):diamond(c,Color(.6,.4,1,.20))
			var center=pending if battle.cells.has(pending) else hover
			if battle.cells.has(center):
				for c in battle.magic_rules.affected_cells(u,center,chosen_spell,battle.pos(u)):diamond(c,Color(.4,1,.7,.35))
		if mode=="attack" and not u.acted:
			for c in battle.cells:
				var d=battle.distance(battle.pos(u),c)
				if d>=1 and d<=u.reach and (u.reach==1 or c.x==u.x or c.y==u.y):diamond(c,Color(1,0.3,0.22,0.32))
	if battle.cells.has(pending):diamond(pending,Color("ffe4a0"),true)
	collecting_overlays=false
	var ordered=scene_units if story.active else battle.units.filter(func(u):return u.hp>0 or animation_states.has(u.id) or display_hp.get(u.id,0)>0);ordered.sort_custom(func(a,b):return a.x+a.y<b.x+b.y)
	if terrain_entries.is_empty():
		for command in collected_overlays:diamond(command.cell,command.color,command.outline)
		for v in ordered:draw_actor(v)
	else:
		var entries:Array=terrain_entries.duplicate()
		for command in collected_overlays:entries.append({"depth":float(command.cell.x+command.cell.y),"x":float(command.cell.x),"phase":0.5,"overlay":command})
		for v in ordered:
			var depth=float(animation_depths.get(v.id,v.x+v.y))
			if story.active and v.has("screen_position"):depth=100000
			entries.append({"depth":depth,"x":float(v.x),"phase":1,"actor":v})
		entries.sort_custom(func(a,b):
			if not is_equal_approx(a.depth,b.depth):return a.depth<b.depth
			if not is_equal_approx(a.x,b.x):return a.x<b.x
			return a.phase<b.phase)
		for entry in entries:
			if entry.has("actor"):draw_actor(entry.actor)
			elif entry.has("overlay"):diamond(entry.overlay.cell,entry.overlay.color,entry.overlay.outline)
			else:
				var rect:Rect2=entry.rect;rect.position=rect.position*zoom+offset;rect.size*=zoom
				if rect.intersects(play_rect()):draw_texture_rect_region(entry.texture,rect,entry.source)
	draw_particle_cloud();draw_projectile()

	if not story.active and not busy and mode in ["select","move"] and not u.is_empty():
		var destination=pending if movement_cache.costs.has(pending) else hover
		if movement_cache.costs.has(destination):
			var path=PackedVector2Array();var p:Vector2i=destination;path.append(screen_point(p))
			while movement_cache.previous.has(p):p=movement_cache.previous[p];path.append(screen_point(p))
			if path.size()>1:draw_polyline(path,Color("ffe3a0"),3,true)
			diamond(destination,Color("ffe3a0"),true)

	offset=resting_offset

func ground_hit(mouse:Vector2) -> Vector2i:
	var best=Vector2i(-99,-99);var nearest=1.0
	for p in battle.cells:
		if battle.cells[p].terrain==0:continue
		var d=(mouse-screen_point(p))/zoom;var distance=abs(d.x)/32+abs(d.y)/16
		if distance<nearest:nearest=distance;best=p
	return best
func hit(mouse:Vector2) -> Vector2i:
	# The explicit Move tool must reach tiles hidden beneath unit artwork.
	var ground=ground_hit(mouse)
	if mode=="move" and battle.cells.has(ground):return ground
	var ordered=battle.living();ordered.sort_custom(func(a,b):return a.x+a.y>b.x+b.y)
	for u in ordered:
		if mode=="attack" and u.team!="red":continue
		var p=screen_point(battle.pos(u));var frame=visual_frame(u)
		if frame.is_empty():continue
		var tex:Texture2D=frame.texture;var off:Vector2=frame.offset
		if int(u.direction) in [1,3]:off.x=-off.x-tex.get_width()
		if Rect2(p+off*zoom,tex.get_size()*zoom).grow(6).has_point(mouse):return battle.pos(u)

	return ground

func zoom_at(factor:float,p:Vector2):
	if camera_tween and camera_tween.is_valid():camera_tween.kill()
	var old=zoom;zoom=clampf(zoom*factor,0.45,2.4);offset=p-(p-offset)*zoom/old;clamp_camera();queue_redraw()

func _input(event):
	# Release outside the board must also end a drag or a pinch.
	if event is InputEventMouseButton and not event.pressed and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:call_deferred("release_pointer")
	elif event is InputEventScreenTouch and not event.pressed:call_deferred("release_touch",event.index)
func release_pointer():pointer_down=false
func release_touch(index:int):touch_points.erase(index)
func _unhandled_input(event):
	if story.active:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:advance_dialogue()
			elif event.keycode==KEY_O and (event.meta_pressed or event.ctrl_pressed):load_action()
		return
	if autoplay or turn_dialog.visible or restart_dialog.visible:return
	if event is InputEventMouseButton:
		if event.device==-1:return
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and event.pressed:zoom_at(1.1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1/1.1,event.position)
		elif event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE]:
			if event.pressed:pointer_down=true;pointer_start=event.position;pointer_last=event.position;pointer_dragged=event.button_index==MOUSE_BUTTON_MIDDLE
			else:
				if pointer_down and not pointer_dragged:
					if event.button_index==MOUSE_BUTTON_LEFT:cell_click(hit(event.position))
					elif event.button_index==MOUSE_BUTTON_RIGHT:cancel_action()
				pointer_down=false
	elif event is InputEventMouseMotion:
		if pointer_down:
			if event.position.distance_to(pointer_start)>8:pointer_dragged=true
			if pointer_dragged:
				if camera_tween and camera_tween.is_valid():camera_tween.kill()
				offset+=event.relative;clamp_camera();queue_redraw()
		else:hover=hit(event.position);update_hint();queue_redraw()
	elif event is InputEventPanGesture:
		offset-=event.delta*24;clamp_camera();queue_redraw()
	elif event is InputEventMagnifyGesture:zoom_at(event.factor,event.position)
	elif event is InputEventKey and event.pressed:
		var command=event.meta_pressed or event.ctrl_pressed
		if command:
			match event.keycode:
				KEY_S:if not event.echo:save_action()
				KEY_O:if not event.echo:load_action()
				KEY_Z:if not event.echo:undo_action()
				KEY_F:if event.ctrl_pressed and event.meta_pressed and not event.echo:toggle_fullscreen()
			return
		if event.keycode in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:
			offset+={KEY_UP:Vector2(0,36),KEY_DOWN:Vector2(0,-36),KEY_LEFT:Vector2(36,0),KEY_RIGHT:Vector2(-36,0)}[event.keycode];clamp_camera();queue_redraw();return
		if event.echo:return
		match event.keycode:
			KEY_1,KEY_2,KEY_3,KEY_4:select_hero(event.keycode-KEY_0)
			KEY_TAB:cycle_hero(-1 if event.shift_pressed else 1)
			KEY_V:set_mode("move")
			KEY_A:set_mode("attack")
			KEY_S:open_magic_menu()
			KEY_W:wait_selected()
			KEY_R:rotate_selected()
			KEY_T:cycle_speed()
			KEY_SPACE:request_end_turn()
			KEY_F:focus_selected()
			KEY_M:fit_map()
			KEY_G:grid=not grid;queue_redraw()
			KEY_L:toggle_journal()
			KEY_F1,KEY_SLASH:toggle_help()
			KEY_EQUAL,KEY_PLUS:zoom_at(1.15,field_center())
			KEY_MINUS:zoom_at(1/1.15,field_center())
			KEY_ESCAPE:cancel_action()
			KEY_ENTER,KEY_KP_ENTER:confirm_pending()

func fit_map():
	if camera_tween and camera_tween.is_valid():camera_tween.kill()
	zoom=minf(size.x/map_texture.get_width(),play_rect().size.y/map_texture.get_height());offset=play_rect().get_center()-map_texture.get_size()*zoom/2;queue_redraw()

func focus_party():
	var party=battle.living("blue");var sum=Vector2.ZERO
	if party.is_empty():return
	for u in party:sum+=point(battle.pos(u))
	camera_to(sum/party.size(),false)

func focus_selected():
	var u=battle.by_id(selected)
	if not u.is_empty():camera_to(point(battle.pos(u)))

func cell_click(p:Vector2i):
	if busy or battle.phase!="blue" or battle.result!="" or not battle.cells.has(p):return
	var target=battle.unit_at(p)
	if mode=="magic" and not chosen_spell.is_empty():
		pending=p;refresh();return
	if not target.is_empty() and target.team=="blue":select_hero(target.id);return
	var u=battle.by_id(selected)
	if u.is_empty() or u.hp<=0:return
	if int(u.state)==7:notice("매혹 상태에서는 자동 행동합니다.");return
	if not target.is_empty() and target.team=="red":mode="attack";pending=p
	elif not u.moved and movement_cache.costs.has(p):mode="move";pending=p
	else:pending=Vector2i(-99,-99);notice("이동할 수 없는 칸입니다.")
	refresh()
func confirm_pending():
	if busy or battle.phase!="blue" or battle.result!="" or not battle.cells.has(pending):return
	var u=battle.by_id(selected);var p=pending;var target=battle.magic_anchor(p,chosen_spell,u) if mode=="magic" and not chosen_spell.is_empty() else battle.unit_at(p)
	pending=Vector2i(-99,-99)
	if mode=="magic" and not chosen_spell.is_empty():
		if not target.is_empty() and battle.can_cast(u,target,chosen_spell):
			for affected in battle.magic_targets(u,target,chosen_spell):await show_tt_encounter(u,affected)
			if battle.cast_magic(u,target,chosen_spell):await animate_magic(u,target,chosen_spell)
		else:notice("MP · 대상의 진영 · 사거리를 확인하세요.")
	elif not target.is_empty() and target.team=="red":
		if battle.can_attack(u,target) and not u.acted:await show_tt_encounter(u,target)
		prepare_projectile_heights()
		if battle.attack(u,target):await animate_attack(target,u)
		else:notice("사거리 또는 공격 완료 상태를 확인하세요.")
	else:
		var start=screen_point(battle.pos(u));var path=battle.move(u,p)
		if not path.is_empty():await animate_move(u,start,path)
		if not u.acted:mode="attack"
	refresh()
func animate_move(u:Dictionary,start:Vector2,path:Array):
	busy=true;animation_positions[u.id]=(start-offset)/zoom;refresh();ensure_visible(u)
	var current=animation_positions[u.id]
	var previous_depth=float(path[0].x+path[0].y)
	for d in battle.DIRS:
		var candidate:Vector2i=path[0]+d
		if point(candidate).distance_squared_to(current)<0.1:previous_depth=float(candidate.x+candidate.y);break
	for cell in path:
		var destination=point(cell)
		var direction=battle.face(battle.pos(u)-Vector2i(1,0),battle.pos(u))
		var delta=destination-current
		if absf(delta.x)>1:direction=(1 if delta.x>0 else 0) if delta.y>=0 else (3 if delta.x>0 else 2)
		animation_states[u.id]={"action":"run","time":Time.get_ticks_msec()/1000.0,"direction":direction,"speed":play_speed}
		var tween=create_tween();var from=current;var from_depth=previous_depth;var to_depth=float(cell.x+cell.y)
		tween.tween_method(func(t):animation_positions[u.id]=from.lerp(destination,t);animation_depths[u.id]=lerpf(from_depth,to_depth,t);queue_redraw(),0.0,1.0,0.025 if autoplay or verifying else 0.32/play_speed)
		await tween.finished;current=destination;previous_depth=float(cell.x+cell.y)
	animation_states.erase(u.id);animation_positions.erase(u.id);animation_depths.erase(u.id);busy=false;queue_redraw()

func animate_attack(target:Dictionary,attacker:Dictionary={}):
	if attacker.is_empty():attacker=battle.by_id(selected)
	busy=true
	if int(attacker.reach)>1 and not battle.last_projectile.is_empty():
		if int(battle.last_projectile.hit_actor)!=0:target=battle.by_id(int(battle.last_projectile.hit_actor))
		else:
			animation_states[attacker.id]={"action":"attack","time":Time.get_ticks_msec()/1000.0,"direction":attacker.direction,"speed":play_speed}
			await get_tree().create_timer(animation_library.event_time(attacker.classId,"attack",attacker.direction)/play_speed).timeout
			await fly_projectile(attacker,target);animation_states.erase(attacker.id);battle.flush_experience();busy=false;refresh();return
	var before=int(known_hp.get(target.id,target.hp));display_hp[target.id]=before
	var duration=animation_library.duration(attacker.classId,"attack",attacker.direction)
	var impact=animation_library.event_time(attacker.classId,"attack",attacker.direction)
	animation_states[attacker.id]={"action":"attack","time":Time.get_ticks_msec()/1000.0,"direction":attacker.direction,"speed":play_speed}
	ensure_visible(attacker);refresh()
	await get_tree().create_timer(0.025 if autoplay or verifying else maxf(0.001,impact)/play_speed).timeout
	if int(attacker.reach)>1:await fly_projectile(attacker,target)
	display_hp.erase(target.id);flash_id=target.id
	animation_states[target.id]={"action":"dead" if target.hp<=0 else "hurt","time":Time.get_ticks_msec()/1000.0,"direction":target.direction,"speed":play_speed}
	var amount=before-int(target.hp);var damage_label=label_for("빗나감" if amount==0 else "−%d"%amount,28)
	damage_label.add_theme_color_override("font_color",Color("ffd980") if target.team=="red" else Color("ff9b83"));damage_label.add_theme_constant_override("outline_size",5);damage_label.add_theme_color_override("font_outline_color",Color("132630"))
	damage_label.position=screen_point(battle.pos(target))-Vector2(24,88*zoom);damage_label.mouse_filter=Control.MOUSE_FILTER_IGNORE;ui_root.add_child(damage_label);ui_root.move_child(damage_label,0)
	var effect=create_tween();effect.set_parallel(true);effect.tween_property(damage_label,"position:y",damage_label.position.y-36,0.8);effect.tween_property(damage_label,"modulate:a",0.0,0.8);effect.chain().tween_callback(damage_label.queue_free)
	await get_tree().create_timer(0.04 if autoplay or verifying else maxf(0.001,duration-impact)/play_speed).timeout
	animation_states.erase(attacker.id)
	var reaction=animation_library.duration(target.classId,"dead" if target.hp<=0 else "hurt",target.direction)
	var remaining=reaction-(duration-impact)
	if remaining>0:await get_tree().create_timer(remaining/play_speed).timeout
	animation_states.erase(target.id);flash_id=-1;battle.flush_experience();busy=false;refresh()

func enemy_turn():
	if busy or battle.result!="" or battle.phase!="blue":return
	busy=true;pending=Vector2i(-99,-99);battle.begin_enemy();refresh()
	# Original STAGE record order, not agility initiative.
	for u in battle.living("red"):
		if battle.result!="":break
		await perform_ai_action(u)
	battle.begin_player()
	for charmed in battle.living("blue"):
		if int(charmed.state)==7:await perform_ai_action(charmed)
	busy=false;refresh();focus_selected();notice("아군 차례입니다. Tab으로 행동할 아군을 선택하세요.")
func restart():
	if busy:return
	battle.use_stage(battle.stage_no);set_scene_map(battle.stage_no);selected=1;pending=Vector2i(-99,-99);mode="select";zoom=1.45;result_panel.hide();menu_panel.hide();journal_panel.hide();focus_party();refresh()
func verify_play():
	verifying=true;battle.save_path="user://mac-play-verification.json"
	var directory=proof_directory()
	await get_tree().process_frame
	refresh();focus_party();await get_tree().process_frame;RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png(directory+"/native-start.png")
	var replay=JSON.parse_string(FileAccess.get_file_as_string("res://victory-replay.json"))
	var mouse_actions=0;var keyboard_actions=0
	for turn in range(1,int(replay.round)+1):
		for action in replay.actions:
			if int(action[0])!=turn:continue
			var id=int(action[1]);var u=battle.by_id(id)
			if u.hp<=0:push_error("Replay dead unit");get_tree().quit(2);return
			key_input(KEY_0+id);keyboard_actions+=1
			match action[2]:
				"move","attack":
					var cell=Vector2i(action[3],action[4]) if action[2]=="move" else battle.pos(battle.by_id(int(action[3])))
					key_input(KEY_V if action[2]=="move" else KEY_A)
					camera_to((point(battle.pos(u))+point(cell))/2,false)
					await get_tree().process_frame
					mouse_input(ui_cell_point(cell));mouse_actions+=1
					if pending!=cell:
						print("MISSED: ",action," selected=",selected," point=",ui_cell_point(cell)," hit=",hit(ui_cell_point(cell))," inrange=",movement_cache.costs.has(cell)," pending=",pending," acted=",u.acted," moved=",u.moved," phase=",battle.phase)
						await get_tree().process_frame;RenderingServer.force_draw(false);get_viewport().get_texture().get_image().save_png(directory+"/click-missed.png")
						push_error("Replay click missed "+str(action));get_tree().quit(2);return
					if action[2]=="attack" and not FileAccess.file_exists(directory+"/mac-attack-preview.png"):
						await get_tree().process_frame;RenderingServer.force_draw(false)
						get_viewport().get_texture().get_image().save_png(directory+"/mac-attack-preview.png")
					key_input(KEY_ENTER);keyboard_actions+=2;await wait_idle()
					if (action[2]=="move" and battle.pos(u)!=cell) or (action[2]=="attack" and not u.acted):push_error("UI action did not commit "+str(action));get_tree().quit(2);return
				"face":
					for i in range(4):
						if u.direction==int(action[3]):break
						key_input(KEY_R);keyboard_actions+=1
			refresh()
		if battle.result!="":break
		key_input(KEY_SPACE);keyboard_actions+=1
		await get_tree().process_frame
		if turn_dialog.visible:turn_dialog.get_ok_button().pressed.emit()
		await wait_idle()
		if battle.round_no!=turn+1 and battle.result=="":push_error("Turn did not advance");get_tree().quit(2);return
		print("PLAYED_UI_TURN ",battle.round_no)
	print("UI_REPLAY_ACTIONS_FINISHED result=",battle.result);refresh();focus_selected();await get_tree().create_timer(0.85).timeout;await get_tree().process_frame;RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png(directory+"/native-finish.png")
	var f=FileAccess.open(directory+"/native-result.json",FileAccess.WRITE);f.store_string(JSON.stringify(battle.snapshot(),"  "))
	print("MAC_NATIVE_UI_PLAY_RESULT ",battle.result," ROUND ",battle.round_no," MOUSE_ACTIONS ",mouse_actions," KEYBOARD_ACTIONS ",keyboard_actions)
	if "--verify-and-quit" in OS.get_cmdline_user_args():get_tree().quit(0 if battle.result=="victory" else 2)

func update_hint():
	if hint_label==null:return
	if story.active and story_caption:
		story_caption.text=("첫 전투" if story.chapter==1 else "두 번째 전투")+(" 전" if story.part=="begin" else " 후")+(" · "+notice_text if Time.get_ticks_msec()<notice_until else "")
	var text="1–4 선택 · Tab 다음 아군 · Enter 확정 · 우클릭 취소"
	if battle.result!="":text="전투가 끝났습니다. 전장을 둘러보거나 다시 시작할 수 있습니다."
	elif Time.get_ticks_msec()<notice_until:text=notice_text
	elif busy:text="적군 행동 중…" if battle.phase=="red" else "행동 중…"
	elif battle.cells.has(pending):text="Enter 확정 · Esc / 우클릭 취소"
	elif movement_cache.get("costs",{}).has(hover) and mode=="move":text="이동 비용 %d / %d · 클릭해서 경로 확인"%[movement_cache.costs[hover],battle.by_id(selected).mov*4]
	else:
		var target=battle.unit_at(hover);var u=battle.by_id(selected)
		if not target.is_empty() and target.team=="red" and not u.is_empty():text="%s HP%d/%d · 예상 피해 %d · %s"%[target.name,target.hp,target.max,battle.damage(u,target),"공격 가능" if battle.can_attack(u,target) and not u.acted else "공격 불가"]
	hint_label.text=text
func notice(text:String):notice_text=text;notice_until=Time.get_ticks_msec()+3000;update_hint()
func _process(delta:float):
	if screen_ready:battle.defer_experience=true
	if screen_ready and not story.active and effect_cloud.is_empty():battle.original_random(0) # 426292 idle/frame pump
	update_quake_view()
	if effect_cloud.has("init") and int(effect_cloud.init.spell)==12 and (Time.get_ticks_msec()/1000.0-float(effect_cloud.time))*play_speed>=4:battle.original_random(0) # Blizzard phase-one pump
	if effect_cloud.has("runtime"):
		var ms=int((Time.get_ticks_msec()/1000.0-float(effect_cloud.time))*1000*play_speed)
		effect_callbacks.update(battle,effect_cloud.runtime,ms,animation_library,int(effect_cloud.classId))
	if story.active and scene_camera.active:
		var center=(play_rect().get_center()-offset)/zoom
		var half=play_rect().size/(2*zoom)
		var low=Vector2(minf(half.x,map_texture.get_width()/2.0),minf(half.y,map_texture.get_height()/2.0))
		var high=Vector2(maxf(low.x,map_texture.get_width()-half.x),maxf(low.y,map_texture.get_height()-half.y))
		center=scene_camera.advance(center,delta,Rect2(low,high-low));offset=play_rect().get_center()-center*zoom

	if screen_ready:update_hint();queue_redraw()
func cancel_action():
	if result_panel.visible:result_panel.hide();return
	if help_panel.visible:help_panel.hide();return
	if menu_panel.visible:menu_panel.hide();return
	if journal_panel.visible:journal_panel.hide();return
	pending=Vector2i(-99,-99);mode="select";refresh()
func cycle_hero(direction:int):
	if busy:return
	var party=battle.living("blue").filter(func(u):return not u.waited and (not u.moved or not u.acted))
	if party.is_empty():notice("행동할 아군이 없습니다. Space로 턴을 종료하세요.");return
	var index=party.find(battle.by_id(selected))
	if index<0:index=0 if direction<0 else -1
	select_hero(party[posmod(index+direction,party.size())].id)
func wait_selected():
	var u=battle.by_id(selected)
	if busy or battle.result!="" or battle.phase!="blue" or u.is_empty() or u.hp<=0:return
	battle.wait_unit(u);pending=Vector2i(-99,-99);refresh();cycle_hero(1)
func rotate_selected():
	var u=battle.by_id(selected)
	if busy or battle.phase!="blue" or u.is_empty() or u.hp<=0 or u.waited:return
	battle.checkpoint();u.direction={0:2,2:3,3:1,1:0}[int(u.direction)];refresh()
func undo_action():
	if busy:return
	if battle.undo():pending=Vector2i(-99,-99);refresh();focus_selected();notice("직전 행동을 되돌렸습니다.")
	else:notice("되돌릴 행동이 없습니다.")
func save_action():
	if story.active:notice("이벤트가 끝난 뒤 저장할 수 있습니다.");return
	if busy:notice("행동이 끝난 뒤 저장할 수 있습니다.");return
	notice("저장했습니다. ⌘O로 불러올 수 있습니다." if battle.save_game() else "현재는 저장할 수 없습니다.");refresh()
func load_action():
	if busy:return
	if battle.load_game():story_token+=1;story.active=false;story_running=false;story_panel.hide();story_caption.hide();scene_units.clear();animation_states.clear();set_scene_map(battle.stage_no);pending=Vector2i(-99,-99);menu_panel.hide();refresh();focus_selected();notice("저장한 전투를 불러왔습니다.")
	else:notice("불러올 저장 파일이 없습니다.")
func toggle_journal():journal_panel.visible=not journal_panel.visible;menu_panel.hide()
func toggle_help():help_panel.visible=not help_panel.visible;menu_panel.hide()
func toggle_fullscreen():
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
	menu_panel.hide()
func request_restart():
	if not busy:menu_panel.hide();restart_dialog.popup_centered(Vector2i(420,180))
func request_end_turn():
	if busy or battle.phase!="blue" or battle.result!="" or turn_dialog.visible:return
	var available=battle.living("blue").filter(func(u):return not u.waited and (not u.moved or not u.acted))
	if available.is_empty():enemy_turn();return
	turn_dialog.dialog_text="%s의 행동이 남아 있습니다.\n이대로 적군 차례로 넘어갈까요?"%", ".join(available.map(func(u):return u.name))
	turn_dialog.popup_centered(Vector2i(460,190))
func proof_directory() -> String:
	var directory="user://proof-mac"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--proof-dir="):directory=arg.trim_prefix("--proof-dir=")
	DirAccess.make_dir_recursive_absolute(directory)
	return directory
func key_input(code:int,command:bool=false,shift:bool=false):
	var event=InputEventKey.new();event.keycode=code;event.physical_keycode=code;event.pressed=true;event.meta_pressed=command;event.shift_pressed=shift
	get_viewport().push_input(event,true)
	event=event.duplicate();event.pressed=false;get_viewport().push_input(event,true)
func mouse_input(p:Vector2,button_index:int=MOUSE_BUTTON_LEFT):
	var event=InputEventMouseButton.new();event.position=p;event.global_position=p;event.button_index=button_index;event.pressed=true
	get_viewport().push_input(event,true)
	event=event.duplicate();event.pressed=false;get_viewport().push_input(event,true)
func ui_cell_point(cell:Vector2i) -> Vector2:
	var p=screen_point(cell)
	for d in [Vector2(0,10),Vector2(0,0),Vector2(12,0),Vector2(-12,0),Vector2(0,-10)]:
		var candidate=p+d*zoom
		if hit(candidate)==cell and play_rect().has_point(candidate) and not roster.get_global_rect().has_point(candidate) and (not journal_panel.visible or not journal_panel.get_global_rect().has_point(candidate)):return candidate
	return p+Vector2(0,10)*zoom
func wait_idle():
	var elapsed=0
	while busy:
		await get_tree().process_frame;elapsed+=1
		if elapsed>1200:push_error("Action wait timed out");get_tree().quit(2);return
	await get_tree().process_frame
func verify_mac():
	var directory=proof_directory();verifying=true
	await get_tree().process_frame
	for window_size in [Vector2i(1100,700),Vector2i(1280,800),Vector2i(1440,900),Vector2i(1512,850)]:
		get_window().size=window_size
		for i in range(4):await get_tree().process_frame
		layout_ui();focus_party();refresh();await get_tree().process_frame;RenderingServer.force_draw(false)
		for control in [top,roster,hero_card,action_bar,target_panel,menu_panel,help_panel]:
			assert(control.position.x>=0 and control.position.y>=0)
			assert(control.position.x+control.size.x<=size.x+1 and control.position.y+control.size.y<=size.y+1,"Mac HUD outside window")
		get_viewport().get_texture().get_image().save_png(directory+"/mac-%dx%d.png"%[window_size.x,window_size.y])
	get_window().size=Vector2i(1280,800)
	for i in range(4):await get_tree().process_frame
	layout_ui();focus_party();refresh()
	key_input(KEY_2);assert(selected==2)
	key_input(KEY_TAB);assert(selected==3)
	key_input(KEY_TAB,false,true);assert(selected==2)
	key_input(KEY_1);key_input(KEY_V)
	var destination=Vector2i(29,19);camera_to((point(battle.pos(battle.by_id(1)))+point(destination))/2,false)
	mouse_input(ui_cell_point(destination));await get_tree().process_frame
	assert(pending==destination and not battle.by_id(1).moved,"Mouse must preview before committing")
	await get_tree().process_frame;RenderingServer.force_draw(false);get_viewport().get_texture().get_image().save_png(directory+"/mac-route-preview.png")
	mouse_input(ui_cell_point(destination),MOUSE_BUTTON_RIGHT);assert(not battle.cells.has(pending))
	mouse_input(ui_cell_point(destination));key_input(KEY_ENTER);await wait_idle();assert(battle.by_id(1).moved)
	key_input(KEY_Z,true);assert(not battle.by_id(1).moved and battle.pos(battle.by_id(1))==Vector2i(31,20))
	mouse_input(move_button.get_global_rect().get_center());assert(mode=="move")
	camera_to((point(battle.pos(battle.by_id(1)))+point(destination))/2,false)
	mouse_input(ui_cell_point(destination));await get_tree().process_frame
	mouse_input(confirm_button.get_global_rect().get_center());await wait_idle();assert(battle.by_id(1).moved)
	key_input(KEY_Z,true);assert(not battle.by_id(1).moved)
	var facing=battle.by_id(1).direction;key_input(KEY_R);assert(battle.by_id(1).direction!=facing)
	key_input(KEY_S,true);assert(FileAccess.file_exists(battle.save_path))
	key_input(KEY_R);key_input(KEY_O,true);assert(battle.by_id(1).direction!=facing)
	key_input(KEY_L);assert(journal_panel.visible);key_input(KEY_ESCAPE);assert(not journal_panel.visible)
	key_input(KEY_F1);assert(help_panel.visible);key_input(KEY_ESCAPE);assert(not help_panel.visible)
	key_input(KEY_SPACE);await get_tree().process_frame;assert(turn_dialog.visible and battle.phase=="blue")
	turn_dialog.get_cancel_button().pressed.emit();await get_tree().process_frame;assert(battle.phase=="blue")
	var before=offset;key_input(KEY_LEFT);assert(offset!=before)
	var magnification=zoom;key_input(KEY_EQUAL);assert(zoom>magnification)
	restart();request_restart();assert(restart_dialog.visible);restart_dialog.get_cancel_button().pressed.emit();assert(battle.round_no==1)
	print("MAC_UI_PASS: 4 window sizes; mouse preview/cancel/confirm; 1-3/Tab; CmdS/O/Z; R; help/log; turn/restart safeguards; camera")
	get_tree().quit()
func set_scene_map(number:int):
	if not map_cache.has(number):map_cache[number]=JSON.parse_string(FileAccess.get_file_as_string("res://stages/stage%02d.json"%number))
	active_map=map_cache[number].map;world_cells.clear();terrain_entries.clear()
	var metadata_path="res://terrain/%d.json"%number
	if FileAccess.file_exists(metadata_path):
		var info:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(metadata_path));var sheets:Array=[]
		for file in info.sheets:sheets.append(load("res://terrain/"+str(file)))
		for cell in active_map.cells:
			for part in cell.layers:
				var base=Vector2((cell.x-cell.y)*32+active_map.originX,(cell.x+cell.y)*16+active_map.originY)
				terrain_entries.append({"depth":float(cell.x+cell.y),"x":float(cell.x),"phase":0 if int(part[1])==0 else 2,"texture":sheets[int(part[0])],"source":Rect2(part[2],part[3],part[4]-part[2],part[5]-part[3]),"rect":Rect2(base+Vector2(part[6],part[7]),Vector2(part[4]-part[2],part[5]-part[3]))})
	for cell in active_map.cells:world_cells[Vector2i(cell.x,cell.y)]=cell
	map_texture=load("res://map.png" if number==1 else "res://stages/map%02d.png"%number)
	if screen_ready:clamp_camera();queue_redraw()
func visual_direction(u:Dictionary) -> int:return int(animation_states.get(u.id,{}).get("direction",u.direction))
func visual_frame(u:Dictionary) -> Dictionary:
	var state:Dictionary=animation_states.get(u.id,{})
	var now=Time.get_ticks_msec()/1000.0
	var elapsed=(now-float(state.get("time",0)))*float(state.get("speed",1))
	if state.get("loop",false):elapsed=fmod(elapsed,animation_library.duration(u.classId,state.get("action","idle"),visual_direction(u)))
	return animation_library.sample(u.classId,state.get("action","idle"),visual_direction(u),elapsed)
func cycle_speed():
	play_speed=2.0 if play_speed==1 else (3.0 if play_speed==2 else 1.0);refresh();notice("전투 속도 ×%s"%str(play_speed))
func build_story_ui():
	story_caption=label_for("",22);story_caption.add_theme_constant_override("outline_size",5);story_caption.add_theme_color_override("font_outline_color",Color("071820"));story_caption.mouse_filter=Control.MOUSE_FILTER_IGNORE;ui_root.add_child(story_caption);story_caption.hide()
	story_panel=panel();story_panel.add_theme_stylebox_override("panel",style("10232bf5","a09b72",18))
	var row=HBoxContainer.new();row.add_theme_constant_override("separation",20);story_panel.add_child(row)
	story_portrait=TextureRect.new();story_portrait.custom_minimum_size=Vector2(150,145);story_portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;story_portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;row.add_child(story_portrait)
	var box=VBoxContainer.new();box.size_flags_horizontal=Control.SIZE_EXPAND_FILL;box.add_theme_constant_override("separation",8);row.add_child(box)
	story_name=label_for("",23);story_name.modulate=Color("f4dba1");box.add_child(story_name)
	story_text=RichTextLabel.new();story_text.custom_minimum_size=Vector2(0,108);story_text.size_flags_vertical=Control.SIZE_EXPAND_FILL;story_text.bbcode_enabled=false;story_text.add_theme_font_size_override("normal_font_size",21);story_text.scroll_active=true;box.add_child(story_text)
	var actions=VBoxContainer.new();actions.add_theme_constant_override("separation",10);row.add_child(actions)
	story_next=button("다음 대사 Enter",advance_dialogue,actions,true)
	button("이벤트 건너뛰기",skip_story,actions)
	button("저장 불러오기 ⌘O",load_action,actions)
	story_panel.hide()
func set_battle_ui(visible:bool):
	for control in [top,roster,hero_card,action_bar,hint_label]:
		if control:control.visible=visible
	if not visible:
		for control in [target_panel,menu_panel,journal_panel,help_panel,result_panel]:
			if control:control.hide()
func start_new_game():
	if busy:return
	carried_party=[];battle.use_stage(1);selected=1;animation_states.clear();display_hp.clear();start_story(1,"begin")
func start_story(chapter:int,part:String):
	notice_until=0;story_token+=1;story.begin(chapter,part);scene_units=[];story_page=0;story_running=false;pending=Vector2i(-99,-99);set_battle_ui(false);story_caption.show();story_panel.hide()
	story_caption.text=("첫 전투" if chapter==1 else "두 번째 전투")+(" 전" if part=="begin" else " 후")
	process_story_nodes()
func continue_story():
	if busy or battle.result!="victory":return
	carried_party=battle.living("blue").duplicate(true)
	# Keep growth/experience of fallen allies too; story cast is staged separately.
	carried_party=battle.units.filter(func(u):return u.team=="blue").duplicate(true)
	start_story(battle.stage_no,"complete")
func advance_dialogue():
	if not story.active or story_running:return
	if story_text.visible_characters>=0:
		story_text.visible_characters=-1;return
	story_panel.hide();process_story_nodes()
func skip_story():
	if not story.active:return
	story.skipping=true;scene_camera.active=false;loop_sound=false;story_audio.stop();story_sfx.stop()
	if not story_running:story_panel.hide();process_story_nodes()
func process_story_nodes():
	if story_running:return
	story_running=true
	var token=story_token
	while story.active and token==story_token:
		var node=story.next()
		match node.type:
			"map":
				scene_generation+=1;scene_walks.clear();animation_positions.clear();animation_depths.clear();scene_camera.active=false;set_scene_map(int(node.value));scene_units=[];animation_states.clear();zoom=1.15
			"placement":
				scene_generation+=1;scene_walks.clear();animation_positions.clear();animation_depths.clear();scene_camera.active=false
				if placements.has(str(int(node.value))):scene_units=placements[str(int(node.value))].duplicate(true);animation_states.clear();focus_scene()
			"face":
				var actor=scene_actor(int(node.actor))
				if not actor.is_empty():actor.direction=posmod(int(node.direction)-1,4)
			"spawn":
				if prop_classes.has(str(node.asset).to_lower()):
					var id=int(node.actor)
					var old_actor=scene_actor(id)
					if not old_actor.is_empty():
						scene_units.erase(old_actor);scene_walks.erase(old_actor.id);animation_states.erase(old_actor.id);animation_positions.erase(old_actor.id)
					scene_units.append({"id":10000+id,"characterId":id,"classId":int(prop_classes[str(node.asset).to_lower()]),"x":int(node.x),"y":int(node.y),"direction":0,"name":"","hp":1,"max":1,"team":"blue","prop":true})
			"graphic":
				var actor=scene_actor(int(node.actor))
				if not actor.is_empty():
					if not actor.has("baseClass"):actor.baseClass=actor.classId
					var asset="char_%02d%s"%[int(actor.baseClass),str(node.suffix).to_lower()]
					if prop_classes.has(asset):actor.classId=int(prop_classes[asset]);animation_states.erase(actor.id)
			"screen_position":
				var actor=scene_actor(int(node.actor))
				if not actor.is_empty():actor.screen_position=[int(node.x),int(node.y)]
			"position":
				var actor=scene_actor(int(node.actor))
				if not actor.is_empty():actor.x=int(node.x);actor.y=int(node.y);actor.erase("screen_position");scene_walks.erase(actor.id);animation_positions.erase(actor.id)
			"camera_cell":
				scene_camera.active=false;camera_to(point(Vector2i(node.x,node.y)),false)
			"camera_actor":
				var actor=scene_actor(int(node.actor))
				if not actor.is_empty():scene_camera.active=false;camera_to(point(battle.pos(actor)),false)
			"camera_pan":
				scene_camera.configure(int(node.dx),int(node.dy),point(Vector2i(node.x,node.y)),int(node.x)!=0 or int(node.y)!=0,int(node.interval))
			"camera_wait":
				while scene_camera.active and token==story_token and not story.skipping:await get_tree().process_frame
			"sound":
				play_story_sound(str(node.name))
			"delay":
				if not story.skipping:await get_tree().create_timer(float(node.ms)/1000.0).timeout
			"pose":
				var actor=scene_actor(int(node.actor))
				if not actor.is_empty():
					scene_walks.erase(actor.id);animation_positions.erase(actor.id)
					animation_states[actor.id]={"action":str(node.animation).trim_prefix("*"),"loop":str(node.animation).begins_with("*"),"time":Time.get_ticks_msec()/1000.0,"direction":actor.direction,"speed":1.0}
			"show","hide":
				var actor=scene_actor(int(node.actor))
				if not actor.is_empty():
					if node.type=="hide":actor.hidden=true
					if node.type=="show" and not story.skipping:
						while scene_walks.has(actor.id) and token==story_token and not story.skipping:await get_tree().process_frame
					if node.type=="show" and animation_states.has(actor.id) and not story.skipping:
						var st:Dictionary=animation_states[actor.id]
						var remaining=animation_library.duration(actor.classId,st.action,actor.direction)-(Time.get_ticks_msec()/1000.0-float(st.time))
						if remaining>0 and not st.get("loop",false):await get_tree().create_timer(remaining).timeout
			"walk":walk_scene_actor(node)
			"dialogue":
				if story.skipping:continue
				story_page+=1;story_name.text=node.name;story_portrait.texture=portraits.get(int(node.speaker))
				var expression="res://portraits/characters/%d_%s.png"%[int(node.speaker),str(node.portrait).to_lower()]
				if ResourceLoader.exists(expression):story_portrait.texture=load(expression)
				story_text.text=node.text;story_text.visible_characters=-1
				story_next.text="다음 대사 Enter · %d/%d"%[story_page,story.pages()];story_panel.show();story_running=false;queue_redraw();return
			"battle":
				finish_story_battle();story_running=false;return
			"end":
				finish_story_end();story_running=false;return
	if token==story_token:story_running=false
func scene_actor(character_id:int) -> Dictionary:
	for u in scene_units:
		if int(u.characterId)==character_id:return u
	return {}
func focus_scene():
	var actors=scene_units.filter(func(u):return u.characterId in [1,2,4])
	if actors.is_empty():actors=scene_units
	if actors.is_empty():return
	var center=Vector2.ZERO
	for u in actors:center+=point(battle.pos(u))
	camera_to(center/actors.size(),false)
func walk_scene_actor(node:Dictionary):
	var token=story_token;var generation=scene_generation
	var actor=scene_actor(int(node.actor))
	if actor.is_empty():return
	var ticket=Time.get_ticks_usec();scene_walks[actor.id]=ticket
	for ch in node.route:
		if token!=story_token or generation!=scene_generation or scene_walks.get(actor.id)!=ticket:return
		var direction={"n":Vector2i(0,-1),"s":Vector2i(0,1),"e":Vector2i(1,0),"w":Vector2i(-1,0)}.get(ch,Vector2i.ZERO)
		var previous=battle.pos(actor);var destination=previous+direction
		# Routes may intentionally leave the visible map (carriage exit).
		actor.direction=battle.face(previous,destination)^(3 if str(node.get("motion","walk")) in ["walkb","back"] else 0)
		var motion=str(node.get("motion","walk"))
		animation_states[actor.id]={"action":motion,"time":Time.get_ticks_msec()/1000.0,"direction":actor.direction,"speed":1.0}
		if story.skipping:actor.x=destination.x;actor.y=destination.y
		else:
			animation_positions[actor.id]=point(previous)
			var duration=animation_library.duration(actor.classId,motion,actor.direction)
			var tween=create_tween();tween.tween_method(func(v):
				if generation==scene_generation and scene_walks.get(actor.id)==ticket:animation_positions[actor.id]=v;animation_depths[actor.id]=lerpf(float(previous.x+previous.y),float(destination.x+destination.y),clampf(point(previous).distance_to(v)/maxf(.001,point(previous).distance_to(point(destination))),0,1));queue_redraw(),point(previous),point(destination),duration)
			await tween.finished
			if token!=story_token or generation!=scene_generation or scene_walks.get(actor.id)!=ticket:return
			actor.x=destination.x;actor.y=destination.y
		animation_positions.erase(actor.id)
	if scene_walks.get(actor.id)==ticket:scene_walks.erase(actor.id);animation_states.erase(actor.id);animation_depths.erase(actor.id)
func finish_story_battle():
	scene_generation+=1;scene_walks.clear();animation_positions.clear();animation_depths.clear();scene_camera.active=false
	loop_sound=false;story_audio.stop();story_sfx.stop()
	var chapter=story.chapter;story.active=false;scene_units=[];animation_states.clear();animation_positions.clear();story_panel.hide();story_caption.hide()
	battle.use_stage(chapter,carried_party if chapter==2 else []);set_scene_map(chapter);selected=1;zoom=1.35 if chapter==2 else 1.45;mode="select";refresh();focus_party();notice("첫 전투 시작" if chapter==1 else "두 번째 전투 시작 · 팜이 합류했습니다.")
func finish_story_end():
	scene_generation+=1;scene_walks.clear();animation_positions.clear();animation_depths.clear();scene_camera.active=false
	loop_sound=false;story_audio.stop();story_sfx.stop()
	var chapter=story.chapter;var part=story.part;story.active=false;scene_units=[];animation_states.clear();animation_positions.clear();story_panel.hide();story_caption.hide()
	if chapter==1 and part=="complete":call_deferred("start_story",2,"begin")
	elif chapter==2 and part=="complete":set_scene_map(2);refresh();focus_selected();notice("두 번째 전투 이후 이야기를 마쳤습니다.")
	else:finish_story_battle()
func drain_story(target_stage:int,directory:String) -> int:
	var pages=0
	for step in range(3000):
		if story.active and story_panel.visible and not story_running:
			pages+=1
			var screenshot_name="story-%d-%s.png"%[story.chapter,story.part]
			if story_page==1:
				await get_tree().process_frame;RenderingServer.force_draw(false);get_viewport().get_texture().get_image().save_png(directory+"/"+screenshot_name)
			key_input(KEY_ENTER)
		await get_tree().process_frame
		if not story.active and not story_running and battle.stage_no==target_stage:return pages
	push_error("Story sequence did not terminate");get_tree().quit(2);return pages
func verify_campaign():
	verifying=true;var directory=proof_directory();battle.save_path="user://campaign-verification.json"
	start_new_game();var intro_pages=await drain_story(1,directory)
	print("INTRO_CHECK ",intro_pages," stage ",battle.stage_no," red ",battle.living("red").size());assert(intro_pages==37 and battle.stage_no==1 and battle.living("red").size()==9)
	print("CAMPAIGN_INTRO_PAGES ",intro_pages)
	await verify_play()
	assert(battle.result=="victory")
	var brian=battle.by_id(3).duplicate(true)
	continue_story();var bridge_pages=await drain_story(2,directory)
	assert(bridge_pages==101 and battle.stage_no==2 and battle.living("blue").size()==4 and battle.living("red").size()==12)
	assert(battle.by_id(3).level==brian.level and battle.by_id(3).exp==brian.exp and battle.by_id(3).hp==battle.by_id(3).max)
	refresh();focus_party();await get_tree().process_frame;RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png(directory+"/second-battle-start.png")
	var attacks=0;var moves=0
	for round_index in range(3):
		for u in battle.living("blue"):
			if battle.result!="":break
			var plan=battle.ai_plan(u)
			if plan.is_empty():continue
			key_input(KEY_0+int(u.id))
			if plan.destination!=battle.pos(u):
				key_input(KEY_V);camera_to((point(battle.pos(u))+point(plan.destination))/2,false);await get_tree().process_frame
				mouse_input(ui_cell_point(plan.destination));assert(pending==plan.destination);key_input(KEY_ENTER);await wait_idle();moves+=1
			if plan.target!=-1 and battle.result=="":
				var target=battle.by_id(int(plan.target));key_input(KEY_A);camera_to((point(battle.pos(u))+point(battle.pos(target)))/2,false);await get_tree().process_frame
				mouse_input(ui_cell_point(battle.pos(target)));assert(pending==battle.pos(target));key_input(KEY_ENTER);await wait_idle();attacks+=1
		if battle.result!="":break
		key_input(KEY_SPACE);await get_tree().process_frame
		if turn_dialog.visible:turn_dialog.get_ok_button().pressed.emit()
		await wait_idle()
	battle.save_path="user://campaign-verification.json";var saved=battle.snapshot();var saved_direction=int(battle.by_id(selected).direction)
	key_input(KEY_S,true);assert(FileAccess.file_exists(battle.save_path));key_input(KEY_R);assert(battle.by_id(selected).direction!=saved_direction);key_input(KEY_O,true)
	assert(battle.stage_no==2 and battle.round_no==int(saved.round) and battle.by_id(selected).direction==saved_direction)
	await get_tree().process_frame;RenderingServer.force_draw(false);get_viewport().get_texture().get_image().save_png(directory+"/second-battle-played.png")
	var file=FileAccess.open(directory+"/campaign-result.json",FileAccess.WRITE);file.store_string(JSON.stringify({"intro_pages":intro_pages,"bridge_pages":bridge_pages,"second_moves":moves,"second_attacks":attacks,"state":battle.snapshot()},"  "))
	print("CAMPAIGN_PASS first victory -> ",bridge_pages," story pages -> map2; party4 enemies12; round ",battle.round_no," moves ",moves," attacks ",attacks," save/load stage2")
	get_tree().quit()
func verify_animations():
	var directory=proof_directory()
	for class_id in [0,2,6,34,51]:
		for action in ["idle","run","attack"]:
			for direction in [0,2]:assert(animation_library.sequence(class_id,action,direction).frames.size()>1)
	var actor=battle.by_id(2);selected=2;zoom=1.65;camera_to(point(battle.pos(actor)),false);refresh()
	var indices={};var capture=0
	for i in range(5):
		await get_tree().create_timer(0.2).timeout
		var f=visual_frame(actor);indices[f.index]=true;await get_tree().process_frame;RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_png(directory+"/anim-%03d.png"%capture);capture+=1
	assert(indices.size()>1,"Idle must cycle original frames")
	var start=screen_point(battle.pos(actor));var path=battle.move(actor,Vector2i(28,19));assert(not path.is_empty())
	verifying=false;animate_move(actor,start,path);indices={}
	while busy:
		await get_tree().create_timer(0.065).timeout
		var f=visual_frame(actor);indices[f.index]=true;await get_tree().process_frame;RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_png(directory+"/anim-%03d.png"%capture);capture+=1
	assert(indices.size()>1,"Run must cycle original frames")
	var target=battle.by_id(8);assert(battle.attack(actor,target));animate_attack(target,actor);indices={}
	while busy:
		await get_tree().create_timer(0.065).timeout
		var f=visual_frame(actor);indices[f.index]=true;await get_tree().process_frame;RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_png(directory+"/anim-%03d.png"%capture);capture+=1
	assert(indices.size()>1 and actor.acted,"Attack must cycle original frames")
	print("ANIMATION_PASS original idle/run/attack frames; capture_count ",capture)
	get_tree().quit()

func open_magic_menu():
	if busy or battle.phase!="blue" or battle.result!="":return
	var u=battle.by_id(selected)
	if u.is_empty() or u.acted or int(u.state)==7:return
	magic_menu.clear()
	var count=0
	for spell in battle.magic:
		if int(spell.level)<=0 or (int(spell.mask)&(1<<posmod(int(u.characterId)-1,32)))==0:continue
		var locked=int(u.level)<int(spell.level)
		magic_menu.add_item("%s · %s"%[spell.name,"Lv.%d 습득"%int(spell.level) if locked else "MP %d"%absi(int(spell.cost))],int(spell.id))
		magic_menu.set_item_disabled(count,locked or not battle.supported_magic(spell) or int(u.mp)<absi(int(spell.cost)));count+=1
	if count==0:notice("이 캐릭터는 습득한 마법·특수기가 없습니다.");return
	magic_menu.position=Vector2i(get_viewport().get_mouse_position());magic_menu.popup()
func show_tt_encounter(a:Dictionary,b:Dictionary):
	if not battle.tt_encounter(a,b):return
	busy=true
	var dialog=AcceptDialog.new();dialog.title="T.T.";dialog.dialog_text=local_encounter_text("tt");dialog.ok_button_text="계속";dialog.min_size=Vector2i(440,150);add_child(dialog);dialog.popup_centered()
	await dialog.confirmed;dialog.queue_free();busy=false
func animate_magic(a:Dictionary,b:Dictionary,spell:Dictionary):
	busy=true;ensure_visible(a)
	var cast_action="cast" if int(spell.cost)>0 else "attack"
	animation_states[a.id]={"action":cast_action,"time":Time.get_ticks_msec()/1000.0,"direction":a.direction,"speed":play_speed}
	for r in battle.last_magic.get("targets",[]):display_hp[int(r.id)]=r.before
	refresh()
	await get_tree().create_timer(animation_library.duration(a.classId,cast_action,a.direction)/play_speed).timeout
	animation_states.erase(a.id)
	var release_duration=0.0
	if int(spell.cost)>0:
		var release=("F." if a.direction<2 else "B.")+"CAST1B"
		release_duration=animation_library.duration(a.classId,release,a.direction)
		animation_states[a.id]={"action":release,"time":Time.get_ticks_msec()/1000.0,"direction":a.direction,"speed":play_speed}
	var effect_class=int(prop_classes.get(str(spell.effect).to_lower(),-1007 if int(spell.target)==1 else -1008))
	var pack:Dictionary=animation_library.definitions.get(str(effect_class),{}) if str(spell.effect)!="0" else {}
	var effect_action=str(pack.keys()[0]) if not pack.is_empty() else "idle"
	var duration=animation_library.duration(effect_class,effect_action,0) if str(spell.effect)!="0" else 0.2
	if int(spell.id)==58:duration=5.01
	if int(spell.id)==12:duration=4.512
	var effects:Array=[]
	for r in battle.last_magic.get("targets",[]):
		var target=battle.by_id(int(r.id));display_hp.erase(int(r.id))
		if target.is_empty():continue
		if str(spell.effect)!="0" and int(spell.id) not in [19,35,47,64]:
			var ident=20000+effects.size()
			var effect={"id":ident,"characterId":0,"classId":effect_class,"direction":0,"x":target.x,"y":target.y,"hp":1,"max":1,"name":"","team":"blue","prop":true}
			battle.units.append(effect);effects.append(effect)
			animation_states[ident]={"action":effect_action,"time":Time.get_ticks_msec()/1000.0,"direction":0,"speed":play_speed}
		animation_states[target.id]={"action":"dead" if target.hp<=0 else ("hurt" if int(r.after)<int(r.before) else "idle"),"time":Time.get_ticks_msec()/1000.0,"direction":target.direction,"speed":play_speed}
		var floating=label_for(str(r.text),22);floating.position=screen_point(battle.pos(target))-Vector2(35,90*zoom);floating.mouse_filter=Control.MOUSE_FILTER_IGNORE;floating.add_theme_constant_override("outline_size",5);floating.add_theme_color_override("font_outline_color",Color("132630"));ui_root.add_child(floating)
		var fade=create_tween();fade.tween_property(floating,"position:y",floating.position.y-30,1.0/play_speed);fade.tween_callback(floating.queue_free)
	var init:Dictionary=battle.last_magic.get("fx_init",{})
	if not init.get("particles",[]).is_empty():
		effect_cloud={"init":init.duplicate(true),"classId":effect_class,"time":Time.get_ticks_msec()/1000.0,"center":point(battle.pos(b)),"action":effect_action,"previous_ms":0}
	if int(init.get("spell",0)) in [19,35,47,64]:effect_cloud.runtime=effect_callbacks.start(init)
	notice("%s · %s"%[a.name,spell.name]);refresh()
	if ResourceLoader.exists("res://audio/"+str(spell.effect).to_lower()+".wav"):
		story_sfx.stream=load("res://audio/"+str(spell.effect).to_lower()+".wav");story_sfx.play()
	await get_tree().create_timer(maxf(maxf(0.2,duration),release_duration)/play_speed).timeout
	if effect_cloud.has("runtime"):
		while not effect_cloud.runtime.done:await get_tree().process_frame
	animation_states.erase(a.id);effect_cloud.clear();battle.flush_experience()
	for effect in effects:battle.units.erase(effect);animation_states.erase(effect.id)
	for r in battle.last_magic.get("targets",[]):animation_states.erase(int(r.id))
	busy=false;refresh()
func play_story_sound(sound_name:String):
	if story.skipping:return
	if sound_name.is_empty():loop_sound=false;story_audio.stop();return
	var path="res://audio/"+sound_name.trim_prefix("*").to_lower()+".wav"
	if not ResourceLoader.exists(path):return
	if sound_name.begins_with("*"):
		loop_sound=true;story_audio.stream=load(path);story_audio.play()
	else:story_sfx.stream=load(path);story_sfx.play()

func perform_ai_action(u:Dictionary):
	var plan=battle.choose_ai_plan(u)
	var use_magic=plan.has("spell")
	if plan.is_empty():return
	if plan.destination!=battle.pos(u) or plan.target!=-1:ensure_visible(u)
	var start=screen_point(battle.pos(u))
	var path=battle.move(u,plan.destination)
	if not path.is_empty():await animate_move(u,start,path)
	busy=true
	if use_magic:
		var target=battle.magic_anchor(plan.center,plan.spell,u)
		for affected in battle.magic_targets(u,target,plan.spell):await show_tt_encounter(u,affected)
		if battle.cast_magic(u,target,plan.spell):await animate_magic(u,target,plan.spell)
	elif plan.target!=-1:
		var target=battle.by_id(plan.target)
		await show_tt_encounter(u,target)
		prepare_projectile_heights()
		if battle.attack(u,target):await animate_attack(target,u)
	# Attack first may leave a movement action available; rescore once.
	if not u.moved and u.acted and battle.result=="":
		plan=battle.ai_plan(u);start=screen_point(battle.pos(u));path=battle.move(u,plan.destination)
		if not path.is_empty():await animate_move(u,start,path)
	u.waited=true;busy=true;refresh();await get_tree().create_timer(0.015 if autoplay else 0.10).timeout

func draw_actor(v:Dictionary):
	if v.team=="npc" or v.get("hidden",false):return
	var p:Vector2=animation_positions.get(v.id,point(battle.pos(v)))*zoom+offset
	if story.active and v.has("screen_position"):
		var q:Array=v.screen_position
		p=play_rect().get_center()+(Vector2(q[0],q[1])-Vector2(320,240))*minf(play_rect().size.x/640.0,play_rect().size.y/480.0)
	draw_set_transform(p,0,Vector2(1,0.4));draw_circle(Vector2.ZERO,20*zoom,Color(0,0,0,0.3));draw_set_transform(Vector2.ZERO)
	var team_color=Color("7bddff") if v.team=="blue" else Color("ff9278")
	if not v.get("prop",false):draw_arc(p,20*zoom,0,TAU,32,team_color,2)
	if v.id==selected and not story.active:draw_arc(p,24*zoom,0,TAU,32,Color("ffe09a"),3)
	var frame=visual_frame(v)
	if frame.is_empty():return
	var tex:Texture2D=frame.texture
	var mirror=int(visual_direction(v)) in [1,3]
	draw_set_transform(p,0,Vector2(-zoom if mirror else zoom,zoom))
	draw_texture(tex,frame.offset,Color.WHITE if v.id!=flash_id else Color(2,2,2));draw_set_transform(Vector2.ZERO)
	var sprite_size=tex.get_size()*zoom

	if v.get("prop",false):return
	var y=p.y+(frame.offset.y)*zoom-10
	draw_style_box(style("10232be6","35505a",2),Rect2(p.x-42,y-15,84,20))
	text_center(v.name,Vector2(p.x,y),14,Color("f5f4df"))
	draw_rect(Rect2(p.x-24,p.y+7,48,6),Color("142c32"));draw_rect(Rect2(p.x-24,p.y+7,48*float(display_hp.get(v.id,v.hp))/maxf(1,v.max),6),Color("78dba0"))

func draw_particle_cloud():
	if effect_cloud.is_empty():return
	if effect_cloud.has("runtime"):
		var runtime:Dictionary=effect_cloud.runtime
		for item in runtime.items:
			if not item.visible or int(item.start)<0:continue
			var t=maxf(0,int(runtime.now)-int(item.start))/1000.0
			var frame=animation_library.sample(int(effect_cloud.classId),item.action,0,t)
			if frame.is_empty():continue
			var p=play_rect().get_center()+Vector2(runtime.get("shake",Vector2i.ZERO))*zoom+(Vector2(item.position)-Vector2(320,240))*zoom
			draw_set_transform(p,0,Vector2(zoom,zoom));draw_texture(frame.texture,frame.offset);draw_set_transform(Vector2.ZERO)
		return
	var init:Dictionary=effect_cloud.init
	var elapsed=(Time.get_ticks_msec()/1000.0-float(effect_cloud.time))*play_speed
	var spell=int(init.spell)
	if spell==12 and elapsed>=4:return
	var now_ms=int(elapsed*1000)
	var delta_ms=now_ms-int(effect_cloud.get("previous_ms",0))
	effect_cloud.previous_ms=now_ms
	for index in range(init.particles.size()):
		var particle:Array=init.particles[index]
		if spell in [19,47] and index==0:continue
		if spell==58 and index<int(init.targets):continue
		if spell==12:battle.effect_rules.advance_blizzard(particle,delta_ms)
		var relative=battle.effect_rules.particle_position(particle,spell,elapsed)
		var p:Vector2=effect_cloud.center+relative
		if spell in [35,58]:p=(play_rect().get_center()-offset)/zoom+relative
		var action="snow1" if spell==12 else "STAR" if spell in [19,47,64] else "F.RUN1" if spell==58 else "rock%d"%int(init.variants[index])
		var frame=animation_library.sample(int(effect_cloud.classId),action,0,elapsed)
		if frame.is_empty():continue
		draw_set_transform(p*zoom+offset,0,Vector2(zoom,zoom));draw_texture(frame.texture,frame.offset);draw_set_transform(Vector2.ZERO)
func fly_projectile(a:Dictionary,b:Dictionary):
	var origin=point(battle.pos(a))+Vector2(0,-24)
	var trajectory:Dictionary=battle.last_projectile if not battle.last_projectile.is_empty() else battle.projectile_plan(a,b)
	var action=("F." if int(a.direction)<2 else "B.")+("ARROW2" if trajectory.curved else "ARROW1")
	var cl=int(prop_classes.get("missile",-5001))
	var seq=animation_library.sequence(cl,action,0)
	var interval=float(seq.get("ms",10))/1000.0
	var samples:Array=trajectory.samples.slice(0,int(trajectory.hit_index)+1)
	var indices=ballistics.animation_indices(seq.frames.size(),samples.size()-1)
	indices.append(indices[-1])
	var duration=maxf(interval,samples.size()*interval)
	projectile={"origin":origin,"samples":samples,"time":Time.get_ticks_msec()/1000.0,"duration":duration,"interval":interval,"direction":a.direction,"action":action,"indices":indices}
	await get_tree().create_timer(duration/play_speed).timeout;projectile.clear()
func draw_projectile():
	if projectile.is_empty():return
	var elapsed=(Time.get_ticks_msec()/1000.0-float(projectile.time))*play_speed
	var samples:Array=projectile.samples
	var sample:Vector3i=samples[mini(samples.size()-1,int(elapsed/float(projectile.interval)))]
	var p:Vector2=projectile.origin+Vector2(sample.x,sample.y+sample.z)
	var cl=int(prop_classes.get("missile",-5001))
	var action=str(projectile.action)
	var sample_index=mini(samples.size()-1,int(elapsed/float(projectile.interval)))
	var seq=animation_library.sequence(cl,action,0)
	var frame=animation_library.sample(cl,action,0,float(seq.timeline[int(projectile.indices[sample_index])].time))
	if frame.is_empty():return
	var horizontal=-1 if int(projectile.direction) in [1,3] else 1
	draw_set_transform(p*zoom+offset,0,Vector2(zoom*horizontal,zoom));draw_texture(frame.texture,frame.offset);draw_set_transform(Vector2.ZERO)

func update_quake_view():
	if quake_view==null:
		quake_view=TextureRect.new();quake_view.mouse_filter=Control.MOUSE_FILTER_IGNORE;quake_view.z_index=1
		var mask=load("res://terrain/quake-mask.png").get_image();mask.convert(Image.FORMAT_R8);quake_view.texture=ImageTexture.create_from_image(mask)
		var shader=ShaderMaterial.new();shader.shader=load("res://quake_wave.gdshader");quake_view.material=shader
		add_child(quake_view)
		quake_restore=ColorRect.new();quake_restore.mouse_filter=Control.MOUSE_FILTER_IGNORE;quake_restore.z_index=1;add_child(quake_restore)
	quake_view.visible=effect_cloud.has("runtime") and effect_cloud.runtime.has("transition") and effect_cloud.runtime.transition.mode=="wave"
	quake_restore.visible=false
	if effect_cloud.has("runtime") and effect_cloud.runtime.has("transition"):
		var state:Dictionary=effect_cloud.runtime.transition
		var age=int(effect_cloud.runtime.now)-int(state.restore_start)
		if state.mode=="debris" and age<1024:
			quake_restore.visible=true;quake_restore.position=play_rect().position;quake_restore.size=play_rect().size
			quake_restore.color=Color(0,0,0,1-float(mini(128,int(age/8.0)))/128.0)
	if not quake_view.visible:return
	quake_view.position=play_rect().position;quake_view.size=play_rect().size
	var image=Image.create(112,1,false,Image.FORMAT_RGB8)
	for i in range(112):
		var color=effect_cloud.runtime.transition.palette[i];image.set_pixel(i,0,Color(color[0]/255.0,color[1]/255.0,color[2]/255.0))
	if quake_palette==null:quake_palette=ImageTexture.create_from_image(image)
	else:quake_palette.update(image)
	quake_view.material.set_shader_parameter("effect_palette",quake_palette)

func prepare_projectile_heights():
	battle.projectile_heights.clear()
	for unit in battle.living():
		var frame=visual_frame(unit)
		if not frame.is_empty():battle.projectile_heights[int(unit.id)]=int(frame.get("source_height",frame.texture.get_height()))

func local_encounter_text(key:String) -> String:
	if FileAccess.file_exists("res://encounter-text.json"):
		var lines=JSON.parse_string(FileAccess.get_file_as_string("res://encounter-text.json"))
		if lines is Dictionary:return str(lines.get(key,"대결을 시작합니다."))
	return "대결을 시작합니다."
