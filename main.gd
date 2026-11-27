extends Control
const Battle=preload("res://battle.gd")
const CampaignCheckpoint = preload("res://campaign_checkpoint.gd")
var campaign_checkpoint := CampaignCheckpoint.new()
const Pacing=preload("res://presentation_pacing.gd")
const RenderOrder=preload("res://render_order.gd")
const SpatialCache=preload("res://spatial_cache.gd")
var spatial_cache=SpatialCache.new()
var speed_button:Button
var terrain_view:Array=[]
var terrain_view_key:Array=[]
const OriginalAnimations=preload("res://animation_library.gd")
const SceneCamera=preload("res://scene_camera.gd")
const PlatformProfile=preload("res://platform_profile.gd")
const Settings=preload("res://settings.gd")
var settings=Settings.new()
var threat_view:=false
var threat_cache:Dictionary={}
var hover_threat:Dictionary={}
var hover_threat_key:=""
var save_slot:=1
var save_base:=""
var slots_panel:PanelContainer
var story_skip:Button
var title_panel:Control
var title_buttons:HBoxContainer
var gameover_rect:TextureRect
var hint_rect:=Rect2()
var first_battle_banner:Label
var help_body:Label
var slots_box:VBoxContainer
var settings_panel:PanelContainer
var settings_widgets:Dictionary={}
var profile=PlatformProfile.new()
var pinch_distance:=0.0
var pinch_center:=Vector2.ZERO
var touch_tap_started:=0
var tap_start_distance:=-1.0
var tap_start_center:=Vector2.ZERO
var scene_camera=SceneCamera.new()
var terrain_entries:Array=[]
var animation_depths:Dictionary={}
var effect_cloud:Dictionary={}
var projectile:Dictionary={}
var unit_tag_style: StyleBoxFlat
var selected_tag_style: StyleBoxFlat
var hud_scale := 1.0
var quake_restore:ColorRect
var quake_view:TextureRect
var quake_palette:ImageTexture
var effect_callbacks=preload("res://effect_callbacks.gd").new()
var ballistics=preload("res://ballistics.gd").new()
var collecting_overlays:=false
var collected_overlays:Array=[]
const Story=preload("res://story.gd")
var animation_library=OriginalAnimations.new()
var battle_sfx=preload("res://battle_sfx.gd").new()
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
# Chapter list and each chapter's battle map/placement, generated from the original EVENT files.
var campaign:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://stages/campaign.json")) if FileAccess.file_exists("res://stages/campaign.json") else {"chapters":[1,2],"battles":{"1":{"map":1},"2":{"map":2}}}
var story_running:=false
var chapter_handoff_pending:=false
signal battle_scene_finished
var battle_scene_active:=false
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
var story_page_total:=0
var loop_sound:=false
var story_av=preload("res://story_av.gd").new()
var story_fade:ColorRect
var cast_sfx:AudioStreamPlayer
var magic_phases: Dictionary = read_magic_presentation()
var bgm_player:AudioStreamPlayer
var bgm_track:=-1
var unavailable_bgm_tracks: Dictionary = {}
var story_audio:AudioStreamPlayer
var story_sfx:AudioStreamPlayer
var header_title:Label
var phase_checkpoint:=false
var prop_classes:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://animations/props.json"))
var battle=Battle.new()
var sprites:Dictionary={}
var sprite_hit_masks:Dictionary={}
var portraits:Dictionary={}
var map_texture:Texture2D
var selected:=1
var busy:=false
var enemy_turn_active:=false
var queued_intent:Dictionary={}
var ground_move_tool:=false
var zoom:=1.45
var offset:=Vector2.ZERO
var raster_scale := Vector2.ZERO
var raster_origin := Vector2.ZERO
var pixel_zoom_overview := false
var pixel_zoom_gesture := 0.0
var pixel_zoom_gesture_at := -1
var grid:=false
var hover:=Vector2i(-99,-99)
var font:Font
var status:Label
var details:Label
var logs:Label
var roster:HBoxContainer
var end_button:Button
var animation_positions:Dictionary={}
var magic_feedback: Dictionary = {}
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
var rotate_button:Button
var hint_label:Label
var journal_panel:PanelContainer
var journal_text:Label
var help_panel:PanelContainer
var turn_dialog:ConfirmationDialog
var restart_dialog:ConfirmationDialog
var camera_tween:Tween
var notice_text:=""
var dialogue_history:Array=[]
var dialogue_history_dialog:AcceptDialog
var action_caption:=""
var notice_until:=0
var verifying:=false
func _ready():
	profile=PlatformProfile.detect()
	if not is_verify_run():
		settings.load_from()
		play_speed=settings.speed;grid=settings.grid;threat_view=settings.threat;save_slot=settings.slot
	settings.apply_audio();battle_sfx.bus="SFX"
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	Engine.max_fps=60
	cast_sfx=AudioStreamPlayer.new();cast_sfx.bus="SFX";add_child(cast_sfx)
	bgm_player=AudioStreamPlayer.new();bgm_player.bus="Music";add_child(bgm_player)
	bgm_player.finished.connect(func():
		if bgm_track>=0:bgm_player.play())
	story_audio=AudioStreamPlayer.new();add_child(story_audio)
	story_sfx=AudioStreamPlayer.new();add_child(story_sfx)
	story_audio.bus="Music";story_sfx.bus="SFX"
	battle_sfx.attach(self)
	story_audio.finished.connect(func():
		if loop_sound:story_audio.play())
	DisplayServer.window_set_title(profile.title())
	get_tree().set_quit_on_go_back(false)
	set_scene_map(1)
	for id in range(1,61):
		var path="res://portraits/characters/%d.png"%id
		if ResourceLoader.exists(path):portraits[id]=load(path)

	var system_font=SystemFont.new();system_font.font_names=PackedStringArray(["Apple SD Gothic Neo","Noto Sans CJK KR","Arial"]);font=system_font
	var theme=Theme.new();theme.default_font=font;theme.default_font_size=16;self.theme=theme
	unit_tag_style = style("0d2229f5", "43616a", 7)
	selected_tag_style = style("152c31fa", "e8c772", 7)
	RenderingServer.set_default_clear_color(Color("25392f"))
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	if not profile.is_mobile():get_window().min_size=Vector2i(1100,700)
	build_ui();build_native_menu();screen_ready=true;resized.connect(layout_ui);layout_ui();focus_party();refresh()
	get_viewport().size_changed.connect(update_raster_transform)
	if "--verify-mac" in OS.get_cmdline_user_args():verifying=true;battle.save_path="user://mac-ui-verification.json";call_deferred("verify_mac")
	if "--verify-campaign" in OS.get_cmdline_user_args():verifying=true;call_deferred("verify_campaign")
	if "--verify-chapters" in OS.get_cmdline_user_args():verifying=true;call_deferred("verify_chapters")
	if "--verify-animations" in OS.get_cmdline_user_args():verifying=true;call_deferred("verify_animations")
	if not Array(OS.get_cmdline_user_args()).any(func(a):return a.begins_with("--verify")):call_deferred("show_title")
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
	ui_root=Control.new();ui_root.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(ui_root)
	top=panel();var row=HBoxContainer.new();row.add_theme_constant_override("separation",10);top.add_child(row)
	var titles=VBoxContainer.new();titles.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(titles)
	header_title=label_for("FARLAND / 첫 전투",14);titles.add_child(header_title);status=label_for("",22);titles.add_child(status)
	objective=label_for("",16);row.add_child(objective)
	undo_button=button(profile.caption("되돌리기","⌘Z"),undo_action,row);button(profile.caption("전체 지도","M"),fit_map,row)
	if not profile.touch:button("확대 +",func():zoom_at(1.2,field_center()),row);button("축소 −",func():zoom_at(1/1.2,field_center()),row)
	speed_button=button("속도 ×1",cycle_speed,row)
	button("메뉴",func():menu_panel.visible=not menu_panel.visible,row)
	if profile.is_phone():
		header_title.hide();status.add_theme_font_size_override("font_size",18);objective.add_theme_font_size_override("font_size",15)
		top.add_theme_stylebox_override("panel",style("132a32ee","40616b",7))
		for child in row.get_children():
			if child is Button:child.custom_minimum_size=Vector2(72,40);child.add_theme_font_size_override("font_size",15)
	roster=HBoxContainer.new();roster.add_theme_constant_override("separation",8);ui_root.add_child(roster)
	hero_card=panel();hero_card.minimum_size_changed.connect(layout_ui,CONNECT_DEFERRED);row=HBoxContainer.new();row.add_theme_constant_override("separation",12);hero_card.add_child(row)
	portrait=TextureRect.new();portrait.custom_minimum_size=Vector2(72,84);portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;row.add_child(portrait)
	var info=VBoxContainer.new();info.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(info)
	details=label_for("",18);info.add_child(details)
	hp_bar=ProgressBar.new();hp_bar.custom_minimum_size=Vector2(170,10);hp_bar.show_percentage=false;hp_bar.add_theme_stylebox_override("background",style("081c24","081c24",0));hp_bar.add_theme_stylebox_override("fill",style("61c99c","61c99c",0));info.add_child(hp_bar)
	logs=label_for("",13);logs.modulate=Color("b2d2d7");info.add_child(logs)
	if profile.is_phone():
		portrait.custom_minimum_size=Vector2(56,64);details.add_theme_font_size_override("font_size",14);logs.add_theme_font_size_override("font_size",12);hp_bar.custom_minimum_size=Vector2(150,8);row.add_theme_constant_override("separation",8)
	action_bar=HBoxContainer.new();action_bar.add_theme_constant_override("separation",8);ui_root.add_child(action_bar)
	move_button=button(profile.caption("이동","V"),func():set_mode("move"),action_bar,true)
	attack_button=button(profile.caption("공격","A"),func():set_mode("attack"),action_bar,true)
	magic_button=button(profile.caption("마법·특수기","S") if not profile.is_phone() else "마법",open_magic_menu,action_bar,true)
	magic_menu=PopupMenu.new();add_child(magic_menu);magic_menu.id_pressed.connect(select_magic_spell)
	wait_button=button(profile.caption("대기","W"),wait_selected,action_bar)
	if profile.touch:rotate_button=button("회전",rotate_selected,action_bar)
	end_button=button(profile.caption("턴 종료","Space"),request_end_turn,action_bar,true)
	for b in action_bar.get_children():b.custom_minimum_size=Vector2(91,70)
	target_panel=panel();target_panel.minimum_size_changed.connect(layout_ui,CONNECT_DEFERRED);var v=VBoxContainer.new();v.add_theme_constant_override("separation",8);target_panel.add_child(v)
	target_label=label_for("",17);target_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;target_label.custom_minimum_size=Vector2(280,50);v.add_child(target_label);row=HBoxContainer.new();v.add_child(row)
	confirm_button=button("이동 확정",confirm_pending,row,true);confirm_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	button(profile.caption("취소","Esc"),cancel_action,row);target_panel.hide()
	menu_panel=panel();var scroll=ScrollContainer.new();scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;menu_panel.add_child(scroll);v=VBoxContainer.new();v.size_flags_horizontal=Control.SIZE_EXPAND_FILL;v.add_theme_constant_override("separation",8);scroll.add_child(v)
	v.add_child(label_for("전투 메뉴",22))
	button(profile.caption("저장","⌘S"),save_action,v)
	button(profile.caption("불러오기","⌘O"),load_action,v)
	button("저장 슬롯…",open_slots,v)
	button(profile.caption("설정…","⌘,"),open_settings,v)
	button(profile.caption("행동 되돌리기","⌘Z"),undo_action,v)
	button(profile.caption("격자 표시","G"),toggle_grid,v)
	button(profile.caption("적 위협 범위","D"),toggle_threat,v)
	button("아군 위치로",focus_party,v);button("전체 지도",fit_map,v)
	if not profile.is_mobile():button("전체 화면  ⌃⌘F",toggle_fullscreen,v)
	button(profile.caption("전투 속도 전환","T"),cycle_speed,v);button("새 게임 · 서장부터",start_new_game,v);button("타이틀 화면",show_title,v);button(profile.caption("전투 기록","L"),toggle_journal,v);button(profile.caption("조작 안내","?"),toggle_help,v);button("처음부터",request_restart,v);button("닫기",func():menu_panel.hide(),v);menu_panel.hide()
	if profile.touch:
		# On touch screens the menu covers the field: close it once an item has run.
		for child in v.get_children():
			if child is Button:child.pressed.connect(func():menu_panel.hide())
	gameover_rect=TextureRect.new();gameover_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);gameover_rect.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;gameover_rect.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED;gameover_rect.mouse_filter=Control.MOUSE_FILTER_IGNORE;gameover_rect.modulate=Color(1,1,1,0.92)
	if ResourceLoader.exists("res://ui/gameover.png"):gameover_rect.texture=load("res://ui/gameover.png")
	ui_root.add_child(gameover_rect);gameover_rect.hide()
	result_panel=panel();result_panel.add_theme_stylebox_override("panel",style("142b32","cfbf83",24));result_panel.hide()
	first_battle_banner=label_for("",17);first_battle_banner.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;first_battle_banner.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;first_battle_banner.mouse_filter=Control.MOUSE_FILTER_IGNORE;first_battle_banner.add_theme_constant_override("outline_size",5);first_battle_banner.add_theme_color_override("font_outline_color",Color("10232b"));ui_root.add_child(first_battle_banner)
	hint_label=label_for("",16);hint_label.add_theme_constant_override("outline_size",4);hint_label.add_theme_color_override("font_outline_color",Color("0b1a22"));hint_label.clip_text=true;hint_label.mouse_filter=Control.MOUSE_FILTER_IGNORE;ui_root.add_child(hint_label)
	journal_panel=panel();var log_scroll=ScrollContainer.new();journal_panel.add_child(log_scroll);journal_text=label_for("",15);journal_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;journal_text.custom_minimum_size.x=330;log_scroll.add_child(journal_text);journal_panel.hide()
	help_panel=panel();var help_box=VBoxContainer.new();help_box.add_theme_constant_override("separation",14);help_panel.add_child(help_box)
	help_box.add_child(label_for(profile.help_title(),26 if not profile.is_phone() else 22))
	help_body=label_for(profile.help_text(),17 if not profile.is_phone() else 15);help_body.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;help_box.add_child(help_body)
	button(profile.caption("닫기","Esc"),func():help_panel.hide(),help_box);help_panel.hide()
	build_slots_panel();build_settings_panel();build_title()
	turn_dialog=ConfirmationDialog.new();turn_dialog.title="아군 행동이 남았습니다";turn_dialog.ok_button_text="턴 종료";turn_dialog.cancel_button_text="계속 행동";turn_dialog.confirmed.connect(enemy_turn);add_child(turn_dialog)
	restart_dialog=ConfirmationDialog.new();restart_dialog.title="첫 전투를 다시 시작할까요?";restart_dialog.dialog_text="저장하지 않은 현재 전투 진행은 초기화됩니다.";restart_dialog.ok_button_text="다시 시작";restart_dialog.cancel_button_text="취소";restart_dialog.confirmed.connect(restart);add_child(restart_dialog)
	build_story_ui()
func safe_canvas_rect() -> Rect2:
	var full=Rect2(Vector2.ZERO,size)
	if not profile.is_mobile() or DisplayServer.get_name()=="headless":return full
	var window_size=Vector2(get_window().size)
	if window_size.x<=0 or window_size.y<=0:return full
	var safe=Rect2(DisplayServer.get_display_safe_area())
	var scale=size/window_size
	var result=Rect2(safe.position*scale,safe.size*scale).intersection(full)
	return result if result.size.x>size.x*0.6 and result.size.y>size.y*0.6 else full
func layout_ui():
	if not screen_ready:return
	get_window().content_scale_size=profile.design_size()
	hud_scale = float(settings.hud_size) / 100.0 if profile.os_name == "macOS" and not profile.is_mobile() else 1.0
	ui_root.scale = Vector2.ONE * hud_scale
	ui_root.size = size / hud_scale
	var safe := hud_safe_rect()
	var w := ui_root.size.x
	var h := ui_root.size.y
	var l: Dictionary = profile.layout(w, h, safe)
	top.position=l.top[0];top.size=l.top[1]
	objective.visible=not profile.is_phone() or w>=1040
	# Panels grow to their content; keep the roster below the real top-bar height.
	roster.position=Vector2(l.roster[0].x,maxf(l.roster[0].y,top.position.y+top.get_combined_minimum_size().y+6))
	hero_card.position=l.hero_card[0];hero_card.size=l.hero_card[1]
	# Text may grow beyond the requested card height (notably on a phone).
	var card_height=maxf(l.hero_card[1].y,hero_card.get_combined_minimum_size().y)
	hero_card.size.y=card_height
	hero_card.position.y=minf(hero_card.position.y,safe.end.y-card_height-6)
	action_bar.position=l.action_bar[0]
	if profile.is_phone():action_bar.add_theme_constant_override("separation",6)
	for b in action_bar.get_children():b.custom_minimum_size=l.action_button
	# Buttons may be wider than their minimum (long captions): right-align on the real width.
	var right_edge=l.top[0].x+l.top[1].x
	action_bar.size=action_bar.get_combined_minimum_size();action_bar.position.x=minf(action_bar.position.x,right_edge-action_bar.size.x)
	target_label.custom_minimum_size.x=maxf(100,l.target_panel[1].x-24)
	target_panel.size=l.target_panel[1].max(target_panel.get_combined_minimum_size())
	target_panel.position=Vector2(minf(l.target_panel[0].x,right_edge-target_panel.size.x),minf(l.target_panel[0].y,action_bar.position.y-target_panel.size.y-6))
	menu_panel.position=l.menu_panel[0];menu_panel.size=l.menu_panel[1]
	result_panel.position=l.result_panel[0];result_panel.size=l.result_panel[1]
	hint_rect=Rect2(l.hint[0],l.hint[1]);place_hint()
	journal_panel.position=l.journal_panel[0];journal_panel.size=l.journal_panel[1]
	# A wrapping label needs a width, or its minimum height explodes (one word per line).
	help_body.custom_minimum_size.x=maxf(200,l.help_panel[1].x-40)
	help_panel.position=l.help_panel[0];help_panel.size=l.help_panel[1]
	for overlay in [slots_panel,settings_panel]:overlay.position=l.help_panel[0];overlay.size=l.help_panel[1]
	story_panel.position=l.story_panel[0];story_panel.size=l.story_panel[1]
	story_caption.position=l.story_caption[0];story_caption.size=l.story_caption[1]
	story_skip.size=story_skip.get_combined_minimum_size();story_skip.position=Vector2(l.story_caption[0].x+l.story_caption[1].x-story_skip.size.x,l.story_caption[0].y)
	story_portrait.custom_minimum_size=l.story_portrait
	magic_menu.add_theme_font_size_override("font_size", roundi(16.0 * hud_scale))
	place_title_buttons()
	update_raster_transform()
	clamp_camera();queue_redraw()

func hud_safe_rect() -> Rect2:
	var safe := safe_canvas_rect()
	return Rect2(safe.position / hud_scale, safe.size / hud_scale)

func field_center() -> Vector2:return play_rect().get_center()
func play_rect() -> Rect2:
	if not screen_ready:return Rect2(0,145,size.x,size.y-280)
	if story.active:
		# Story view: frame the scene between the caption and the dialogue panel.
		var top_edge := (story_caption.position.y + story_caption.size.y + 8.0) * hud_scale
		return Rect2(0, top_edge, size.x, maxf(120.0, story_panel.position.y * hud_scale - top_edge))
	var field: Rect2 = profile.layout(size.x / hud_scale, size.y / hud_scale, hud_safe_rect()).play
	return Rect2(field.position * hud_scale, field.size * hud_scale)
func clamp_camera():
	# Story scenes frame speakers above the dialogue panel but never expose space past the map edge.
	var bounds=Rect2(Vector2.ZERO,size) if story.active and screen_ready else play_rect();var map_size=map_texture.get_size()*zoom
	for axis in range(2):
		if map_size[axis]>bounds.size[axis]:offset[axis]=clampf(offset[axis],bounds.end[axis]-map_size[axis],bounds.position[axis])
		else:offset[axis]=bounds.get_center()[axis]-map_size[axis]/2
func camera_to(world:Vector2,smooth:bool=true):
	if camera_tween and camera_tween.is_valid():camera_tween.kill()
	var old=offset;offset=field_center()-world*zoom;clamp_camera();var destination=offset
	if smooth and not autoplay and not verifying and not original_tempo():
		offset=old;camera_tween=create_tween();camera_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		camera_tween.tween_method(func(v):offset=v;queue_redraw(),old,destination,0.10)
	else:queue_redraw()
func ensure_visible(u:Dictionary):
	var safe=play_rect().grow(-96)
	if not safe.has_point(screen_point(battle.pos(u))):camera_to(point(battle.pos(u)))

func next_mode(u:Dictionary) -> String:
	if u.is_empty() or u.hp<=0 or u.waited:return "select"
	if not u.moved:return "move"
	return "attack" if not u.acted else "select"
func queue_intent(kind:String,value) -> bool:
	if not busy or enemy_turn_active or battle.phase!="blue" or battle.result!="" or story.active:return false
	queued_intent={"kind":kind,"value":value}
	notice("동작이 끝나면 선택을 이어갑니다. 공격은 미리보기 뒤 확정해 주세요.")
	return true
func apply_queued_intent():
	var intent=queued_intent;queued_intent={}
	if intent.is_empty() or busy or enemy_turn_active or battle.phase!="blue" or battle.result!="" or story.active or blocking_overlay_visible():return
	pending=Vector2i(-99,-99) # Buffered clicks only preview; never execute a repeated click.
	match intent.kind:
		"cell":cell_click(intent.value)
		"hero":select_hero(int(intent.value))
		"mode":set_mode(str(intent.value))
		"cycle":cycle_hero(int(intent.value))
func set_mode(value:String):
	if queue_intent("mode",value):return
	if busy or enemy_turn_active or battle.phase!="blue" or battle.result!="":return
	var u=battle.by_id(selected)
	if u.is_empty() or u.hp<=0 or u.waited:notice("행동 가능한 아군을 선택하세요. Tab으로 바꿀 수 있습니다.");return
	if (value=="move" and u.moved) or (value=="attack" and u.acted):notice("이미 이동했습니다. 공격할 적을 선택하세요." if value=="move" else "이미 공격했습니다. 이동하거나 Tab으로 다른 아군을 선택하세요.");return
	mode=value;ground_move_tool=value=="move";chosen_spell={};pending=Vector2i(-99,-99);refresh()
func refresh():
	if speed_button:speed_button.text="속도 ×%d"%int(play_speed)
	header_title.text="FARLAND / %s · 속도 ×%s"%[chapter_title(battle.stage_no),str(play_speed)]
	status.text=("전투 승리" if battle.result=="victory" else "전투 패배") if battle.result!="" else "%02d TURN  ·  %s"%[battle.round_no,"아군 차례" if battle.phase=="blue" else "적군 차례"]+(" · ×%d"%int(play_speed) if profile.is_phone() and play_speed!=1.0 else "")
	objective.text="남은 적  %d / %d"%[battle.living("red").size(),battle.data.units.filter(func(u):return u.team=="red").size()]
	for child in roster.get_children():roster.remove_child(child);child.queue_free()
	# Later chapters field up to nine allies: shrink the roster buttons to fit one row.
	var party_list=battle.living("blue")
	var room=(top.size.x if top.size.x>0 else size.x-32)-8
	var width=clampf((room-8*maxi(0,party_list.size()-1))/maxf(1,party_list.size()),84,148)
	for u in party_list:
		var id=int(u.id);var done=" ✓" if u.waited or (u.moved and u.acted) else ""
		var caption="%d  %s  %d%s"%[id,u.name,u.hp,done] if width>=140 else "%s %d%s"%[u.name,u.hp,done]
		var b=button(caption,func():select_hero(id),roster,id==selected)
		b.icon=portraits.get(int(u.characterId));b.expand_icon=true;b.custom_minimum_size=Vector2(width,48);b.add_theme_constant_override("icon_max_width",30 if width<140 else 34)
		b.clip_text=true
		if width<120:b.add_theme_font_size_override("font_size",14)
	var u=battle.by_id(selected)
	if u.is_empty() or u.hp<=0:
		var party=battle.living("blue")
		if not party.is_empty():selected=party[0].id;u=party[0]
	if not u.is_empty():
		portrait.texture=portraits.get(int(u.characterId))
		details.text="%s  Lv.%d  ·  %s\nHP %d / %d   MP %d / %d   공격 %d  방어 %d"%[u.name,u.level,u.className,u.hp,u.max,int(u.get("mp",0)),int(u.get("max_mp",0)),battle.magic_rules.stat(u,"atk"),battle.magic_rules.stat(u,"defense")]
		hp_bar.max_value=u.max;hp_bar.value=u.hp
		logs.clip_text=true;logs.tooltip_text=action_guidance(u)
		logs.text=battle.magic_rules.state_name(u)+" · "+("Tab 다음 아군 / Space 턴 종료" if u.waited or (u.moved and u.acted) else "적 선택 → Enter 공격 / S 마법" if u.moved else "파란 칸 → 경로 확인 → Enter 이동")
	move_button.disabled=busy or enemy_turn_active or battle.phase!="blue" or battle.result!="" or u.is_empty() or u.hp<=0 or u.moved or u.waited
	magic_button.disabled=busy or enemy_turn_active or battle.phase!="blue" or battle.result!="" or u.is_empty() or u.hp<=0 or u.acted or u.waited
	attack_button.disabled=busy or enemy_turn_active or battle.phase!="blue" or battle.result!="" or u.is_empty() or u.hp<=0 or u.acted or u.waited
	wait_button.disabled=busy or enemy_turn_active or battle.result!="" or u.is_empty() or u.hp<=0 or u.waited
	end_button.disabled=busy or enemy_turn_active or battle.result!=""
	move_button.text=profile.caption("이동","V")+(" ●" if mode=="move" else "");attack_button.text=profile.caption("공격","A")+(" ●" if mode=="attack" else "")
	var magic_caption: String = "마법" if profile.is_phone() else profile.caption("마법·특수기", "S")
	magic_button.text = magic_caption + (" ●" if mode == "magic" and not chosen_spell.is_empty() else "")
	undo_button.disabled=busy or enemy_turn_active or battle.phase!="blue" or battle.history.is_empty()
	if spatial_cache.prepare(battle):hover_threat_key=""
	movement_cache=spatial_cache.paths(battle,u) if not u.is_empty() and u.hp>0 and not u.moved and not u.waited else {"costs":{},"previous":{}}
	journal_text.text="전투 기록 · 최신 순\n\n"+"\n".join(battle.log_lines)
	threat_cache=spatial_cache.threats(battle) if threat_view and not story.active and battle.result=="" else {}
	update_hint()
	target_panel.visible=battle.cells.has(pending) and not busy and not enemy_turn_active and battle.result==""
	if target_panel.visible:
		var t=battle.magic_anchor(pending,chosen_spell,u) if mode=="magic" and not chosen_spell.is_empty() else battle.unit_at(pending)
		if mode=="magic" and not chosen_spell.is_empty():
			target_label.text = "%s\n%s" % [chosen_spell.name, magic_forecast(u, t, chosen_spell)]
			confirm_button.text=profile.caption("마법 확정","Enter");confirm_button.disabled=t.is_empty() or not battle.can_cast(u,t,chosen_spell)
		elif not t.is_empty() and t.team=="red":
			var forecast="기본 피해 %d (치명타·회피 별도)"%battle.damage(u,t)
			if u.acted:forecast="이번 턴의 공격을 이미 사용했습니다."
			elif not battle.can_attack(u,t):forecast="사거리·높이 조건을 확인하세요."
			target_label.text="%s  HP %d/%d\n%s"%[t.name,t.hp,t.max,forecast]
			confirm_button.text=profile.caption("공격 확정","Enter");confirm_button.disabled=u.acted or not battle.can_attack(u,t)
		else:
			target_label.text=("이동 비용 %d / %d\n확정 또는 취소를 누르세요" if profile.touch else "이동 비용 %d / %d\nEnter 확정 · Esc 취소")%[movement_cache.costs.get(pending,0),u.mov*4]
			confirm_button.text=profile.caption("이동 확정","Enter");confirm_button.disabled=u.moved or not movement_cache.costs.has(pending)
	if battle.result=="" or busy or story.active:result_panel.hide();gameover_rect.hide()
	if battle.result!="" and not busy and not story.active and not result_panel.visible:
		for child in result_panel.get_children():result_panel.remove_child(child);child.queue_free()
		var v=VBoxContainer.new();v.add_theme_constant_override("separation",16);result_panel.add_child(v)
		var final_victory: bool = battle.result == "victory" and is_final_chapter(battle.stage_no)
		var result_title: String = chapter_title(battle.stage_no) + " 승리" if battle.result == "victory" else "전투 패배"
		if final_victory:
			result_title = "캠페인 완료"
		var title=label_for(result_title,30);title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;v.add_child(title)
		var t=label_for("%d턴에 전투를 마쳤습니다."%battle.round_no,19);t.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;v.add_child(t)
		if battle.result=="victory":
			var following := next_chapter(battle.stage_no)
			var has_outro := has_chapter_outro(battle.stage_no)
			var next_ready := following > 0 and can_enter_chapter(following)
			if has_outro:
				var caption := "승리 후 대사 → " + chapter_title(following) if next_ready else "승리 후 대사"
				button(caption, continue_story, v, true)
			elif following > 0:
				var caption := chapter_title(following) + " 시작" if next_ready else "다음 장 데이터 확인"
				button(caption, continue_story, v, true)
			if final_victory:
				button("타이틀 화면", show_title, v, not has_outro)
		button("현재 전투 다시",restart,v)
		if battle.result=="defeat":button("저장 슬롯에서 불러오기",open_slots,v);button("타이틀 화면",show_title,v)
		button("전장 보기",func():result_panel.hide();gameover_rect.hide(),v);result_panel.show()
		gameover_rect.visible=battle.result=="defeat"
	for unit in battle.units:known_hp[unit.id]=unit.hp
	set_battle_ui(not story.active)
	place_hint()
	queue_redraw()
func select_hero(id:int):
	if queue_intent("hero",id):return
	if busy or enemy_turn_active or battle.by_id(id).is_empty() or battle.by_id(id).hp<=0:return
	selected=id;mode=next_mode(battle.by_id(id));ground_move_tool=false;chosen_spell={};pending=Vector2i(-99,-99);ensure_visible(battle.by_id(id));refresh()
func point(p:Vector2i) -> Vector2:
	var c=world_cells.get(p,{"height":0})
	return Vector2((p.x-p.y)*32+active_map.originX,(p.x+p.y)*16+active_map.originY-c.height*8)
func update_raster_transform() -> void:
	if profile.os_name != "macOS":
		return
	# Viewport transform already includes the window's canvas stretch.
	var transform := get_viewport_transform() * get_global_transform()
	var next_scale := transform.get_scale().abs()
	if next_scale.x <= 0.0 or next_scale.y <= 0.0:
		return
	if raster_scale != next_scale or raster_origin != transform.origin:
		var previous_scale := raster_scale
		raster_scale = next_scale
		raster_origin = transform.origin
		if pixel_zoom_active() and map_texture != null and previous_scale != next_scale:
			if pixel_zoom_overview:
				fit_map()
			else:
				var previous_integer_scale := previous_scale.x if previous_scale.x > 0.0 and is_equal_approx(previous_scale.x, previous_scale.y) else next_scale.x
				var step := roundi(zoom * previous_integer_scale)
				change_zoom(pixel_zoom_value(step), field_center(), snap_to_raster(offset))
		queue_redraw()

func pixel_zoom_active() -> bool:
	# Integer scaling needs the same backing-pixel conversion on both axes.
	return profile.os_name == "macOS" and settings.pixel_zoom and raster_scale.x > 0.0 and is_equal_approx(raster_scale.x, raster_scale.y)

func pixel_zoom_value(step: int) -> float:
	var largest_step := maxi(1, floori(2.4 * raster_scale.x))
	return float(clampi(step, 1, largest_step)) / raster_scale.x

func set_default_zoom(value: float) -> void:
	pixel_zoom_overview = false
	pixel_zoom_gesture = 0.0
	pixel_zoom_gesture_at = -1
	zoom = pixel_zoom_value(roundi(value * raster_scale.x)) if pixel_zoom_active() else value

func apply_pixel_zoom_setting() -> void:
	pixel_zoom_overview = false
	pixel_zoom_gesture = 0.0
	pixel_zoom_gesture_at = -1
	if pixel_zoom_active() and map_texture != null:
		change_zoom(pixel_zoom_value(roundi(zoom * raster_scale.x)), field_center(), snap_to_raster(offset))

func snap_to_raster(pos: Vector2) -> Vector2:
	if raster_scale == Vector2.ZERO:
		return pos
	return ((pos * raster_scale + raster_origin).round() - raster_origin) / raster_scale

func render_offset() -> Vector2:
	var origin := offset
	if effect_cloud.has("runtime"):
		origin += Vector2(effect_cloud.runtime.get("shake", Vector2i.ZERO)) * zoom
	return snap_to_raster(origin)

func screen_point(p: Vector2i) -> Vector2:
	return snap_to_raster(point(p) * zoom + render_offset())

func actor_screen_position(actor: Dictionary) -> Vector2:
	if story.active and actor.has("screen_position"):
		var pos: Array = actor.screen_position
		var field := play_rect()
		var scale := minf(field.size.x / 640.0, field.size.y / 480.0)
		return snap_to_raster(field.get_center() + (Vector2(pos[0], pos[1]) - Vector2(320, 240)) * scale)
	var world: Vector2 = animation_positions.get(actor.id, point(battle.pos(actor)))
	if story.active and actor.has("shadow_anchor"):
		world = Vector2(actor.shadow_anchor)
	return snap_to_raster(world * zoom + render_offset())

func actor_sprite_transform(actor: Dictionary, frame: Dictionary) -> Transform2D:
	var scale := Vector2(-zoom if visual_direction(actor) in [1, 3] else zoom, zoom)
	var frame_offset: Vector2 = frame.offset
	var anchor := snap_to_raster(actor_screen_position(actor) + frame_offset * scale)
	return Transform2D(Vector2(scale.x, 0.0), Vector2(0.0, scale.y), anchor)

func diamond(p:Vector2i,color:Color,outline:bool=false):
	if collecting_overlays:collected_overlays.append({"cell":p,"color":color,"outline":outline});return
	var center=screen_point(p)
	var vertices=PackedVector2Array([center+Vector2(0,-16)*zoom,center+Vector2(32,0)*zoom,center+Vector2(0,16)*zoom,center+Vector2(-32,0)*zoom])
	if outline:vertices.append(vertices[0]);draw_polyline(vertices,color,2.0)
	else:draw_colored_polygon(vertices,color)
func text_center(text:String,p:Vector2,sz:int,color:Color):
	var width=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	draw_string(font,p-Vector2(width/2,0),text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,color)
func draw_magic_aim(actor: Dictionary) -> void:
	var origin: Vector2i = battle.pos(actor)
	var shape := int(chosen_spell.shape)
	if shape not in [3, 4, 5]:
		for cell in battle.cells:
			if battle.magic_rules.aim_cell_allowed(origin, cell, chosen_spell):
				diamond(cell, Color(0.6, 0.4, 1.0, 0.20))
	elif shape in [3, 4]:
		diamond(origin, Color(0.73, 0.56, 1.0, 0.9), true)
	var center := pending if battle.cells.has(pending) else hover
	if not battle.cells.has(center):
		return
	var anchor: Dictionary = battle.magic_anchor(center, chosen_spell, actor)
	if not battle.can_cast(actor, anchor, chosen_spell):
		diamond(center, Color(1.0, 0.42, 0.52, 0.95), true)
		return
	if shape != 4:
		for cell in battle.magic_rules.affected_cells(actor, center, chosen_spell, origin):
			diamond(cell, Color(0.4, 1.0, 0.7, 0.22))
	for target in battle.magic_targets(actor, anchor, chosen_spell):
		diamond(battle.pos(target), Color(0.35, 1.0, 0.74, 0.95), true)
	diamond(center, Color("ffe4a0"), true)

func _draw():
	if map_texture==null:return
	# Extend the map-edge ground colour behind the full-screen battlefield.
	draw_rect(Rect2(Vector2.ZERO,size),Color("304532"))
	if terrain_entries.is_empty():
		draw_set_transform(render_offset(),0,Vector2(zoom,zoom));draw_texture(map_texture,Vector2.ZERO);draw_set_transform(Vector2.ZERO)
	var u=battle.by_id(selected)
	collected_overlays.clear();collecting_overlays=true
	if grid and not story.active:
		for p in battle.cells:diamond(p,Color(0.7,0.9,0.9,0.18),true)
	if not story.active and battle.result=="":
		# Crimson reads against both the ochre roads and the green fields.
		for c in threat_cache:
			diamond(c,Color(0.92,0.08,0.28,minf(0.24+0.08*(int(threat_cache[c])-1),0.48)));diamond(c,Color(1,0.36,0.46,0.55),true)
		var watched=enemy_range_at(hover)
		for c in watched.get("moves",{}):diamond(c,Color(1,0.78,0.2,0.34));diamond(c,Color(1,0.85,0.4,0.6),true)
		for c in watched.get("attack",{}):
			if not watched.moves.has(c):diamond(c,Color(0.92,0.08,0.28,0.38));diamond(c,Color(1,0.36,0.46,0.7),true)
	if not story.active and not busy and battle.phase=="blue" and battle.result=="" and not u.is_empty() and u.hp>0 and not u.waited:
		if mode in ["select","move"] and not u.moved:
			for p in movement_cache.costs:diamond(p,Color(0.2,0.75,1,0.28));diamond(p,Color(0.4,0.85,1,0.45),true)
		if mode=="magic" and not chosen_spell.is_empty() and not u.acted:
			draw_magic_aim(u)
		if mode=="attack" and not u.acted:
			for c in battle.cells:
				var d=battle.distance(battle.pos(u),c)
				if d>=1 and d<=u.reach and (u.reach==1 or c.x==u.x or c.y==u.y) and absi(int(battle.cells[c].height)-int(battle.cells[battle.pos(u)].height))<=4:diamond(c,Color(1,0.3,0.22,0.32))
	if mode!="magic" and battle.cells.has(pending):diamond(pending,Color("ffe4a0"),true)
	collecting_overlays=false
	var ordered=scene_units if story.active else battle.units.filter(func(u):return u.hp>0 or animation_states.has(u.id) or display_hp.get(u.id,0)>0);ordered.sort_custom(func(a,b):return a.x+a.y<b.x+b.y)
	var flight_index := projectile_sample_index()
	var flight_entry := {}
	if terrain_entries.is_empty():
		for command in collected_overlays:diamond(command.cell,command.color,command.outline)
		for v in ordered:draw_actor(v)
	else:
		var transient:Array=[]
		for command in collected_overlays:transient.append({"depth":float(command.cell.x+command.cell.y),"x":float(command.cell.x),"phase":0.5,"overlay":command,"draw_order":transient.size()})
		for v in ordered:
			var depth=float(animation_depths.get(v.id,v.x+v.y))
			if story.active and v.has("screen_position"):depth=100000
			transient.append({"depth":depth,"x":float(v.x),"phase":1,"actor":v,"draw_order":transient.size()})
		flight_entry = projectile_render_order(flight_index)
		if not flight_entry.is_empty():
			transient.append(flight_entry)
		transient.sort_custom(RenderOrder.less)
		for entry in RenderOrder.merge_sorted(visible_terrain(),transient):
			if entry.has("actor"):draw_actor(entry.actor)
			elif entry.has("overlay"):diamond(entry.overlay.cell,entry.overlay.color,entry.overlay.outline)
			elif entry.has("flight_index"):draw_projectile(entry.flight_index)
			else:draw_texture_rect_region(entry.texture,entry.screen_rect,entry.source)
	if not story.active and battle.result=="" and not u.is_empty():
		var selection := actor_screen_position(u)
		draw_arc(selection,27*zoom,0,TAU,48,Color("10202a"),7,true)
		draw_arc(selection,27*zoom,0,TAU,48,Color("ffe4a0"),3,true)
		draw_colored_polygon(PackedVector2Array([selection+Vector2(0,-12),selection+Vector2(-6,-21),selection+Vector2(6,-21)]),Color("ffe4a0"))
		if not busy and not enemy_turn_active and battle.phase=="blue" and mode!="magic":
			for target in attackable_targets(u):
				var mark=screen_point(battle.pos(target))
				draw_arc(mark,24*zoom,0,TAU,32,Color("22151a"),7,true)
				draw_arc(mark,24*zoom,0,TAU,32,Color("ff8a68"),3,true)
				text_center("공격 가능",mark+Vector2(0,35*zoom),14,Color("ffd2b5"))
	draw_magic_feedback()
	draw_particle_cloud()
	if flight_entry.is_empty():
		draw_projectile(flight_index)

	if not story.active and not busy and mode in ["select","move"] and not u.is_empty():
		var destination=pending if movement_cache.costs.has(pending) else hover
		if movement_cache.costs.has(destination):
			var path=PackedVector2Array();var p:Vector2i=destination;path.append(screen_point(p))
			while movement_cache.previous.has(p):p=movement_cache.previous[p];path.append(screen_point(p))
			if path.size()>1:
				path.reverse();draw_polyline(path,Color("10212c"),8,true);draw_polyline(path,Color("ffe3a0"),3,true)
				for step in range(1,path.size()):
					draw_circle(path[step],9,Color("10212c"));text_center(str(step),path[step]+Vector2(0,5),12,Color("ffe3a0"))
				text_center("이동 목적지",screen_point(destination)+Vector2(0,29),14,Color("ffe3a0"))
			diamond(destination,Color("ffe3a0"),true)

	if not story.active:
		draw_unit_readouts(ordered)

func visible_terrain() -> Array:
	var bounds := play_rect()
	var origin := render_offset()
	var key := [origin, zoom, bounds, raster_scale, raster_origin]
	if terrain_view_key!=key:
		terrain_view_key=key;terrain_view.clear()
		for entry in terrain_entries:
			var rect: Rect2 = entry.rect
			var pos := rect.position * zoom + origin
			if not Rect2(pos, rect.size * zoom).intersects(bounds.grow(1.0)):
				continue
			# Snap shared edges instead of rounding width/height independently.
			var corner := snap_to_raster(pos)
			var end := snap_to_raster(rect.end * zoom + origin)
			entry.screen_rect = Rect2(corner, end - corner)
			terrain_view.append(entry)
	return terrain_view

func ground_hit(mouse:Vector2) -> Vector2i:
	var best=Vector2i(-99,-99);var nearest=1.0
	var origin := render_offset()
	for p in battle.cells:
		if battle.cells[p].terrain==0:continue
		var center := snap_to_raster(point(p) * zoom + origin)
		var d=(mouse-center)/zoom;var distance=abs(d.x)/32+abs(d.y)/16
		if distance<nearest:nearest=distance;best=p
	return best
func hit(mouse:Vector2) -> Vector2i:
	# The explicit Move tool must reach tiles hidden beneath unit artwork.
	var ground=ground_hit(mouse)
	if mode == "magic" and not chosen_spell.is_empty() and battle.cells.has(ground):
		var caster: Dictionary = battle.by_id(selected)
		if not caster.is_empty():
			var shape := int(chosen_spell.shape)
			var supports_ground: bool = shape in [2, 3, 4, 5] or (shape == 1 and battle.magic_rules.radius(caster, chosen_spell) > 0)
			if supports_ground or int(chosen_spell.id) in [41, 64]:
				# Prefer a usable aim beneath overlapping unit art; other clicks can still pick sprites.
				var anchor: Dictionary = battle.magic_anchor(ground, chosen_spell, caster)
				if battle.can_cast(caster, anchor, chosen_spell):
					return ground
	var ground_unit=battle.unit_at(ground)
	if not ground_unit.is_empty() and not ground_unit.get("prop",false) and (ground_unit.team=="blue" or (mode=="attack" and ground_unit.team=="red")):return ground
	if ground_move_tool and mode=="move" and battle.cells.has(ground):return ground
	var ordered=battle.living();ordered.sort_custom(func(a,b):return a.x+a.y>b.x+b.y)
	for u in ordered:
		if not actor_visible(u) or u.get("prop",false) or u.team in ["effect","npc"]:continue
		var frame := visual_frame(u)
		if frame.is_empty():continue
		var tex: Texture2D = frame.texture
		# Sample the clicked pixel's centre so mirrored (negative-scale) sprites map to the same texel they draw.
		var local := actor_sprite_transform(u, frame).affine_inverse() * (mouse + Vector2(0.5, 0.5))
		if Rect2(Vector2.ZERO, tex.get_size()).has_point(local):
			if not sprite_hit_masks.has(tex):
				var mask=BitMap.new();mask.create_from_image_alpha(tex.get_image(),0.1);sprite_hit_masks[tex]=mask
			if sprite_hit_masks[tex].get_bitv(Vector2i(local)):return battle.pos(u)

	return ground

func change_zoom(value: float, anchor: Vector2, previous_offset: Vector2) -> void:
	if camera_tween and camera_tween.is_valid():
		camera_tween.kill()
	var anchored_world_point := (anchor - previous_offset) / zoom
	zoom = value
	offset = anchor - anchored_world_point * zoom
	if map_texture != null:
		clamp_camera()
	queue_redraw()

func zoom_at(factor: float, anchor: Vector2, from_gesture: bool = false) -> void:
	if not pixel_zoom_active():
		change_zoom(clampf(zoom * factor, 0.45, 2.4), anchor, offset)
		return
	if factor <= 0.0 or is_equal_approx(factor, 1.0):
		return
	var steps := 1 if factor > 1.0 else -1
	if from_gesture:
		const GESTURE_STEP := 0.14
		var now := Time.get_ticks_msec()
		if now - pixel_zoom_gesture_at > 250:
			pixel_zoom_gesture = 0.0
		pixel_zoom_gesture_at = now
		pixel_zoom_gesture += log(factor)
		steps = int(pixel_zoom_gesture / GESTURE_STEP)
		if steps == 0:
			return
		pixel_zoom_gesture -= float(steps) * GESTURE_STEP
	else:
		pixel_zoom_gesture = 0.0
		pixel_zoom_gesture_at = -1
	if pixel_zoom_overview and steps < 0:
		return
	var step := 0 if pixel_zoom_overview else roundi(zoom * raster_scale.x)
	pixel_zoom_overview = false
	change_zoom(pixel_zoom_value(step + steps), anchor, snap_to_raster(offset))

func _input(event):
	# Release outside the board must also end a drag or a pinch.
	if event is InputEventMouseButton and not event.pressed and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE]:call_deferred("release_pointer")
	elif event is InputEventScreenTouch and not event.pressed:call_deferred("release_touch",event.index)
func release_pointer():pointer_down=false
func release_touch(index:int):touch_points.erase(index)
func _notification(what):
	if what == NOTIFICATION_WM_DPI_CHANGE and screen_ready:
		update_raster_transform()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		pointer_down=false;pointer_dragged=false;touch_points.clear();queued_intent={}
	if what==NOTIFICATION_WM_GO_BACK_REQUEST:
		if story.active:return
		cancel_action()
func touch_gesture(event) -> bool:
	# Returns true when the event belongs to a multi-finger gesture and must not reach the mouse path.
	if event is InputEventScreenTouch:
		if event.pressed:
			touch_points[event.index]=event.position
			if touch_points.size()==1:touch_tap_started=Time.get_ticks_msec()
			if touch_points.size()==2:
				pointer_down=false;pointer_dragged=true
				var p=touch_points.values();pinch_distance=p[0].distance_to(p[1]);pinch_center=(p[0]+p[1])/2
				tap_start_distance=pinch_distance;tap_start_center=pinch_center
			return touch_points.size()>1
		var was_pair=touch_points.size()==2
		if was_pair and tap_start_distance>=0 and Time.get_ticks_msec()-touch_tap_started<300:
			var p=touch_points.values()
			if absf(p[0].distance_to(p[1])-tap_start_distance)<24 and ((p[0]+p[1])/2).distance_to(tap_start_center)<24:cancel_action()
		if was_pair:tap_start_distance=-1.0
		if was_pair:pinch_distance=0.0
		return was_pair
	if event is InputEventScreenDrag and touch_points.has(event.index):
		touch_points[event.index]=event.position
		if touch_points.size()!=2 or pinch_distance<=0:return false
		var p=touch_points.values();var distance=p[0].distance_to(p[1]);var center=(p[0]+p[1])/2
		if camera_tween and camera_tween.is_valid():camera_tween.kill()
		offset+=center-pinch_center;pinch_center=center
		if distance>8:zoom_at(distance/pinch_distance,center);pinch_distance=distance
		else:clamp_camera();queue_redraw()
		return true
	return false
func shortcut_key(event:InputEventKey) -> int:
	var physical=int(event.physical_keycode)
	if physical>=KEY_A and physical<=KEY_Z:return physical
	if physical>=KEY_0 and physical<=KEY_9:return physical
	return int(event.keycode)
func blocking_overlay_visible() -> bool:
	for overlay in [settings_panel,slots_panel,help_panel,menu_panel]:
		if overlay and overlay.visible:return true
	return false
func _unhandled_input(event):
	if title_panel and title_panel.visible:
		if event is InputEventKey and event.pressed and not event.echo and shortcut_key(event)==KEY_ESCAPE:close_overlay_panels()
		return
	if profile.touch and touch_gesture(event):return
	if story.active:
		# Settings/slots/help opened over a scene own the keyboard: Enter must not advance the dialogue behind them.
		if blocking_overlay_visible():
			if event is InputEventKey and event.pressed and not event.echo and shortcut_key(event)==KEY_ESCAPE:close_overlay_panels()
			return
		if profile.touch and event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed and story_panel.visible:advance_dialogue();return
		if event is InputEventKey and event.pressed and not event.echo:
			if shortcut_key(event) in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:advance_dialogue()
			elif shortcut_key(event)==KEY_H:show_dialogue_history()
			elif shortcut_key(event)==KEY_O and (event.meta_pressed or event.ctrl_pressed):load_action()
			elif shortcut_key(event)==KEY_COMMA and (event.meta_pressed or event.ctrl_pressed):open_settings()
			elif shortcut_key(event)==KEY_ESCAPE:
				if not close_overlay_panels():skip_story()
		return
	if blocking_overlay_visible():
		if event is InputEventKey and event.pressed and not event.echo:
			if shortcut_key(event)==KEY_ESCAPE:cancel_action()
			elif shortcut_key(event) in [KEY_F1,KEY_SLASH] and help_panel and help_panel.visible:toggle_help()
		return
	if autoplay or turn_dialog.visible or restart_dialog.visible:return
	if event is InputEventMouseButton:
		if event.device==-1 and not profile.touch:return # ignore touch-emulated mouse on desktop only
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
			if event.position.distance_to(pointer_start)>(18 if profile.touch else 14):pointer_dragged=true
			if pointer_dragged:
				if camera_tween and camera_tween.is_valid():camera_tween.kill()
				offset+=event.relative;clamp_camera();queue_redraw()
		else:hover=hit(event.position);update_hint();queue_redraw()
	elif event is InputEventPanGesture:
		offset-=event.delta*24;clamp_camera();queue_redraw()
	elif event is InputEventMagnifyGesture:zoom_at(event.factor,event.position,true)
	elif event is InputEventKey and event.pressed:
		var command=event.meta_pressed or event.ctrl_pressed
		if command:
			match shortcut_key(event):
				KEY_S:if not event.echo:save_action()
				KEY_O:if not event.echo:load_action()
				KEY_Z:if not event.echo:undo_action()
				KEY_COMMA:if not event.echo:open_settings()
				KEY_F:if event.ctrl_pressed and event.meta_pressed and not event.echo:toggle_fullscreen()
			return
		if shortcut_key(event) in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:
			offset+={KEY_UP:Vector2(0,36),KEY_DOWN:Vector2(0,-36),KEY_LEFT:Vector2(36,0),KEY_RIGHT:Vector2(-36,0)}[shortcut_key(event)];clamp_camera();queue_redraw();return
		if event.echo:return
		match shortcut_key(event):
			KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9:select_hero(shortcut_key(event)-KEY_0)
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
			KEY_G:toggle_grid()
			KEY_D:toggle_threat()
			KEY_L:toggle_journal()
			KEY_H:show_dialogue_history()
			KEY_F1,KEY_SLASH:toggle_help()
			KEY_EQUAL,KEY_PLUS:zoom_at(1.15,field_center())
			KEY_MINUS:zoom_at(1/1.15,field_center())
			KEY_ESCAPE:cancel_action()
			KEY_ENTER,KEY_KP_ENTER:confirm_pending()

func fit_map():
	if map_texture == null:
		return
	if camera_tween and camera_tween.is_valid():
		camera_tween.kill()
	var field := play_rect()
	var map_size := map_texture.get_size()
	zoom = minf(field.size.x / map_size.x, field.size.y / map_size.y)
	pixel_zoom_overview = false
	pixel_zoom_gesture = 0.0
	pixel_zoom_gesture_at = -1
	if pixel_zoom_active():
		var step := floori(zoom * raster_scale.x)
		# The complete map should still fit when the 1-pixel step is too large.
		pixel_zoom_overview = step < 1
		if not pixel_zoom_overview:
			zoom = pixel_zoom_value(step)
	offset = field.get_center() - map_size * zoom / 2.0
	queue_redraw()

func focus_party():
	var party=battle.living("blue");var sum=Vector2.ZERO
	if party.is_empty():return
	for u in party:sum+=point(battle.pos(u))
	camera_to(sum/party.size(),false)

func focus_selected():
	var u=battle.by_id(selected)
	if not u.is_empty():camera_to(point(battle.pos(u)))

func cell_click(p:Vector2i):
	if battle.cells.has(p) and queue_intent("cell",p):return
	if busy or enemy_turn_active:
		notice("적군 차례입니다. 전장 이동·확대는 가능합니다." if enemy_turn_active else "현재 동작을 마무리하고 있습니다.");return
	if battle.phase!="blue" or battle.result!="" or not battle.cells.has(p):return
	var target=battle.unit_at(p)
	var repeated=p==pending
	if mode=="magic" and not chosen_spell.is_empty():
		pending=p;refresh()
		if repeated and not confirm_button.disabled:confirm_pending()
		return
	if not target.is_empty() and target.team=="blue":select_hero(target.id);return
	if not target.is_empty() and target.team=="npc":
		pending=Vector2i(-99,-99);refresh();notice("%s · 중립 인물입니다."%target.name);return
	var u=battle.by_id(selected)
	if u.is_empty() or u.hp<=0:return
	if int(u.state)==7:notice("매혹 상태에서는 자동 행동합니다.");return
	if not target.is_empty() and target.team=="red":mode="attack";pending=p
	elif not u.moved and movement_cache.costs.has(p):mode="move";pending=p
	else:pending=Vector2i(-99,-99);notice("이동할 수 없는 칸입니다.")
	refresh()
	if repeated and battle.cells.has(pending) and not confirm_button.disabled:confirm_pending()
func confirm_pending():
	if busy or enemy_turn_active:notice("현재 동작이 끝나면 미리보기를 확인하고 확정해 주세요.");return
	if battle.phase!="blue" or battle.result!="":return
	if not battle.cells.has(pending):notice("이동할 칸이나 공격할 적을 먼저 선택하세요.");return
	if confirm_button.disabled:notice("현재 대상을 실행할 수 없습니다. 대상 안내를 확인하세요.");return
	busy=true
	var u=battle.by_id(selected);var p=pending;var target=battle.magic_anchor(p,chosen_spell,u) if mode=="magic" and not chosen_spell.is_empty() else battle.unit_at(p)
	pending=Vector2i(-99,-99)
	if mode=="magic" and not chosen_spell.is_empty():
		if not target.is_empty() and battle.can_cast(u,target,chosen_spell):
			await show_tt_group(u,battle.magic_targets(u,target,chosen_spell))
			if battle.cast_magic(u,target,chosen_spell):await animate_magic(u,target,chosen_spell)
			battle.discard_staged_checkpoint()
		else:notice("MP · 대상의 진영 · 사거리를 확인하세요.")
	elif not target.is_empty() and target.team=="red":
		if battle.can_attack(u,target) and not u.acted:await show_tt_encounter(u,target)
		prepare_projectile_heights()
		if battle.attack(u,target):await animate_attack(target,u)
		else:notice("사거리 또는 공격 완료 상태를 확인하세요.")
		battle.discard_staged_checkpoint()
	else:
		var start=screen_point(battle.pos(u));var path=battle.move(u,p)
		if not path.is_empty():await animate_move(u,start,path)
	mode=next_mode(u);ground_move_tool=false
	busy=false;refresh();notice(action_guidance(u));apply_queued_intent()
func original_tempo() -> bool:return settings.tempo=="original"
func presentation_speed() -> float:
	return play_speed*(Pacing.enemy_rate(original_tempo()) if enemy_turn_active else 1.0)
func animate_move(u:Dictionary,start:Vector2,path:Array):
	if original_tempo() and not autoplay and not verifying:
		await animate_move_original(u,start,path);return
	action_caption="%s · 이동 중"%u.name
	busy=true;animation_positions[u.id]=(start-offset)/zoom;refresh();ensure_visible(u)
	var current=animation_positions[u.id]
	var run_started=Time.get_ticks_msec()/1000.0
	var step_duration=0.025 if autoplay or verifying else Pacing.move_step(path.size(),presentation_speed())
	var previous_cell:Vector2i=path[0]
	var previous_depth=float(path[0].x+path[0].y)
	for d in battle.DIRS:
		var candidate:Vector2i=path[0]+d
		if point(candidate).distance_squared_to(current)<0.1:previous_cell=candidate;previous_depth=float(candidate.x+candidate.y);break
	for cell in path:
		var destination=point(cell)
		var direction=battle.face(previous_cell,cell)
		animation_states[u.id]={"action":"run","time":run_started,"direction":direction,"speed":presentation_speed()}
		var tween=create_tween();var from=current;var from_depth=previous_depth;var to_depth=float(cell.x+cell.y)
		tween.tween_method(func(t):animation_positions[u.id]=from.lerp(destination,t);animation_depths[u.id]=lerpf(from_depth,to_depth,t);queue_redraw(),0.0,1.0,step_duration)
		await tween.finished;current=destination;previous_cell=cell;previous_depth=float(cell.x+cell.y)
	animation_states.erase(u.id);animation_positions.erase(u.id);animation_depths.erase(u.id);busy=false;action_caption="";queue_redraw()

# Original map move: JUMP1, JUMP2 x2 rising 48 px, RUN1/RUN2 alternating per cell at APD speed with
# positions stepping only when a frame changes, DOWN2 x2, DOWN1. Flyers run without the jump.
# The camera centres on the sprite every frame, as the original does in its sequence mode.
func animate_move_original(u:Dictionary,start:Vector2,path:Array):
	action_caption="%s · 이동 중"%u.name
	busy=true;var current=(start-offset)/zoom;animation_positions[u.id]=current;refresh()
	# The start point went through raster snapping; take the nearest neighbour of path[0] as the origin
	# instead of an exact match, so the take-off faces the right way at any zoom.
	var previous_cell:Vector2i=path[0]+battle.DIRS[0];var best=INF
	for d in battle.DIRS:
		var candidate:Vector2i=path[0]+d;var gap=point(candidate).distance_squared_to(current)
		if gap<best:best=gap;previous_cell=candidate
	var previous_depth=float(previous_cell.x+previous_cell.y)
	var direction=battle.face(previous_cell,path[0])
	var has_jump=not animation_library.sequence(int(u.classId),"F.JUMP2",0).is_empty() and animation_library.definitions.get(str(int(u.classId)),{}).has("F.JUMP2")
	var cell_index=0
	for phase in Pacing.move_phases(path.size(),int(u.classId),has_jump):
		var destination=current;var to_depth=previous_depth;var cell:Vector2i=previous_cell
		if phase[4]:
			cell=path[cell_index];cell_index+=1;destination=point(cell);to_depth=float(cell.x+cell.y);direction=battle.face(previous_cell,cell)
		await play_move_phase(u,("F." if direction<2 else "B.")+str(phase[0]),direction,current,destination,previous_depth,to_depth,float(phase[2]),float(phase[3]),bool(phase[4]))
		current=destination;previous_cell=cell;previous_depth=to_depth
	animation_states.erase(u.id);animation_positions.erase(u.id);animation_depths.erase(u.id);busy=false;action_caption="";queue_redraw()
func play_move_phase(u:Dictionary,action:String,direction:int,from:Vector2,to:Vector2,from_depth:float,to_depth:float,lift_from:float,lift_to:float,moving:bool):
	var seq:Dictionary=animation_library.sequence(int(u.classId),action,direction)
	if seq.is_empty():seq=animation_library.sequence(int(u.classId),"run",direction)
	var speed=maxf(0.01,presentation_speed())
	var shown=Pacing.shown_time(seq,moving or lift_from!=lift_to)
	var started=Time.get_ticks_msec()/1000.0
	animation_states[u.id]={"action":action,"time":started,"direction":direction,"speed":speed,"locomotion":true}
	while true:
		var t=(Time.get_ticks_msec()/1000.0-started)*speed
		var fraction=1.0 if t>=shown else Pacing.stepped_fraction(seq,t)
		var lift=lerpf(lift_from,lift_to,fraction)
		animation_positions[u.id]=from.lerp(to,fraction)-Vector2(0,lift);animation_depths[u.id]=lerpf(from_depth,to_depth,fraction)
		offset=field_center()-animation_positions[u.id]*zoom;clamp_camera();queue_redraw()
		if t>=shown:break
		await get_tree().process_frame
func physical_reaction_action(target:Dictionary,attacker:Dictionary,marker:int,before:int) -> String:
	if target.hp<=0:return "dead"
	return ("F." if int(target.direction)<2 else "B.")+animation_library.damage_reaction(marker,int(target.direction)==int(attacker.direction),before-int(target.hp))
func start_attack_sound(unit:Dictionary):
	if autoplay or verifying or not animation_states.has(unit.id):return
	var state:Dictionary=animation_states[unit.id]
	battle_sfx.advance(state,animation_library.sequence(unit.classId,str(state.action),int(state.direction)),0.0)
func finish_attack_sound(unit:Dictionary):
	if autoplay or verifying or not animation_states.has(unit.id):return
	var state:Dictionary=animation_states[unit.id]
	var seq=animation_library.sequence(unit.classId,str(state.action),int(state.direction))
	battle_sfx.advance(state,seq,float(seq.get("duration",0)))
func animate_attack(target:Dictionary,attacker:Dictionary={}):
	if attacker.is_empty():attacker=battle.by_id(selected)
	action_caption="%s → %s · 공격 중"%[attacker.name,target.name]
	busy=true
	if int(attacker.reach)>1 and not battle.last_projectile.is_empty() and int(battle.last_projectile.hit_actor)!=0:target=battle.by_id(int(battle.last_projectile.hit_actor))
	var duration=animation_library.duration(attacker.classId,"attack",attacker.direction)
	var impacts=animation_library.event_times(attacker.classId,"attack",attacker.direction)
	var impact=float(impacts[0])
	var before=int(known_hp.get(target.id,target.hp))
	var marker_events=animation_library.sequence(attacker.classId,"attack",attacker.direction).get("events",[]).filter(func(e):return int(e.code) in [1,2,3,4])
	var reaction_action=physical_reaction_action(target,attacker,int(marker_events[0].code) if not marker_events.is_empty() else 2,before)
	var reaction=animation_library.duration(target.classId,reaction_action,target.direction)
	var attack_rate=Pacing.attack_speed(duration,float(impacts[-1]),reaction,presentation_speed(),original_tempo())
	if int(attacker.reach)>1 and not battle.last_projectile.is_empty():
		if int(battle.last_projectile.hit_actor)!=0:target=battle.by_id(int(battle.last_projectile.hit_actor))
		else:
			animation_states[attacker.id]={"sfx":true,"action":"attack","time":Time.get_ticks_msec()/1000.0,"direction":attacker.direction,"speed":attack_rate}
			start_attack_sound(attacker)
			await get_tree().create_timer(animation_library.event_time(attacker.classId,"attack",attacker.direction)/attack_rate).timeout
			await fly_projectile(attacker,target);finish_attack_sound(attacker);animation_states.erase(attacker.id);battle_sfx.stop_all();battle.flush_experience();await process_boss_defeat_event();busy=false;action_caption="";refresh();return
	before=int(known_hp.get(target.id,target.hp));display_hp[target.id]=before
	animation_states[attacker.id]={"sfx":true,"action":"attack","time":Time.get_ticks_msec()/1000.0,"direction":attacker.direction,"speed":attack_rate}
	start_attack_sound(attacker)
	ensure_visible(attacker);refresh()
	await get_tree().create_timer(0.025 if autoplay or verifying else maxf(0.001,impact)/attack_rate).timeout
	if int(attacker.reach)>1:await fly_projectile(attacker,target)
	display_hp.erase(target.id);flash_id=target.id
	animation_states[target.id]={"sfx":true,"action":reaction_action,"time":Time.get_ticks_msec()/1000.0,"direction":target.direction,"speed":attack_rate}
	start_attack_sound(target)
	var amount=before-int(target.hp)
	var original_result=original_tempo() and not autoplay and not verifying
	if not original_result:spawn_damage_label(target,amount)
	# The original marker collector schedules each reaction; multi-hit APDs keep later hits.
	var last_impact=impact;var marker_index=1
	for marker in impacts.slice(1):
		await get_tree().create_timer(0.01 if autoplay or verifying else maxf(0.001,float(marker)-last_impact)/attack_rate).timeout
		reaction_action=physical_reaction_action(target,attacker,int(marker_events[marker_index].code) if marker_index<marker_events.size() else 2,before);marker_index+=1
		reaction=animation_library.duration(target.classId,reaction_action,target.direction)
		animation_states[target.id]={"sfx":true,"action":reaction_action,"time":Time.get_ticks_msec()/1000.0,"direction":target.direction,"speed":attack_rate}
		start_attack_sound(target);flash_id=target.id;last_impact=float(marker)
	await get_tree().create_timer(0.04 if autoplay or verifying else maxf(0.001,duration-last_impact)/attack_rate).timeout
	finish_attack_sound(attacker);animation_states.erase(attacker.id)
	var remaining=reaction-(duration-last_impact)
	if remaining>0:await get_tree().create_timer(remaining/attack_rate).timeout
	if original_result:
		battle_sfx.stop_all() # the original releases battle buffers when the sequence ends
		await original_result_phase(attacker,target,amount)
	finish_attack_sound(target);animation_states.erase(target.id);target.erase("fade_level");flash_id=-1;battle_sfx.stop_all();battle.flush_experience();await process_boss_defeat_event();busy=false;action_caption="";refresh()

func spawn_damage_label(target:Dictionary,amount:int,duration:float=0.8):
	var damage_label=label_for("빗나감" if amount==0 else "−%d"%amount,28)
	damage_label.add_theme_color_override("font_color",Color("ffd980") if target.team=="red" else Color("ff9b83"));damage_label.add_theme_constant_override("outline_size",5);damage_label.add_theme_color_override("font_outline_color",Color("132630"))
	damage_label.add_to_group("farland_battle_floating")
	damage_label.position=(screen_point(battle.pos(target))-Vector2(24,88*zoom)) / hud_scale;damage_label.mouse_filter=Control.MOUSE_FILTER_IGNORE;ui_root.add_child(damage_label);ui_root.move_child(damage_label,0)
	var effect=create_tween();effect.set_parallel(true);effect.tween_property(damage_label,"position:y",damage_label.position.y-36,duration);effect.tween_property(damage_label,"modulate:a",0.0,duration);effect.chain().tween_callback(damage_label.queue_free)
# Original result phase (43c6e8): numbers after the whole sequence (800 ms, digits staggered
# 0/100/200 ms), a 1 s hold, an 8-step fade for generic units (characterId 10 or > 30) and,
# when an ally acted, the ~2 s EXP gauge.
func original_result_phase(attacker:Dictionary,target:Dictionary,amount:int):
	var speed=maxf(0.01,presentation_speed())
	var stagger=0.1*mini(str(absi(amount)).length()-1,2)
	spawn_damage_label(target,amount,Pacing.DAMAGE_POP/speed)
	await get_tree().create_timer((Pacing.DAMAGE_POP+stagger+Pacing.RESULT_HOLD)/speed).timeout
	if target.hp<=0 and Pacing.fades_on_death(int(target.get("characterId",0))):
		if not animation_states.has(target.id):animation_states[target.id]={"action":"dead","time":Time.get_ticks_msec()/1000.0,"direction":target.direction,"speed":speed}
		for step in range(1,10):
			target.fade_level=mini(step,8);queue_redraw()
			await get_tree().create_timer(Pacing.DEATH_FADE_STEP/speed).timeout
	if attacker.get("team","")=="blue":await show_exp_gauge(attacker,int(battle.pending_experience.get(attacker.id,0)),speed)
# Magic shares the original result phase: hold, fade of generic casualties, caster EXP gauge.
func original_magic_result(caster:Dictionary):
	var speed=maxf(0.01,presentation_speed())
	battle_sfx.stop_all()
	await get_tree().create_timer((Pacing.DAMAGE_POP+Pacing.RESULT_HOLD)/speed).timeout
	var fallen:=[]
	for r in battle.last_magic.get("targets",[]):
		var unit=battle.by_id(int(r.id))
		if not unit.is_empty() and unit.hp<=0 and Pacing.fades_on_death(int(unit.get("characterId",0))):fallen.append(unit)
	if not fallen.is_empty():
		for step in range(1,10):
			for unit in fallen:unit.fade_level=mini(step,8)
			queue_redraw();await get_tree().create_timer(Pacing.DEATH_FADE_STEP/speed).timeout
		for unit in fallen:unit.erase("fade_level")
	if caster.get("team","")=="blue":await show_exp_gauge(caster,int(battle.pending_experience.get(caster.id,0)),speed)
var exp_panel:PanelContainer
func show_exp_gauge(unit:Dictionary,gain:int,speed:float):
	if gain<=0:return
	if exp_panel==null:
		exp_panel=panel();exp_panel.add_theme_stylebox_override("panel",style("132a32f2","cfbf83",10))
		var row=HBoxContainer.new();row.add_theme_constant_override("separation",10);exp_panel.add_child(row)
		var name=label_for("",16);name.name="Name";row.add_child(name)
		var bar=ProgressBar.new();bar.name="Bar";bar.custom_minimum_size=Vector2(220,14);bar.show_percentage=false;bar.max_value=100;bar.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		bar.add_theme_stylebox_override("background",style("081c24","081c24",0));bar.add_theme_stylebox_override("fill",style("f0c75e","f0c75e",0));row.add_child(bar)
		var amount=label_for("",16);amount.name="Gain";row.add_child(amount)
	var row:HBoxContainer=exp_panel.get_child(0)
	(row.get_node("Name") as Label).text="%s  EXP"%unit.name;(row.get_node("Gain") as Label).text="+%d"%gain
	var bar:ProgressBar=row.get_node("Bar");var start=float(int(unit.get("exp",0))%100);bar.value=start
	exp_panel.reset_size();exp_panel.position=Vector2((ui_root.size.x-exp_panel.get_combined_minimum_size().x)/2,hero_card.position.y-exp_panel.get_combined_minimum_size().y-12)
	exp_panel.show();exp_panel.move_to_front()
	var tween=create_tween();tween.tween_property(bar,"value",minf(100,start+gain),Pacing.EXP_GAUGE/speed)
	await tween.finished
	exp_panel.hide()

func enemy_turn():
	queued_intent={}
	if busy or battle.result!="" or battle.phase!="blue":return
	busy=true;enemy_turn_active=true;pending=Vector2i(-99,-99);battle.begin_enemy();await process_boss_defeat_event();refresh()
	# Original STAGE record order, not agility initiative.
	for u in battle.living("red"):
		if battle.result!="":break
		await perform_ai_action(u)
	if battle.result!="":busy=false;enemy_turn_active=false;refresh();return
	battle.begin_player();await process_boss_defeat_event()
	for charmed in battle.living("blue"):
		if battle.result != "":
			break
		if int(charmed.state)==7:await perform_ai_action(charmed)
	busy = false
	enemy_turn_active = false
	if battle.result != "":
		refresh()
		return
	reset_battle_selection(selected)
	refresh()
	var actor: Dictionary = battle.by_id(selected)
	if not actor.is_empty():
		ensure_visible(actor)
	notice("아군 차례입니다. " + ("위쪽 아군 버튼" if profile.touch else "Tab") + "으로 행동할 아군을 선택하세요.")
func restart():
	if busy:return
	if not map_available(battle_map(battle.stage_no)) or not battle.use_stage(battle.stage_no, carried_party if battle.stage_no > 1 else []):
		notice("현재 전투의 데이터를 열 수 없습니다.")
		return
	set_scene_map(battle_map(battle.stage_no));selected=1;pending=Vector2i(-99,-99);mode="select";set_default_zoom(1.45 if battle.stage_no == 1 else 1.35);result_panel.hide();menu_panel.hide();journal_panel.hide();focus_party();refresh()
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

func attackable_targets(u:Dictionary) -> Array:
	if u.is_empty() or u.hp<=0 or u.acted or u.waited:return []
	return battle.living("red").filter(func(target):return battle.can_attack(u,target))
func action_guidance(u:Dictionary) -> String:
	if u.is_empty() or u.hp<=0:return "Tab으로 행동할 아군을 선택하세요."
	if u.waited or (u.moved and u.acted):return "%s 행동 완료 · Tab 다음 아군 · Space 턴 종료"%u.name
	if u.acted:return "%s 공격 완료 · 파란 칸을 눌러 남은 이동 · W 대기"%u.name
	if u.moved:
		return "%s 이동 완료 · 표시된 적 클릭 → 재클릭/Enter 공격 · S 마법"%u.name if not attackable_targets(u).is_empty() else "%s 이동 완료 · 일반 공격 대상 없음 · S 마법 확인 / W 대기 / Tab 다른 아군"%u.name
	return "%s 선택 · 파란 칸 클릭 → 경로 확인 → 재클릭/Enter 이동 · 적 클릭으로 먼저 공격 가능"%u.name
func opening_battle_guidance(u:Dictionary) -> String:
	return "첫 전투 · "+action_guidance(u)
func update_hint():
	if hint_label==null:return
	if story.active and story_caption:
		story_caption.text=story_heading(story.chapter,story.part)+(" · "+notice_text if Time.get_ticks_msec()<notice_until else "")
	var text=action_guidance(battle.by_id(selected))
	if battle.result!="":text="전투가 끝났습니다. 전장을 둘러보거나 다시 시작할 수 있습니다."
	elif busy:text=(action_caption if not action_caption.is_empty() else "적군 행동 중…" if battle.phase=="red" else "행동 중…")+(" · 다음 선택 예약됨" if not queued_intent.is_empty() else "")
	elif Time.get_ticks_msec()<notice_until:text=notice_text
	elif mode == "magic" and not chosen_spell.is_empty():
		var caster: Dictionary = battle.by_id(selected)
		var center := pending if battle.cells.has(pending) else hover
		text = "%s · %s" % [chosen_spell.name, "칸을 탭해 확인" if profile.touch else "칸을 클릭해 확인 · Esc 취소"]
		if not caster.is_empty() and battle.cells.has(center):
			var anchor: Dictionary = battle.magic_anchor(center, chosen_spell, caster)
			if not battle.can_cast(caster, anchor, chosen_spell):
				text = "%s · 이 칸에는 시전할 수 없습니다." % chosen_spell.name
			elif center == pending:
				text = "%s · %s" % [chosen_spell.name, "다시 탭하여 확정" if profile.touch else "재클릭 / Enter 확정 · Esc 취소"]
	elif battle.cells.has(pending):text="같은 칸 다시 탭 또는 확정 · 뒤로 가기로 취소" if profile.touch else "같은 칸 재클릭 / Enter 확정 · Esc / 우클릭 취소"
	elif movement_cache.get("costs",{}).has(hover) and mode=="move":text="이동 비용 %d / %d · %s해서 경로 확인"%[movement_cache.costs[hover],battle.by_id(selected).mov*4,("탭" if profile.touch else "클릭")]
	else:
		var target=battle.unit_at(hover);var u=battle.by_id(selected)
		if not target.is_empty() and target.team=="red" and not u.is_empty():text="%s HP%d/%d · 예상 피해 %d · %s"%[target.name,target.hp,target.max,battle.damage(u,target),"공격 가능" if battle.can_attack(u,target) and not u.acted else "공격 불가"]
	if first_battle_banner:
		first_battle_banner.visible=not profile.touch and not story.active and not busy and not enemy_turn_active and battle.stage_no==1 and battle.round_no==1 and battle.result=="" and not (title_panel and title_panel.visible)
		first_battle_banner.text=opening_battle_guidance(battle.by_id(selected))
		first_battle_banner.position=Vector2(24, play_rect().position.y / hud_scale + 8)
		first_battle_banner.size=Vector2(maxf(200,size.x-48),58)
	hint_label.text=text
func notice(text:String):notice_text=text;notice_until=Time.get_ticks_msec()+3000;update_hint()
func _process(delta:float):
	update_story_av()
	update_scene_fades()
	if screen_ready:battle.defer_experience=true
	if screen_ready and not story.active and effect_cloud.is_empty():battle.original_random(0) # 426292 idle/frame pump
	update_quake_view()
	update_battle_sfx()
	if story_skip:story_skip.visible=story.active and not story_panel.visible and not story.skipping
	if effect_cloud.has("init") and int(effect_cloud.init.spell)==12 and (Time.get_ticks_msec()/1000.0-float(effect_cloud.time))*float(effect_cloud.get("speed",play_speed))>=4:battle.original_random(0) # Blizzard phase-one pump
	if effect_cloud.has("runtime"):
		var ms=int((Time.get_ticks_msec()/1000.0-float(effect_cloud.time))*1000*float(effect_cloud.get("speed",play_speed)))
		effect_callbacks.update(battle,effect_cloud.runtime,ms,animation_library,int(effect_cloud.classId))
	if story.active and scene_camera.active:
		var center=(play_rect().get_center()-offset)/zoom
		var half=play_rect().size/(2*zoom)
		var low=Vector2(minf(half.x,map_texture.get_width()/2.0),minf(half.y,map_texture.get_height()/2.0))
		var high=Vector2(maxf(low.x,map_texture.get_width()-half.x),maxf(low.y,map_texture.get_height()-half.y))
		center=scene_camera.advance(center,delta,Rect2(low,high-low));offset=play_rect().get_center()-center*zoom

	if screen_ready:update_hint();queue_redraw()
func update_battle_sfx():
	if autoplay or verifying or story.skipping:return
	var now=Time.get_ticks_msec()/1000.0
	for id in animation_states:
		var state:Dictionary=animation_states[id]
		if not state.get("sfx",false):continue
		var u=battle.by_id(int(id))
		if u.is_empty():continue
		var seq=animation_library.sequence(u.classId,str(state.get("action","idle")),visual_direction(u))
		battle_sfx.advance(state,seq,(now-float(state.get("time",0)))*float(state.get("speed",1)))
func cancel_action():
	queued_intent={}
	if result_panel.visible:result_panel.hide();return
	if close_overlay_panels():return
	if help_panel.visible:help_panel.hide();return
	if menu_panel.visible:menu_panel.hide();return
	if journal_panel.visible:journal_panel.hide();return
	pending=Vector2i(-99,-99);mode="select";ground_move_tool=false;refresh()
func cycle_hero(direction:int):
	if queue_intent("cycle",direction):return
	if busy or enemy_turn_active:return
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
func slot_file(slot:int) -> String:
	if save_base.is_empty():save_base=battle.save_path
	return battle.slot_path(slot,save_base)
func save_action():save_to_slot(save_slot)
func load_action():load_from_slot(save_slot)
func save_to_slot(slot:int):
	if story.active:notice("이벤트가 끝난 뒤 저장할 수 있습니다.");return
	if busy:notice("행동이 끝난 뒤 저장할 수 있습니다.");return
	battle.save_path=slot_file(slot)
	if battle.save_game():
		save_slot=slot;remember();notice("슬롯 %d에 저장했습니다. %s로 불러올 수 있습니다."%[slot,"메뉴" if profile.touch else "⌘O"])
	else:notice("현재는 저장할 수 없습니다.")
	refresh_slots();refresh()
func load_from_slot(slot:int):
	if busy:
		return
	if not load_battle_path(slot_file(slot)):
		notice("슬롯 %d의 전투를 불러올 수 없습니다." % slot)
		return
	save_slot = slot
	remember()
	notice("슬롯 %d의 전투를 불러왔습니다." % slot)

func remember_story_resume(chapter:int,part:String) -> void:
	# Detached test fixtures are never in the tree: they must not write the player's user:// data.
	if verifying or is_verify_run() or not is_inside_tree():return
	if not campaign_checkpoint.store_story(chapter,part,carried_party):push_warning("이야기 진행 지점을 저장할 수 없습니다.")
func load_story_resume() -> void:
	if busy:return
	var resume:Dictionary=campaign_checkpoint.load_story()
	if resume.is_empty() or not can_enter_chapter(int(resume.chapter)):
		notice("이야기 진행 지점을 불러올 수 없습니다.");return
	title_panel.hide();slots_panel.hide();clear_story_scene();reset_story_av()
	carried_party=(resume.party as Array).duplicate(true)
	start_story(int(resume.chapter),str(resume.part))
func load_campaign_checkpoint() -> void:
	if busy:
		return
	if load_battle_path(CampaignCheckpoint.PATH):
		notice(chapter_title(battle.stage_no) + " 시작 지점을 불러왔습니다.")
	else:
		notice("마지막 장 시작 지점을 불러올 수 없습니다.")

func load_battle_path(path: String) -> bool:
	if busy:
		return false
	var summary: Dictionary = battle.slot_summary(path)
	if summary.is_empty() or summary.has("broken") or not can_enter_chapter(int(summary.stage)):
		return false
	var previous_path: String = battle.save_path
	battle.save_path = path
	var loaded: bool = battle.load_game()
	battle.save_path = previous_path
	if not loaded:
		return false

	story_token += 1
	clear_story_scene()
	story_running = false
	reset_story_av()
	resume_battle_bgm(battle.stage_no)
	slots_panel.hide()
	title_panel.hide()
	# Saves record the party carried into the battle; older saves fall back to the saved units.
	if not battle.start_party.is_empty() or battle.stage_no <= 1:
		carried_party = battle.start_party.duplicate(true)
	else:
		carried_party = battle.units.filter(func(u): return u.team == "blue").duplicate(true)
	set_scene_map(battle_map(battle.stage_no))
	reset_battle_selection(selected)
	menu_panel.hide()
	result_panel.hide()
	refresh()
	focus_selected()
	return true

func campaign_checkpoint_summary() -> Dictionary:
	var summary: Dictionary = battle.slot_summary(CampaignCheckpoint.PATH)
	return {} if summary.has("broken") else summary
func stage_title(stage:int) -> String:return chapter_title(stage)
const ORDINALS:=["첫","두 번째","세 번째","네 번째","다섯 번째","여섯 번째","일곱 번째","여덟 번째","아홉 번째","열 번째","열한 번째","열두 번째","열세 번째"]
func chapter_title(chapter:int) -> String:
	if chapter>=1 and chapter<=ORDINALS.size():return ORDINALS[chapter-1]+" 전투"
	return "%d번째 전투"%chapter
func has_battle(chapter:int) -> bool:return campaign.battles.has(str(chapter))
func battle_map(chapter:int) -> int:return int(campaign.battles.get(str(chapter),{}).get("map",chapter))
func next_chapter(chapter:int) -> int:
	var chapters:Array=campaign.chapters.map(func(c):return int(c))
	var index=chapters.find(chapter)
	return chapters[index+1] if index>=0 and index+1<chapters.size() else -1

func is_final_chapter(chapter: int) -> bool:
	var chapters: Array = campaign.chapters
	return not chapters.is_empty() and int(chapters.back()) == chapter

func authored_story_pages(chapter: int, phase: String) -> Array:
	return Battle.CampaignAdditions.pages(battle.campaign_additions.chapter(chapter).get(phase))

func has_chapter_outro(chapter: int) -> bool:
	var sequence: Array = story.phase_nodes(chapter, "complete")
	return sequence.any(func(node): return node.get("type", "end") != "end") or not authored_story_pages(chapter, "outro").is_empty()

func can_enter_chapter(chapter: int) -> bool:
	if has_battle(chapter):
		var stage: Dictionary = Battle.read_stage_file(chapter)
		return Battle.is_battle_data(stage) and map_available(battle_map(chapter))
	return not story.phase_nodes(chapter, "begin").is_empty() or not authored_story_pages(chapter, "intro").is_empty()

func map_texture_path(number: int) -> String:
	return "res://map.png" if number == 1 else "res://stages/map%02d.png" % number

func map_available(number: int) -> bool:
	return ResourceLoader.exists(map_texture_path(number), "Texture2D") and not Battle.read_stage_file(number).is_empty()
func slot_text(slot:int) -> String:
	var info=battle.slot_summary(slot_file(slot))
	var mark=" ●" if slot==save_slot else ""
	if info.is_empty():return "슬롯 %d%s · 비어 있음"%[slot,mark]
	if info.has("broken"):return "슬롯 %d%s · 읽을 수 없는 파일"%[slot,mark]
	var when="시간 기록 없음"
	if int(info.saved_at)>0:
		var t=Time.get_datetime_dict_from_unix_time(int(info.saved_at)+int(Time.get_time_zone_from_system().bias)*60)
		when="%04d-%02d-%02d %02d:%02d"%[t.year,t.month,t.day,t.hour,t.minute]
	return "슬롯 %d%s · %s %d턴 · %s\n%s"%[slot,mark,stage_title(int(info.stage)),int(info.round),when,", ".join(info.party)]
# Title screen: original TITLE.BMP art with continue / new game / load / settings / quit.
func build_title():
	title_panel=Control.new();title_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);title_panel.mouse_filter=Control.MOUSE_FILTER_STOP;ui_root.add_child(title_panel)
	var backdrop=ColorRect.new();backdrop.color=Color("120e0a");backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);title_panel.add_child(backdrop)
	var art=TextureRect.new();art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists("res://ui/title.png"):art.texture=load("res://ui/title.png")
	title_panel.add_child(art)
	title_buttons=HBoxContainer.new();title_buttons.add_theme_constant_override("separation",12);title_panel.add_child(title_buttons)
	var version=label_for(profile.title(),14);version.modulate=Color(1,1,1,0.75);version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT);version.grow_horizontal=Control.GROW_DIRECTION_BEGIN;version.grow_vertical=Control.GROW_DIRECTION_BEGIN;version.position-=Vector2(16,12);title_panel.add_child(version)
	title_panel.hide()
func place_title_buttons():
	if title_buttons==null:return
	title_buttons.size=title_buttons.get_combined_minimum_size()
	var safe := hud_safe_rect()
	title_buttons.position=Vector2((ui_root.size.x-title_buttons.size.x)/2,safe.end.y-title_buttons.size.y-(24 if profile.is_phone() else 48))
func latest_slot() -> int:
	var best=-1;var newest=-1
	for slot in range(1,battle.SAVE_SLOTS+1):
		var info=battle.slot_summary(slot_file(slot))
		if info.is_empty() or info.has("broken"):continue
		if int(info.saved_at)>newest:newest=int(info.saved_at);best=slot
	return best
func show_title():
	if busy:return
	reset_story_av()
	story_token+=1;story.active=false;story.skipping=false;story_running=false;story_panel.hide();story_caption.hide();scene_units.clear();animation_states.clear()
	loop_sound=false;story_audio.stop();story_sfx.stop();battle_sfx.stop_all()
	for overlay in [menu_panel,slots_panel,settings_panel,help_panel,journal_panel,result_panel,target_panel]:overlay.hide()
	gameover_rect.hide();set_battle_ui(false)
	for child in title_buttons.get_children():title_buttons.remove_child(child);child.queue_free()
	var continue_slot=latest_slot()
	var items=[]
	var manual: Dictionary = battle.slot_summary(slot_file(continue_slot)) if continue_slot > 0 else {}
	var checkpoint := campaign_checkpoint_summary()
	var resume: Dictionary = campaign_checkpoint.load_story()
	var resume_time := int(resume.get("saved_at", -1))
	if not resume.is_empty() and resume_time > int(manual.get("saved_at", -1)) and resume_time > int(checkpoint.get("saved_at", -1)):
		items.append(["이어하기 · " + chapter_title(int(resume.chapter)) + (" 승리 후" if resume.part == "complete" else " 도입"), load_story_resume, true])
	elif not checkpoint.is_empty() and int(checkpoint.saved_at) > int(manual.get("saved_at", -1)):
		items.append(["이어하기 · " + chapter_title(int(checkpoint.stage)), load_campaign_checkpoint, true])
	elif not manual.is_empty():
		var caption := "이어하기 · %s %d턴" % [chapter_title(int(manual.stage)), int(manual.round)]
		items.append([caption, load_from_slot.bind(continue_slot), true])
	items.append(["새 게임",func():title_panel.hide();start_new_game(),items.is_empty()])
	items.append(["불러오기",open_slots,false])
	items.append(["설정",open_settings,false])
	if not profile.is_mobile():items.append(["종료",func():get_tree().quit(),false])
	for item in items:
		var b=button(item[0],item[1],title_buttons,item[2]);b.custom_minimum_size=Vector2(150 if not profile.is_phone() else 120,56 if not profile.is_phone() else 46)
	title_panel.show();title_panel.move_to_front();place_title_buttons()
func build_slots_panel():
	slots_panel=panel();var v=VBoxContainer.new();v.add_theme_constant_override("separation",10);slots_panel.add_child(v)
	v.add_child(label_for("저장 슬롯",24))
	var scroll=ScrollContainer.new();scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;v.add_child(scroll)
	slots_box=VBoxContainer.new();slots_box.size_flags_horizontal=Control.SIZE_EXPAND_FILL;slots_box.add_theme_constant_override("separation",8);scroll.add_child(slots_box)
	button(profile.caption("닫기","Esc"),func():slots_panel.hide(),v);slots_panel.hide()
func refresh_slots():
	if slots_box==null or not slots_panel.visible:return
	for child in slots_box.get_children():slots_box.remove_child(child);child.queue_free()
	var checkpoint := campaign_checkpoint_summary()
	if not checkpoint.is_empty():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		slots_box.add_child(row)
		var text := label_for("자동 기록 · " + chapter_title(int(checkpoint.stage)), 16)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(text)
		var checkpoint_button := button("장 시작부터", load_campaign_checkpoint, row)
		checkpoint_button.disabled = busy
	for slot in range(1,battle.SAVE_SLOTS+1):
		var row=HBoxContainer.new();row.add_theme_constant_override("separation",8);slots_box.add_child(row)
		var text=label_for(slot_text(slot),15 if profile.is_phone() else 16);text.size_flags_horizontal=Control.SIZE_EXPAND_FILL;text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;text.custom_minimum_size.x=260 if profile.is_phone() else 380;row.add_child(text)
		var n=slot
		var save_button=button("저장",func():save_to_slot(n),row);save_button.disabled=story.active or busy or battle.phase!="blue" or battle.result!=""
		var load_button=button("불러오기",func():load_from_slot(n),row);load_button.disabled=busy or battle.slot_summary(slot_file(n)).is_empty()
func open_slots():
	menu_panel.hide();settings_panel.hide();help_panel.hide();slots_panel.show();slots_panel.move_to_front();refresh_slots()
func build_settings_panel():
	settings_panel=panel();var v=VBoxContainer.new();v.add_theme_constant_override("separation",12);settings_panel.add_child(v)
	v.add_child(label_for("설정",24))
	for entry in [["sfx","효과음"],["music","배경음·환경음"]]:
		var row=HBoxContainer.new();row.add_theme_constant_override("separation",12);v.add_child(row)
		var name_label=label_for(entry[1],17);name_label.custom_minimum_size.x=130;row.add_child(name_label)
		var slider=HSlider.new();slider.min_value=0;slider.max_value=100;slider.step=5;slider.size_flags_horizontal=Control.SIZE_EXPAND_FILL;slider.custom_minimum_size=Vector2(200,32);slider.focus_mode=Control.FOCUS_NONE;row.add_child(slider)
		var value_label=label_for("",17);value_label.custom_minimum_size.x=56;row.add_child(value_label)
		var key=entry[0]
		slider.value_changed.connect(func(value):
			value_label.text="%d%%"%int(value)
			if key=="sfx":settings.sfx_volume=value/100.0
			else:settings.music_volume=value/100.0
			settings.apply_audio();remember())
		settings_widgets[key]=slider;settings_widgets[key+"_label"]=value_label
	var speed_row=HBoxContainer.new();speed_row.add_theme_constant_override("separation",12);v.add_child(speed_row)
	var speed_label=label_for(profile.caption("전투 속도","T"),17);speed_label.custom_minimum_size.x=130;speed_row.add_child(speed_label)
	var speeds=OptionButton.new();speeds.focus_mode=Control.FOCUS_NONE;speeds.custom_minimum_size=Vector2(120,40)
	for factor in settings.SPEEDS:speeds.add_item("×%d"%int(factor))
	speeds.item_selected.connect(func(index):play_speed=float(settings.SPEEDS[index]);remember();refresh())
	speed_row.add_child(speeds);settings_widgets.speed=speeds
	var tempo_row=HBoxContainer.new();tempo_row.add_theme_constant_override("separation",12);v.add_child(tempo_row)
	var tempo_label=label_for("연출 템포",17);tempo_label.custom_minimum_size.x=130;tempo_row.add_child(tempo_label)
	var tempos=OptionButton.new();tempos.focus_mode=Control.FOCUS_NONE;tempos.custom_minimum_size=Vector2(160,40)
	tempos.add_item("원작");tempos.add_item("빠르게")
	tempos.tooltip_text="원작: 점프 이동·결과 표시·EXP 게이지를 원작 시간대로. 빠르게: 이동과 연출을 줄여 진행."
	tempos.item_selected.connect(func(index):settings.tempo=Settings.TEMPOS[index];remember())
	tempo_row.add_child(tempos);settings_widgets.tempo=tempos
	if profile.os_name == "macOS" and not profile.is_mobile():
		var pixel := CheckButton.new()
		pixel.text = "전장 정수 배율"
		pixel.tooltip_text = "확대할 때 지도와 캐릭터의 픽셀을 화면 픽셀의 정수 배율에 맞춥니다."
		pixel.focus_mode = Control.FOCUS_NONE
		pixel.add_theme_font_size_override("font_size", 17)
		pixel.toggled.connect(func(enabled: bool):
			settings.pixel_zoom = enabled
			apply_pixel_zoom_setting()
			remember())
		v.add_child(pixel)
		settings_widgets.pixel_zoom = pixel

		var hud_row := HBoxContainer.new()
		hud_row.add_theme_constant_override("separation", 12)
		v.add_child(hud_row)
		var hud_label := label_for("게임 UI 크기", 17)
		hud_label.custom_minimum_size.x = 130
		hud_row.add_child(hud_label)
		var hud_sizes := OptionButton.new()
		hud_sizes.focus_mode = Control.FOCUS_NONE
		hud_sizes.custom_minimum_size = Vector2(120, 40)
		for percent: int in Settings.HUD_SIZES:
			hud_sizes.add_item("%d%%" % percent, percent)
		hud_sizes.item_selected.connect(func(index: int): set_hud_size(hud_sizes.get_item_id(index)))
		hud_row.add_child(hud_sizes)
		settings_widgets.hud_size = hud_sizes
	for entry in [["grid","격자 표시 · G"],["threat","적 위협 범위 · D"]]:
		var check=CheckButton.new();check.text=entry[1] if not profile.touch else entry[1].get_slice(" · ",0);check.focus_mode=Control.FOCUS_NONE;check.add_theme_font_size_override("font_size",17);v.add_child(check)
		var key=entry[0]
		check.toggled.connect(func(on):
			if key=="grid":grid=on
			else:threat_view=on
			remember();refresh())
		settings_widgets[key]=check
	var note=label_for("설정은 이 기기에 저장되며 전투 규칙에는 영향을 주지 않습니다.",14);note.modulate=Color("b2d2d7");note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;note.custom_minimum_size.x=300 if profile.is_phone() else 480;v.add_child(note)
	button(profile.caption("닫기","Esc"),func():settings_panel.hide(),v);settings_panel.hide()
	sync_settings_widgets()
func sync_settings_widgets():
	if settings_widgets.is_empty():return
	settings_widgets.sfx.set_value_no_signal(roundf(settings.sfx_volume*100));settings_widgets.sfx_label.text="%d%%"%int(roundf(settings.sfx_volume*100))
	settings_widgets.music.set_value_no_signal(roundf(settings.music_volume*100));settings_widgets.music_label.text="%d%%"%int(roundf(settings.music_volume*100))
	settings_widgets.speed.select(maxi(0,settings.SPEEDS.find(play_speed)))
	settings_widgets.tempo.select(maxi(0,Settings.TEMPOS.find(settings.tempo)))
	settings_widgets.grid.set_pressed_no_signal(grid);settings_widgets.threat.set_pressed_no_signal(threat_view)
	if settings_widgets.has("pixel_zoom"):
		settings_widgets.pixel_zoom.set_pressed_no_signal(settings.pixel_zoom)
		settings_widgets.hud_size.select(Settings.HUD_SIZES.find(settings.hud_size))

func set_hud_size(percent: int) -> void:
	if percent not in Settings.HUD_SIZES:
		return
	var center := (field_center() - offset) / zoom
	settings.hud_size = percent
	layout_ui()
	if pixel_zoom_overview:
		fit_map()
	else:
		camera_to(center, false)
	remember()

func open_settings():
	menu_panel.hide();slots_panel.hide();help_panel.hide();sync_settings_widgets();settings_panel.show();settings_panel.move_to_front()
func close_overlay_panels() -> bool:
	for overlay in [settings_panel,slots_panel]:
		if overlay and overlay.visible:overlay.hide();return true
	return false
func is_verify_run() -> bool:return Array(OS.get_cmdline_user_args()).any(func(a):return a.begins_with("--verify"))
func remember():
	if verifying or is_verify_run():return
	settings.speed=play_speed;settings.grid=grid;settings.threat=threat_view;settings.slot=save_slot;settings.save()
func toggle_grid():grid=not grid;remember();sync_settings_widgets();queue_redraw()
func toggle_threat():
	threat_view=not threat_view;remember();sync_settings_widgets();refresh()
	notice("적 위협 범위 표시: "+("켬 · 적이 다음 차례에 공격할 수 있는 칸" if threat_view else "끔"))
# Hovered enemy's movement/attack forecast, cached per unit position and turn.
func enemy_range_at(cell:Vector2i) -> Dictionary:
	if busy or story.active or not battle.cells.has(cell) or mode in ["attack","magic"]:return {}
	var e=battle.unit_at(cell)
	if e.is_empty() or e.team!="red":return {}
	var key="%d@%s#%d%s"%[e.id,str(battle.pos(e)),battle.round_no,battle.phase]
	if key!=hover_threat_key:hover_threat=battle.unit_threat(e);hover_threat_key=key
	return hover_threat
# macOS menu bar. Labels show shortcuts as text only: no key equivalents, so key handling stays in one place.
func build_native_menu():
	if profile.is_mobile() or is_verify_run() or DisplayServer.get_name()=="headless":return
	if not NativeMenu.has_feature(NativeMenu.FEATURE_GLOBAL_MENU):return
	var main_menu=NativeMenu.get_system_menu(NativeMenu.MAIN_MENU_ID)
	var groups=[
		["게임",[["타이틀 화면",show_title,true],["새 게임 · 서장부터",start_new_game,false],[],["저장  ⌘S",save_action,false],["불러오기  ⌘O",load_action,true],["저장 슬롯…",open_slots,true],[],["설정…  ⌘,",open_settings,true],["처음부터",request_restart,false]]],
		["보기",[["전체 지도  M",fit_map,false],["아군 위치로",focus_party,false],["선택 유닛 보기  F",focus_selected,false],[],["격자  G",toggle_grid,false],["적 위협 범위  D",toggle_threat,false],["전투 기록  L",toggle_journal,false],[],["전체 화면  ⌃⌘F",toggle_fullscreen,true]]],
		["전투",[["이동  V",func():set_mode("move"),false],["공격  A",func():set_mode("attack"),false],["마법·특수기  S",open_magic_menu,false],["대기  W",wait_selected,false],["회전  R",rotate_selected,false],[],["되돌리기  ⌘Z",undo_action,false],["턴 종료  Space",request_end_turn,false],[],["전투 속도 전환  T",cycle_speed,false]]],
		["도움말",[["조작 안내  ?",toggle_help,true]]],
	]
	for group in groups:
		var menu=NativeMenu.create_menu()
		for item in group[1]:
			if item.is_empty():NativeMenu.add_separator(menu);continue
			var action:Callable=item[1];var during_story:bool=item[2]
			NativeMenu.add_item(menu,item[0],func(_tag):menu_action(action,during_story))
		NativeMenu.add_submenu_item(main_menu,group[0],menu)
func menu_action(action:Callable,during_story:bool):
	if autoplay or turn_dialog.visible or restart_dialog.visible:return
	# The title screen covers a dormant battle: only screen-level items and New Game may run.
	if title_panel and title_panel.visible and not during_story and action!=Callable(self,"start_new_game"):notice("타이틀 화면에서는 사용할 수 없습니다.");return
	if story.active and not during_story:notice("이야기 장면에서는 사용할 수 없습니다.");return
	action.call()
func toggle_journal():journal_panel.visible=not journal_panel.visible;menu_panel.hide()
func toggle_help():help_panel.visible=not help_panel.visible;menu_panel.hide()
func toggle_fullscreen():
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
	menu_panel.hide()
func request_restart():
	if not busy:menu_panel.hide();restart_dialog.title=chapter_title(battle.stage_no)+"를 다시 시작할까요?";restart_dialog.popup_centered(Vector2i(420,180))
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
			assert(control.position.x+control.size.x<=size.x+1 and control.position.y+control.size.y<=size.y+1,"Mac HUD outside window: %s %s in %s at %s"%[control.name,str(Rect2(control.position,control.size)),str(size),str(window_size)])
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
	key_input(KEY_F1);assert(help_panel.visible)
	await get_tree().process_frame;await get_tree().process_frame
	assert(help_panel.size.y<=size.y and help_panel.position.y>=0 and help_panel.position.y+help_panel.size.y<=size.y+1,"help window fits the screen")
	RenderingServer.force_draw(false);get_viewport().get_texture().get_image().save_png(directory+"/mac-help.png")
	key_input(KEY_ESCAPE);assert(not help_panel.visible)
	key_input(KEY_SPACE);await get_tree().process_frame;assert(turn_dialog.visible and battle.phase=="blue")
	turn_dialog.get_cancel_button().pressed.emit();await get_tree().process_frame;assert(battle.phase=="blue")
	var before=offset;key_input(KEY_LEFT);assert(offset!=before)
	var magnification=zoom;key_input(KEY_EQUAL);assert(zoom>magnification)
	restart();request_restart();assert(restart_dialog.visible);restart_dialog.get_cancel_button().pressed.emit();assert(battle.round_no==1)
	show_title();await get_tree().process_frame;await get_tree().process_frame
	assert(title_panel.visible and title_buttons.get_child_count()>=3,"title screen")
	RenderingServer.force_draw(false);get_viewport().get_texture().get_image().save_png(directory+"/mac-title.png")
	title_panel.hide();set_battle_ui(true);refresh()
	# 0.13: threat view, settings, save slots, hint placement (verify runs never write user settings).
	focus_party();refresh();await get_tree().process_frame
	var card=hero_card.get_global_rect()
	assert(not hint_label.visible or hint_label.get_global_rect().position.x>=card.end.x,"hint clear of unit card")
	key_input(KEY_D);assert(threat_view and not threat_cache.is_empty(),"threat view on")
	await get_tree().process_frame;RenderingServer.force_draw(false);get_viewport().get_texture().get_image().save_png(directory+"/mac-threat.png")
	key_input(KEY_D);assert(not threat_view and threat_cache.is_empty(),"threat view off")
	key_input(KEY_COMMA,true);assert(settings_panel.visible,"settings open")
	await get_tree().process_frame;RenderingServer.force_draw(false);get_viewport().get_texture().get_image().save_png(directory+"/mac-settings.png")
	key_input(KEY_ESCAPE);assert(not settings_panel.visible,"settings close")
	open_slots();assert(slots_panel.visible and slots_box.get_child_count()==battle.SAVE_SLOTS,"slot list")
	save_to_slot(2);assert(FileAccess.file_exists(slot_file(2)) and save_slot==2,"slot 2 save")
	refresh_slots();await get_tree().process_frame;RenderingServer.force_draw(false);get_viewport().get_texture().get_image().save_png(directory+"/mac-slots.png")
	var facing2=battle.by_id(1).direction;key_input(KEY_R);load_from_slot(2);assert(battle.by_id(1).direction==facing2 and not slots_panel.visible,"slot 2 load")
	DirAccess.remove_absolute(slot_file(2));save_slot=1
	print("MAC_UI_PASS: 4 window sizes; mouse preview/cancel/confirm; 1-3/Tab; CmdS/O/Z; R; help/log; turn/restart safeguards; camera; threat D; settings ⌘,; slots; hint")
	get_tree().quit()
func set_scene_map(number:int):
	if not map_cache.has(number):
		var data := Battle.read_stage_file(number)
		if data.is_empty():
			return
		map_cache[number] = data
	var texture := ResourceLoader.load(map_texture_path(number), "Texture2D") as Texture2D
	if texture == null:
		return
	active_map=map_cache[number].map;world_cells.clear();terrain_entries.clear();terrain_view.clear();terrain_view_key.clear();spatial_cache.reset()
	var metadata_path="res://terrain/%d.json"%number
	if FileAccess.file_exists(metadata_path):
		var info:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(metadata_path));var sheets:Array=[]
		for file in info.sheets:sheets.append(load("res://terrain/"+str(file)))
		for cell in active_map.cells:
			for part in cell.layers:
				var base=Vector2((cell.x-cell.y)*32+active_map.originX,(cell.x+cell.y)*16+active_map.originY)
				terrain_entries.append({"draw_order":terrain_entries.size(),"depth":float(cell.x+cell.y),"x":float(cell.x),"phase":0 if int(part[1])==0 else 2,"texture":sheets[int(part[0])],"source":Rect2(part[2],part[3],part[4]-part[2],part[5]-part[3]),"rect":Rect2(base+Vector2(part[6],part[7]),Vector2(part[4]-part[2],part[5]-part[3]))})
	terrain_entries.sort_custom(RenderOrder.less)
	for cell in active_map.cells:world_cells[Vector2i(cell.x,cell.y)]=cell
	map_texture=texture
	if screen_ready:clamp_camera();queue_redraw()
func visual_direction(u:Dictionary) -> int:return int(animation_states.get(u.id,{}).get("direction",u.direction))
func visual_frame(u:Dictionary) -> Dictionary:
	var state:Dictionary=animation_states.get(u.id,{})
	var now=Time.get_ticks_msec()/1000.0
	var elapsed=(now-float(state.get("time",0)))*float(state.get("speed",1))
	if state.get("loop",false):elapsed=fmod(elapsed,animation_library.duration(u.classId,state.get("action","idle"),visual_direction(u)))
	return animation_library.sample(u.classId,state.get("action","idle"),visual_direction(u),elapsed,bool(state.get("locomotion",false)))
func cycle_speed():
	play_speed=2.0 if play_speed==1 else (3.0 if play_speed==2 else 1.0);remember();sync_settings_widgets();refresh();notice("전투 속도 ×%s · 다음 동작부터 적용"%str(play_speed))
func build_story_ui():
	story_fade=ColorRect.new();story_fade.color=Color.BLACK;story_fade.mouse_filter=Control.MOUSE_FILTER_IGNORE;story_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);story_fade.z_index=1000;story_fade.hide();ui_root.add_child(story_fade)
	story_caption=label_for("",22);story_caption.add_theme_constant_override("outline_size",5);story_caption.add_theme_color_override("font_outline_color",Color("071820"));story_caption.mouse_filter=Control.MOUSE_FILTER_IGNORE;ui_root.add_child(story_caption);story_caption.hide()
	story_panel=panel();story_panel.add_theme_stylebox_override("panel",style("10232bf5","a09b72",18))
	var row=HBoxContainer.new();row.add_theme_constant_override("separation",20);story_panel.add_child(row)
	story_portrait=TextureRect.new();story_portrait.custom_minimum_size=Vector2(150,145);story_portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;story_portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;row.add_child(story_portrait)
	var box=VBoxContainer.new();box.size_flags_horizontal=Control.SIZE_EXPAND_FILL;box.add_theme_constant_override("separation",8);row.add_child(box)
	story_name=label_for("",23);story_name.modulate=Color("f4dba1");box.add_child(story_name)
	story_text=RichTextLabel.new();story_text.custom_minimum_size=Vector2(0,108);story_text.size_flags_vertical=Control.SIZE_EXPAND_FILL;story_text.bbcode_enabled=false;story_text.add_theme_font_size_override("normal_font_size",21);story_text.scroll_active=true;story_text.gui_input.connect(story_dialogue_input);box.add_child(story_text)
	var actions=VBoxContainer.new();actions.add_theme_constant_override("separation",10);row.add_child(actions)
	story_next=button(profile.caption("다음 대사","Enter"),advance_dialogue,actions,true)
	if profile.touch:button("이벤트 건너뛰기",skip_story,actions)
	else:
		var history_row=HBoxContainer.new();history_row.add_theme_constant_override("separation",8);actions.add_child(history_row)
		button("지난 대사 · H",show_dialogue_history,history_row);button("건너뛰기",skip_story,history_row)
	button(profile.caption("저장 불러오기","⌘O"),load_action,actions)
	if profile.is_phone():
		actions.add_theme_constant_override("separation",6)
		for child in actions.get_children():child.custom_minimum_size=Vector2(150,40);child.add_theme_font_size_override("font_size",15)
		story_text.custom_minimum_size=Vector2(0,96);story_text.add_theme_font_size_override("normal_font_size",18);story_name.add_theme_font_size_override("font_size",19)
	story_panel.hide()
	story_skip=button(profile.caption("이벤트 건너뛰기","Esc"),skip_story,ui_root);story_skip.hide()
func hint_room() -> bool:return hint_label.size.x>=120
# The unit card grows with its text, so the hint starts after the card's real right edge.
func place_hint():
	if hint_label==null or hint_rect.size==Vector2.ZERO:return
	var card_right=hero_card.position.x+maxf(hero_card.size.x,hero_card.get_combined_minimum_size().x)+12
	var left=maxf(hint_rect.position.x,card_right)
	hint_label.position=Vector2(left,hint_rect.position.y);hint_label.size=Vector2(maxf(0,hint_rect.end.x-left),hint_rect.size.y)
	hint_label.visible=not story.active and hint_room()
func set_battle_ui(visible:bool):
	for control in [top,roster,hero_card,action_bar,hint_label]:
		if control:control.visible=visible
	if hint_label and visible:hint_label.visible=hint_room()
	if not visible:
		if first_battle_banner:first_battle_banner.hide()
		for control in [target_panel,menu_panel,journal_panel,help_panel,result_panel]:
			if control:control.hide()
func reset_new_game_presentation():
	battle_scene_active=false
	dialogue_history.clear();action_caption=""
	if is_instance_valid(dialogue_history_dialog):dialogue_history_dialog.queue_free()
	chapter_handoff_pending=false
	reset_story_av()
	queued_intent={};enemy_turn_active=false;ground_move_tool=false;chosen_spell={}
	pending=Vector2i(-99,-99);hover=pending;pointer_down=false;pointer_dragged=false;touch_points.clear()
	scene_generation+=1;scene_walks.clear();scene_camera.active=false
	if camera_tween and camera_tween.is_valid():camera_tween.kill()
	animation_states.clear();animation_positions.clear();animation_depths.clear();display_hp.clear();known_hp.clear()
	effect_cloud.clear();projectile.clear();sprite_hit_masks.clear();spatial_cache.reset()
	loop_sound=false
	for player in [story_audio,story_sfx,cast_sfx]:
		if player:player.stop()
	battle_sfx.stop_all()
	for overlay in [title_panel,menu_panel,settings_panel,slots_panel,help_panel,journal_panel,target_panel,result_panel,gameover_rect]:
		if overlay:overlay.hide()
func start_new_game():
	if busy:return
	if not can_enter_chapter(1) or not battle.use_stage(1):
		notice("첫 전투의 데이터를 열 수 없습니다.")
		return
	reset_new_game_presentation()
	carried_party=[];selected=1;mode="select";remember_story_resume(1,"begin");start_story(1,"begin")
func story_heading(chapter:int,part:String) -> String:
	if part=="battle":return chapter_title(chapter)+" · 발가와 오필리아 · 대사 클릭/Enter 다음"
	if chapter==1 and part=="begin":return "서장 · 대사 클릭/Enter 다음 · Esc 건너뛰기"
	if part=="complete":
		var following=next_chapter(chapter)
		return chapter_title(chapter)+" 이후"+(" · 다음은 "+chapter_title(following) if following>0 and can_enter_chapter(following) else "")
	return chapter_title(chapter)+" 도입 · 대사 클릭/Enter 다음"
func start_story(chapter:int,part:String):
	chapter_handoff_pending=false;queued_intent={};battle_sfx.stop_all();
	if cast_sfx:cast_sfx.stop()
	projectile.clear();effect_cloud.clear();display_hp.clear()
	if is_inside_tree():
		for floating in get_tree().get_nodes_in_group("farland_battle_floating"):floating.queue_free()
	var extra_pages := authored_story_pages(chapter, "intro" if part == "begin" else "outro")
	notice_until=0;story_token+=1;story.begin(chapter,part,extra_pages);scene_units=battle.living().duplicate(true) if part=="complete" else [];story_page=0;story_running=false;pending=Vector2i(-99,-99);set_battle_ui(false);story_caption.show();story_panel.hide()
	story_page_total = story.pages()
	story_caption.text=story_heading(chapter,part)
	process_story_nodes()
func continue_story():
	if busy or story.active or story_running or chapter_handoff_pending or battle.result!="victory":return
	battle.flush_experience()
	# Keep growth/experience of fallen allies too; story cast is staged separately.
	carried_party=battle.units.filter(func(u):return u.team=="blue").duplicate(true)
	if has_chapter_outro(battle.stage_no):
		remember_story_resume(battle.stage_no,"complete")
		start_story(battle.stage_no, "complete")
	else:
		queue_chapter_handoff(battle.stage_no)
func remember_dialogue(page:Dictionary):
	dialogue_history.append({"chapter":story.chapter if story.active else battle.stage_no,"name":str(page.get("name","")),"text":str(page.get("text",""))})
	if dialogue_history.size()>160:dialogue_history.pop_front()
func show_dialogue_history():
	if is_instance_valid(dialogue_history_dialog):
		dialogue_history_dialog.popup_centered()
		return
	var chapter: int = story.chapter if story.active else battle.stage_no
	var dialog := AcceptDialog.new()
	dialogue_history_dialog = dialog
	dialog.title = "지난 대사 · 최근 160개"
	dialog.ok_button_text = "닫기 · Esc"
	dialog.min_size = Vector2i(660, 420)
	add_child(dialog)
	var layout := VBoxContainer.new()
	dialog.add_child(layout)
	var chapter_only := CheckButton.new()
	chapter_only.text = "현재 장만 보기"
	chapter_only.button_pressed = true
	layout.add_child(chapter_only)
	var body := RichTextLabel.new()
	body.custom_minimum_size = Vector2(620, 320)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.bbcode_enabled = false
	body.selection_enabled = true
	body.scroll_active = true
	body.add_theme_font_size_override("normal_font_size", 18)
	layout.add_child(body)
	body.text = dialogue_history_text(chapter)
	chapter_only.toggled.connect(func(enabled: bool): body.text = dialogue_history_text(chapter if enabled else -1))
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered()

func dialogue_history_text(chapter: int) -> String:
	var lines := PackedStringArray()
	for page in dialogue_history:
		if chapter >= 0 and int(page.chapter) != chapter:
			continue
		lines.append("[%s] %s\n%s" % [chapter_title(int(page.chapter)), page.name, page.text])
	if lines.is_empty():
		return "표시할 대사가 없습니다."
	return "\n\n".join(lines)
func wait_story_delay(milliseconds:int,token:int):
	var deadline=Time.get_ticks_msec()+maxi(0,milliseconds)
	while Time.get_ticks_msec()<deadline and token==story_token and story.active and not story.skipping:
		await get_tree().process_frame
func story_dialogue_input(event:InputEvent):
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed and story.active and not story_running:
		advance_dialogue();story_text.accept_event()
func advance_dialogue():
	if not story.active or story_running or not story_panel.visible:return
	if story_text.visible_characters>=0:
		story_text.visible_characters=-1;return
	story_panel.hide();process_story_nodes()
func skip_story():
	if not story.active:return
	story.skipping=true;story_av.finish_fade();story_av.finish_music_fade();scene_camera.active=false;loop_sound=false;story_audio.stop();story_sfx.stop()
	if not story_running:story_panel.hide();process_story_nodes()
func process_story_nodes():
	if story_running:return
	story_running=true
	var token=story_token
	while story.active and token==story_token:
		var node=story.next()
		match node.type:
			"map":
				scene_generation+=1;scene_walks.clear();animation_positions.clear();animation_depths.clear();scene_camera.active=false;set_scene_map(int(node.value));scene_units=[];animation_states.clear();set_default_zoom(1.15)
			"placement":
				scene_generation+=1;scene_walks.clear();animation_positions.clear();animation_depths.clear();scene_camera.active=false
				if placements.has(str(int(node.value))):scene_units=placements[str(int(node.value))].duplicate(true);animation_states.clear();focus_scene()
			"face":
				var actor=scene_actor(int(node.actor))
				if not actor.is_empty():actor.direction=posmod(int(node.direction)-1,4)
			"retreat_generics":
				battle.retreat_generic_enemies()
				for actor in scene_units:
					if actor.team=="red" and (int(actor.characterId)==10 or int(actor.characterId)>30):actor.hidden=true
			"script_cast":
				var actor=scene_actor(int(node.actor))
				if not actor.is_empty():animation_states[actor.id]={"action":("F." if int(actor.direction)<2 else "B.")+("CAST1B" if bool(node.release) else "CAST1A"),"time":Time.get_ticks_msec()/1000.0,"direction":actor.direction,"speed":1.0}
			"shadow_fade":
				var actor=scene_actor(int(node.actor));var anchor=scene_actor(9)
				if not actor.is_empty():
					if not anchor.is_empty():actor.shadow_anchor=point(battle.pos(anchor))
					if bool(node.fadeIn):actor.fade_level=8
					actor.scene_fade={"target":0 if bool(node.fadeIn) else 8,"period":int(node.period),"last":Time.get_ticks_msec()}
					update_scene_fades()
			"clear_props":
				for actor in scene_units.duplicate():
					if actor.get("prop",false):
						scene_units.erase(actor)
						cancel_scene_motion(int(actor.id))
			"face_actor":
				var actor=scene_actor(int(node.actor));var target=scene_actor(int(node.target))
				if not actor.is_empty() and not target.is_empty() and battle.pos(actor)!=battle.pos(target):actor.direction=battle.face(battle.pos(actor),battle.pos(target))
			"spawn":
				if prop_classes.has(str(node.asset).to_lower()):
					var id=int(node.actor)
					var old_actor=scene_actor(id)
					if not old_actor.is_empty():
						scene_units.erase(old_actor)
						cancel_scene_motion(int(old_actor.id))
					var source_asset=str(node.asset).to_lower()
					var base_class=int(source_asset.substr(5,2)) if source_asset.begins_with("char_") and source_asset.substr(5,2).is_valid_int() else -1
					scene_units.append({"baseClass":base_class,"id":10000+id,"characterId":id,"classId":int(prop_classes[source_asset]),"x":int(node.x),"y":int(node.y),"direction":0,"name":"","hp":1,"max":1,"team":"blue","prop":true})
			"graphic":
				var actor=scene_actor(int(node.actor))
				if not actor.is_empty():
					if not actor.has("baseClass"):actor.baseClass=actor.classId
					var asset="char_%02d%s"%[int(actor.baseClass),str(node.suffix).to_lower()]
					if prop_classes.has(asset):
						actor.classId = int(prop_classes[asset])
						animation_states.erase(actor.id)
			"screen_position":
				var actor=scene_actor(int(node.actor))
				if not actor.is_empty():actor.screen_position=[int(node.x),int(node.y)]
			"position":
				var actor=scene_actor(int(node.actor))
				if not actor.is_empty():
					cancel_scene_motion(int(actor.id), false)
					actor.x = int(node.x)
					actor.y = int(node.y)
					actor.erase("screen_position")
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
			"fade":
				story_av.start_fade(bool(node.fadeIn),int(node.period),Time.get_ticks_msec())
				if story.skipping:story_av.finish_fade()
				update_story_av()
			"fade_wait":
				while story_av.fade_active and token==story_token and not story.skipping:await get_tree().process_frame
			"music":play_bgm(int(node.track))
			"music_fade":
				story_av.start_music_fade(int(node.duration),int(node.direction),Time.get_ticks_msec())
				if story.skipping:story_av.finish_music_fade()
			"music_wait":
				while story_av.music_active and token==story_token and not story.skipping:await get_tree().process_frame
				if token==story_token and story_av.music_to==0:play_bgm(-1)
			"delay":
				if not story.skipping:await wait_story_delay(int(node.ms),token)
			"pose":
				var actor=scene_actor(int(node.actor))
				if not actor.is_empty():
					cancel_scene_motion(int(actor.id))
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
						if remaining>0 and not st.get("loop",false):await wait_story_delay(int(ceil(remaining*1000)),token)
			"walk":walk_scene_actor(node)
			"dialogue":
				if story.skipping:continue
				present_story_dialogue(node)
				story_running=false
				return
			"battle":
				finish_story_battle();story_running=false;return
			"end":
				if battle_scene_active:finish_battle_scene();return
				finish_story_end();story_running=false;return
	if token==story_token:story_running=false

func present_story_dialogue(node: Dictionary) -> void:
	story_page += 1
	var page := node.duplicate(true)
	page.name = battle_speaker_name(node)
	remember_dialogue(page)
	story_name.text = page.name
	story_portrait.texture = portraits.get(int(node.speaker))
	var expression := "res://portraits/characters/%d_%s.png" % [int(node.speaker), str(node.portrait).to_lower()]
	if ResourceLoader.exists(expression, "Texture2D"):
		story_portrait.texture = load(expression)
	if story_portrait.texture == null:
		var speaker := scene_actor(int(node.speaker))
		if not speaker.is_empty():
			story_portrait.texture = visual_frame(speaker).get("texture") as Texture2D
	story_portrait.visible = story_portrait.texture != null
	story_text.text = node.text
	story_text.visible_characters = -1
	story_text.scroll_to_line(0)
	var label := "다음 대사"
	if story_page >= story_page_total:
		label = "전투로" if story.part == "begin" and has_battle(story.chapter) else "계속"
	story_next.text = profile.caption(label, "Enter") + " · %d/%d" % [story_page, story_page_total]
	story_panel.show()
	queue_redraw()

func cancel_scene_motion(actor_id: int, clear_pose: bool = true) -> void:
	scene_walks.erase(actor_id)
	animation_positions.erase(actor_id)
	animation_depths.erase(actor_id)
	if clear_pose or animation_states.get(actor_id, {}).get("locomotion", false):
		animation_states.erase(actor_id)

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
	var step_index=0
	for ch in node.route:
		if token!=story_token or generation!=scene_generation or scene_walks.get(actor.id)!=ticket:return
		var direction={"n":Vector2i(0,-1),"s":Vector2i(0,1),"e":Vector2i(1,0),"w":Vector2i(-1,0)}.get(ch,Vector2i.ZERO)
		var previous=battle.pos(actor);var destination=previous+direction
		# Routes may intentionally leave the visible map (carriage exit).
		actor.direction=battle.face(previous,destination)
		var motion=animation_library.event_step_action(actor.classId,str(node.get("motion","walk")),actor.direction,step_index);step_index+=1
		animation_states[actor.id]={"locomotion":true,"action":motion,"time":Time.get_ticks_msec()/1000.0,"direction":actor.direction,"speed":1.0}
		if story.skipping:actor.x=destination.x;actor.y=destination.y
		else:
			animation_positions[actor.id]=point(previous)
			var duration=animation_library.duration(actor.classId,motion,actor.direction)
			var tween=create_tween();tween.tween_method(func(v):
				if generation==scene_generation and scene_walks.get(actor.id)==ticket:animation_positions[actor.id]=v;animation_depths[actor.id]=lerpf(float(previous.x+previous.y),float(destination.x+destination.y),clampf(point(previous).distance_to(v)/maxf(.001,point(previous).distance_to(point(destination))),0,1));queue_redraw(),point(previous),point(destination),duration)
			while tween.is_running() and token==story_token and generation==scene_generation and scene_walks.get(actor.id)==ticket and not story.skipping:
				await get_tree().process_frame
			if tween.is_valid() and tween.is_running():tween.kill()
			if token!=story_token or generation!=scene_generation or scene_walks.get(actor.id)!=ticket:return
			actor.x=destination.x;actor.y=destination.y
		animation_positions.erase(actor.id)
	if scene_walks.get(actor.id)==ticket:scene_walks.erase(actor.id);animation_states.erase(actor.id);animation_depths.erase(actor.id)
func joined_party_names() -> PackedStringArray:
	var existing:Dictionary={};var joined:PackedStringArray=[]
	for actor in carried_party:existing[int(actor.characterId)]=true
	if carried_party.is_empty():return joined
	for actor in battle.living("blue"):
		if not existing.has(int(actor.characterId)):joined.append(str(actor.name))
	return joined
func clear_story_scene() -> void:
	scene_generation += 1
	scene_walks.clear()
	animation_positions.clear()
	animation_depths.clear()
	animation_states.clear()
	scene_camera.active = false
	if camera_tween and camera_tween.is_valid():
		camera_tween.kill()
	loop_sound = false
	story_audio.stop()
	story_sfx.stop()
	story.active = false
	# A skipped story must not keep muting battle SFX and encounter sounds afterwards.
	story.skipping = false
	scene_units.clear()
	story_panel.hide()
	story_caption.hide()

func reset_battle_selection(preferred: int) -> void:
	var actor: Dictionary = battle.by_id(preferred)
	if actor.is_empty() or actor.team != "blue" or actor.hp <= 0:
		var allies: Array = battle.living("blue")
		actor = allies.front() if not allies.is_empty() else {}
	selected = int(actor.get("id", -1))
	mode = next_mode(actor)
	ground_move_tool = false
	pending = Vector2i(-99, -99)
	hover = pending
	queued_intent = {}
	chosen_spell = {}

func finish_story_battle():
	var chapter: int = story.chapter
	clear_story_scene()
	if not map_available(battle_map(chapter)) or not battle.use_stage(chapter, carried_party if chapter > 1 else []):
		show_chapter_unavailable(chapter)
		return
	set_scene_map(battle_map(chapter))
	reset_battle_selection(1)
	set_default_zoom(1.45 if chapter == 1 else 1.35)
	if not verifying and not is_verify_run() and is_inside_tree():
		if not campaign_checkpoint.store(battle.snapshot()):
			push_warning("장 시작 지점을 저장할 수 없습니다.")
	refresh()
	focus_party()
	var joined := joined_party_names()
	var arrival := " · ".join(joined) + " 합류 · " if not joined.is_empty() else ""
	notice(chapter_title(chapter) + " 시작 · " + arrival + action_guidance(battle.by_id(selected)))

func finish_story_end():
	var chapter: int = story.chapter
	if story.part=="complete" or not has_battle(chapter):
		clear_story_scene()
		queue_chapter_handoff(chapter)
	else:
		finish_story_battle()

func queue_chapter_handoff(chapter: int) -> void:
	if chapter_handoff_pending:
		return
	var following := next_chapter(chapter)
	if following < 1:
		set_scene_map(battle_map(battle.stage_no))
		refresh()
		focus_selected()
		notice("마지막 장까지 마쳤습니다." if is_final_chapter(chapter) else "다음 장이 지정되어 있지 않습니다.")
		return
	if not can_enter_chapter(following):
		show_chapter_unavailable(following)
		return
	chapter_handoff_pending = true
	call_deferred("begin_next_chapter", following, story_token)

func begin_next_chapter(chapter:int,expected_token:int):
	if expected_token!=story_token or not chapter_handoff_pending:return
	chapter_handoff_pending=false
	if not can_enter_chapter(chapter):
		show_chapter_unavailable(chapter)
		return
	remember_story_resume(chapter,"begin")
	start_story(chapter,"begin")

func show_chapter_unavailable(chapter: int) -> void:
	set_scene_map(battle_map(battle.stage_no))
	refresh()
	focus_selected()
	notice(chapter_title(chapter) + "의 전장 또는 도입 데이터를 열 수 없습니다.")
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
# Whole-campaign flow smoke test: every chapter's story runs (skipped), every battle loads and
# plays one enemy turn, then victory is forced to reach the next chapter. Not a balance test.
func verify_chapters():
	verifying=true;var directory=proof_directory();battle.save_path="user://chapters-verification.json"
	var report:=[];var handled:={};var skipped_token:=-1;var finished:=false
	start_new_game()
	for step in range(200000):
		await get_tree().process_frame
		if story.active:
			if skipped_token!=story_token:
				skipped_token=story_token;report.append({"chapter":story.chapter,"part":story.part,"pages":story.pages()});skip_story()
			continue
		if story_running or busy:continue
		if notice_text.begins_with("마지막 장") and Time.get_ticks_msec()<notice_until:finished=true;break
		if battle.result=="" and not handled.has(battle.stage_no):
			var chapter=battle.stage_no;handled[chapter]=true
			assert(not battle.living("blue").is_empty() and not battle.living("red").is_empty(),"battle roster %d"%chapter)
			refresh();focus_party();await get_tree().process_frame;RenderingServer.force_draw(false)
			get_viewport().get_texture().get_image().save_png(directory+"/chapter-%02d-battle.png"%chapter)
			var entry={"chapter":chapter,"battle":true,"blue":battle.living("blue").size(),"red":battle.living("red").size(),"map":battle_map(chapter)}
			request_end_turn();await get_tree().process_frame
			if turn_dialog.visible:turn_dialog.get_ok_button().pressed.emit()
			for frame in range(20000):
				if not busy:break
				await get_tree().process_frame
			assert(not busy,"enemy turn finished in chapter %d"%chapter)
			entry.after_enemy_turn={"blue":battle.living("blue").size(),"red":battle.living("red").size(),"round":battle.round_no,"result":battle.result}
			if battle.result=="":
				for enemy in battle.living("red"):enemy.hp=0
				battle.check_result()
			entry.result=battle.result;report.append(entry)
			if battle.result!="victory":break
			refresh();continue_story()
	var file=FileAccess.open(directory+"/chapters-result.json",FileAccess.WRITE);file.store_string(JSON.stringify({"finished":finished,"battles":handled.keys(),"steps":report},"  "))
	assert(finished,"campaign reached the last chapter")
	print("CHAPTERS_PASS battles=%d last_chapter=%d"%[handled.size(),story.chapter])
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
	var actor := magic_input_actor()
	if actor.is_empty():return
	magic_menu.clear()
	for spell in battle.player_magic_options(actor):
		var reason := magic_unavailable_reason(actor, spell)
		var cost: int = battle.magic_rules.cost(spell)
		var index := magic_menu.item_count
		var hint := "MP %d" % cost if reason.is_empty() else reason
		magic_menu.add_item("%s · %s · %s" % [spell.name, magic_kind(spell), hint], int(spell.id))
		magic_menu.set_item_disabled(index, not reason.is_empty())
	if magic_menu.item_count == 0:
		notice("이 캐릭터에게 배정된 마법·특수기가 없습니다.")
		return
	magic_menu.position=Vector2i(get_viewport().get_mouse_position());magic_menu.popup()

func magic_input_actor() -> Dictionary:
	if busy or enemy_turn_active or story.active or battle.phase != "blue" or battle.result != "":
		return {}
	var actor: Dictionary = battle.by_id(selected)
	if actor.is_empty() or actor.team != "blue" or actor.hp <= 0 or actor.acted or actor.waited or int(actor.state) == 7:
		return {}
	return actor

func magic_unavailable_reason(actor: Dictionary, spell: Dictionary) -> String:
	if not battle.supported_magic(spell):
		return "사용할 수 없는 기술"
	var level := int(spell.level)
	if int(actor.level) < level:
		return "Lv.%d 습득" % level
	var state := int(actor.get("state", 0))
	if state in [1, 3, 4, 5, 8] or (state == 6 and int(spell.cost) > 0):
		return "%s 상태에서 사용 불가" % battle.magic_rules.state_name(actor)
	var cost: int = battle.magic_rules.cost(spell)
	if int(actor.mp) < cost:
		return "MP 부족 (%d/%d)" % [int(actor.mp), cost]
	return ""

func select_magic_spell(id: int) -> void:
	var actor := magic_input_actor()
	if actor.is_empty():
		return
	for spell in battle.player_magic_options(actor):
		if int(spell.id) != id:
			continue
		var reason := magic_unavailable_reason(actor, spell)
		if not reason.is_empty():
			notice(reason)
			return
		mode = "magic"
		chosen_spell = spell
		ground_move_tool = false
		pending = Vector2i(-99, -99)
		refresh()
		notice("%s · 대상을 선택하세요." % spell.name)
		return

func tt_dialogue_pages() -> Array:
	return story.definitions.get("2",{}).get("sections",{}).get("battle09a",[]).filter(func(n):return n.type=="dialogue")
func show_tt_group(a:Dictionary,targets:Array):
	battle.stage_checkpoint()
	var event=battle.precombat_event(a,targets)
	if not event.is_empty():await show_battle_event(event)
	for authored in battle.authored_engagements(a, targets):
		await show_battle_event(authored)
func show_tt_encounter(a:Dictionary,b:Dictionary):
	await show_tt_group(a,[b])
func show_tt_dialogue():
	await show_battle_event({"chapter":2,"section":"battle09a","actor":9})
func battle_speaker_name(page:Dictionary) -> String:
	var name=str(page.get("name",""))
	if int(page.get("speaker",0))>30:
		for actor in scene_units if story.active else battle.units:
			if int(actor.characterId)==int(page.speaker) and not str(actor.get("name","")).is_empty():return str(actor.name)
	return name
func show_battle_event(event:Dictionary):
	var previous_busy=busy;busy=true;refresh()
	var nodes: Array = event.get("nodes", [])
	if event.has("section"):
		nodes = story.definitions.get(str(int(event.chapter)), {}).get("sections", {}).get(str(event.section), [])
	for page in nodes:
		if page.type=="music":play_bgm(int(page.track));continue
		if page.type=="sound":play_story_sound(str(page.name));continue
		if page.type=="delay":
			if int(page.ms)>0:await get_tree().create_timer(int(page.ms)/1000.0).timeout
			continue
		if page.type!="dialogue":continue
		var shown=page.duplicate(true);shown.name=battle_speaker_name(page);remember_dialogue(shown)
		var dialog=AcceptDialog.new();dialog.title=str(shown.name);dialog.ok_button_text="계속 · Enter";dialog.min_size=Vector2i(520,190);add_child(dialog)
		var row=HBoxContainer.new();row.add_theme_constant_override("separation",18);dialog.add_child(row)
		var face=TextureRect.new();face.custom_minimum_size=Vector2(110,120);face.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;face.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;row.add_child(face)
		var path="res://portraits/characters/%d_%s.png"%[int(page.speaker),str(page.portrait).to_lower()]
		face.texture=load(path) if ResourceLoader.exists(path) else portraits.get(int(page.speaker))
		if face.texture==null:
			var actor=battle.units.filter(func(u):return int(u.characterId)==int(page.speaker))
			if not actor.is_empty():face.texture=visual_frame(actor[0]).get("texture")
		face.visible = face.texture != null
		var text=label_for(str(page.text),20);text.custom_minimum_size.x=340;text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;row.add_child(text)
		dialog.popup_centered();await wait_encounter_confirmation(dialog);dialog.queue_free()
	busy=previous_busy;refresh()
func play_battle_scene(event:Dictionary):
	battle_sfx.stop_all();effect_cloud.clear();projectile.clear();display_hp.clear()
	if cast_sfx:cast_sfx.stop()
	if is_inside_tree():
		for floating in get_tree().get_nodes_in_group("farland_battle_floating"):floating.queue_free()
	battle_scene_active=true;story_token+=1;story.chapter=int(event.chapter);story.part="battle"
	story.nodes=story.definitions.get(str(story.chapter),{}).get("sections",{}).get(str(event.section),[]).duplicate(true)
	story.cursor=0;story.active=true;story.skipping=false;story_running=false;story_page=0
	story_page_total = story.pages()
	scene_units=battle.units.filter(func(u):return u.hp>0 or int(u.characterId)==int(event.actor)).duplicate(true)
	animation_states.clear();animation_positions.clear();animation_depths.clear();queued_intent={};pending=Vector2i(-99,-99)
	set_battle_ui(false);story_caption.show();story_caption.text="발가 · 숲에서의 조우";story_panel.hide()
	process_story_nodes()
	if battle_scene_active:await battle_scene_finished
func finish_battle_scene():
	scene_generation+=1;scene_walks.clear();scene_camera.active=false
	story.active=false;story_running=false;story.skipping=false;scene_units.clear();animation_states.clear();animation_positions.clear();animation_depths.clear()
	story_panel.hide();story_caption.hide();battle_scene_active=false
	battle_scene_finished.emit()
func process_boss_defeat_event():
	var previous_busy := busy
	var event: Dictionary = battle.pending_boss_event()
	while not event.is_empty():
		busy = true
		battle.prepare_boss_event()
		if event.get("scene", false):
			await play_battle_scene(event)
		else:
			await show_battle_event(event)
		battle.finish_boss_event()
		# Most chapters' beat dialogue is not extracted yet: say what happened on screen.
		if event.get("boss_rule", false) and not battle.log_lines.is_empty():
			notice(str(battle.log_lines[0]))
		event = battle.pending_boss_event()
	busy = previous_busy
func wait_encounter_confirmation(dialog:AcceptDialog):
	dialog.canceled.connect(func():dialog.confirmed.emit(),CONNECT_ONE_SHOT)
	await dialog.confirmed

static func read_magic_presentation() -> Dictionary:
	var path := "res://magic-presentation.json"
	if not FileAccess.file_exists(path):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if data is Dictionary else {}

func magic_cast_plan(actor:Dictionary,spell:Dictionary) -> Dictionary:
	var phase:Dictionary=magic_phases.get(str(int(spell.id)),{"cast":"CAST1A","release":"CAST1B","releaseSound":""})
	var prefix="F." if int(actor.direction)<2 else "B."
	var pack:Dictionary=animation_library.definitions.get(str(actor.classId),{})
	var cast_action=prefix+str(phase.cast)
	if not pack.has(cast_action):cast_action="cast"
	var release=prefix+str(phase.release) if not str(phase.release).is_empty() else ""
	if not pack.has(release):release=""
	return {"cast":cast_action,"release":release,"releaseSound":phase.releaseSound}
func magic_kind(spell:Dictionary) -> String:
	var ident=int(spell.id)
	if ident in [2,10,13,45]:return "상태 회복"
	if ident in [22,32,40,41,47,64]:return "HP 회복"
	if ident in [3,21,33,44]:return "능력 강화"
	if ident==53:return "피해·수면"
	if ident in [5,11,12,23,24,28,34,50,51,52,53,72,73,74,75,78,79,82,84,85,86,87,88,89]:return "상태 부여"
	return "마법" if int(spell.cost)>0 else "특수기"
func magic_forecast(actor:Dictionary,target:Dictionary,spell:Dictionary) -> String:
	if target.is_empty() or not battle.can_cast(actor,target,spell):
		var reason := magic_unavailable_reason(actor, spell)
		return reason if not reason.is_empty() else "사거리 안에 효과를 받을 대상을 선택하세요."
	var targets: Array = battle.magic_targets(actor, target, spell)
	var cost: int = battle.magic_rules.cost(spell)
	var confirm := "다시 탭하여 확정" if profile.touch else "재클릭 / Enter로 확정"
	if targets.is_empty():
		return "효과를 받을 대상이 없습니다."
	if targets.size() == 1:
		var affected: Dictionary = targets[0]
		return "%s · %s · MP %d\n%s" % [affected.name, magic_forecast_detail(actor, affected, spell), cost, confirm]
	var lines := PackedStringArray(["대상 %d명 · MP %d" % [targets.size(), cost]])
	var visible_count := mini(targets.size(), 2 if profile.is_phone() else 3)
	for i in range(visible_count):
		var affected: Dictionary = targets[i]
		lines.append("%s · %s" % [affected.name, magic_forecast_detail(actor, affected, spell)])
	if visible_count < targets.size():
		lines.append("외 %d명 · %s" % [targets.size() - visible_count, confirm])
	else:
		lines.append(confirm)
	return "\n".join(lines)

func magic_forecast_detail(actor: Dictionary, target: Dictionary, spell: Dictionary) -> String:
	var amount: int = battle.spell_amount(actor, target, spell)
	var detail := "예상 피해 %d" % mini(maxi(0, int(target.hp)), amount)
	var ident=int(spell.id)
	if ident in [22,32,40,41,47,64]:detail="HP %d → %d"%[target.hp,mini(int(target.max),maxi(0,int(target.hp))+amount)]
	elif ident==25:detail="다시 행동"
	elif ident==31:detail="방향 전환 판정"
	elif ident==63:detail="힘 모으기"
	elif ident in [3,21,33,44]:
		var keys={3:"atk",21:"agility",33:"defense",44:"magic_defense"};var labels={3:"공격",21:"민첩",33:"방어",44:"마법 방어"}
		var key=str(keys[ident]);var old=int(target.get("buffs",{}).get(key,0));var base=int(target.get(key,0))
		var next=mini(int(base/2.0),old+int(base/10.0)+1)
		detail="%s +%d · 누적 +%d"%[labels[ident],next-old,next]
	elif ident in [13,45]:
		detail="%s → 정상"%battle.magic_rules.state_name(target) if int(target.get("state",0))!=0 else "해제할 상태 이상 없음 · 사용 시 MP 소모"
	elif ident in [2,10]:
		var cured=5 if ident==2 else 2
		detail="%s 해제"%battle.magic_rules.state_name(target) if int(target.get("state",0))==cured else "해당 상태 이상 없음 · 사용 시 MP 소모"
	elif ident in [23,24,28,50,52,53,75,87,88]:
		var states={23:"침묵",24:"수면",28:"침묵",50:"석화",52:"매혹",53:"수면",75:"석화",87:"석화",88:"매혹"}
		var eligible=target.team=="blue" or int(target.characterId)==10
		detail="%s 부여 판정"%states[ident] if eligible else "해당 인물은 상태 부여 대상에서 제외"
		if ident==53:
			var damage := "예상 피해 %d" % mini(maxi(0, int(target.hp)), amount)
			detail = "%s · %s" % [damage, detail] if amount < int(target.hp) else damage
	elif ident in [5,11,12,34,51,72,73,74,78,79,82,84,85,86,89] and amount < int(target.hp):
		var status=battle.magic_rules.STATES.get(ident,0)
		var eligible=target.team=="blue" or int(target.characterId)==10
		detail += " · %s 부여 판정" % battle.magic_rules.state_name({"state":status}) if eligible else " · 상태 부여 불가"
	return detail
func magic_sound_path(spell:Dictionary) -> String:
	return "res://audio/magic%02d.wav"%int(spell.get("soundId",0))

func draw_magic_feedback() -> void:
	if magic_feedback.is_empty() or story.active:
		return
	var elapsed := (Time.get_ticks_msec() - int(magic_feedback.started_at)) / 1000.0
	var progress := clampf(elapsed / float(magic_feedback.duration), 0.0, 1.0)
	if progress >= 1.0:
		return
	var color: Color = magic_feedback.color
	for cell: Vector2i in magic_feedback.cells:
		var center := screen_point(cell)
		if magic_feedback.releasing:
			var opacity := 1.0 - progress
			draw_magic_ring(center, lerpf(17.0, 28.0, progress), 0.0, TAU, Color(color, 0.62 * opacity))
			draw_magic_ring(center, lerpf(11.0, 20.0, progress), 0.0, TAU, Color(color, 0.21 * opacity))
		else:
			var angle := -PI * 0.5 + progress * PI
			draw_magic_ring(center, 20.0, 0.0, TAU, Color(color, 0.26))
			draw_magic_ring(center, 22.0, angle, angle + lerpf(PI * 0.4, PI * 1.6, progress), Color(color, 0.80))

func draw_magic_ring(center: Vector2, radius: float, start: float, end: float, color: Color) -> void:
	var points := PackedVector2Array()
	const SEGMENTS := 24
	points.resize(SEGMENTS + 1)
	for index in range(SEGMENTS + 1):
		var angle := lerpf(start, end, float(index) / SEGMENTS)
		points[index] = center + Vector2(cos(angle), sin(angle) * 0.5) * radius * zoom
	draw_polyline(points, color, clampf(1.4 * zoom, 1.2, 3.4), true)

func animate_magic(a:Dictionary,b:Dictionary,spell:Dictionary):
	action_caption="%s · %s 준비"%[a.name,spell.name]
	busy=true;ensure_visible(a)
	var cast_plan=magic_cast_plan(a,spell)
	var cast_action=str(cast_plan.cast)
	var cast_duration=animation_library.duration(a.classId,cast_action,a.direction)
	var cast_rate=Pacing.cast_speed(cast_duration,presentation_speed(),original_tempo())
	var windup: float = cast_duration / cast_rate
	var accent := Color("#7debc9") if int(spell.target) == 1 else Color("#ffc28f")
	magic_feedback = {
		"cells": [battle.pos(a)],
		"color": accent,
		"started_at": Time.get_ticks_msec(),
		"duration": maxf(0.001, windup),
		"releasing": false,
	}
	animation_states[a.id]={"action":cast_action,"time":Time.get_ticks_msec()/1000.0,"direction":a.direction,"speed":cast_rate}
	for r in battle.last_magic.get("targets",[]):display_hp[int(r.id)]=r.before
	refresh()
	await get_tree().create_timer(windup).timeout
	animation_states.erase(a.id)
	action_caption="%s · %s 발동"%[a.name,spell.name]
	ensure_visible(b)
	var release_duration=0.0
	if not str(cast_plan.release).is_empty():
		var release=str(cast_plan.release)
		release_duration=animation_library.duration(a.classId,release,a.direction)
		animation_states[a.id]={"action":release,"time":Time.get_ticks_msec()/1000.0,"direction":a.direction,"speed":cast_rate}
	var release_wave="res://audio/"+str(cast_plan.releaseSound)
	if cast_sfx and not str(cast_plan.releaseSound).is_empty() and ResourceLoader.exists(release_wave):cast_sfx.stream=load(release_wave);cast_sfx.play()
	var effect_class=int(prop_classes.get(str(spell.effect).to_lower(),-1007 if int(spell.target)==1 else -1008))
	var pack:Dictionary=animation_library.definitions.get(str(effect_class),{}) if str(spell.effect)!="0" else {}
	var effect_action="F.EFFECT" if pack.has("F.EFFECT") else str(pack.keys()[0]) if not pack.is_empty() else "idle"
	var duration=animation_library.duration(effect_class,effect_action,0) if str(spell.effect)!="0" else 0.2
	if int(spell.id)==58:duration=5.01
	if int(spell.id)==12:duration=4.512
	var effect_rate=Pacing.magic_speed(maxf(duration,release_duration),presentation_speed(),original_tempo())
	if animation_states.has(a.id):animation_states[a.id].speed=effect_rate
	var effects:Array=[]
	var hit_cells: Array[Vector2i] = []
	for r in battle.last_magic.get("targets",[]):
		var target=battle.by_id(int(r.id));display_hp.erase(int(r.id))
		if target.is_empty():continue
		var cell: Vector2i = battle.pos(target)
		if not hit_cells.has(cell):
			hit_cells.append(cell)
		if str(spell.effect)!="0" and int(spell.id) not in [19,35,47,64]:
			var ident=20000+effects.size()
			var effect={"id":ident,"characterId":0,"classId":effect_class,"direction":0,"x":target.x,"y":target.y,"hp":1,"max":1,"name":"","team":"effect","prop":true,"moved":true,"acted":true,"waited":true}
			battle.units.append(effect);effects.append(effect)
			animation_states[ident]={"action":effect_action,"time":Time.get_ticks_msec()/1000.0,"direction":0,"speed":effect_rate}
		animation_states[target.id]={"action":"dead" if target.hp<=0 else ("hurt" if int(r.after)<int(r.before) else "idle"),"time":Time.get_ticks_msec()/1000.0,"direction":target.direction,"speed":effect_rate}
		var floating=label_for(str(r.text),22);floating.add_to_group("farland_battle_floating");floating.position=(screen_point(battle.pos(target))-Vector2(35,90*zoom)) / hud_scale;floating.mouse_filter=Control.MOUSE_FILTER_IGNORE;floating.add_theme_constant_override("outline_size",5);floating.add_theme_color_override("font_outline_color",Color("132630"));ui_root.add_child(floating)
		var fade=create_tween();fade.tween_property(floating,"position:y",floating.position.y-30,(Pacing.DAMAGE_POP/maxf(0.01,presentation_speed()) if original_tempo() else 0.65/maxf(1.0,play_speed)));fade.tween_callback(floating.queue_free)
	var effect_duration: float = maxf(maxf(0.2, duration), release_duration) / effect_rate
	magic_feedback = {
		"cells": hit_cells,
		"color": accent,
		"started_at": Time.get_ticks_msec(),
		"duration": clampf(effect_duration, 0.001, 0.42),
		"releasing": true,
	}
	var init:Dictionary=battle.last_magic.get("fx_init",{})
	if not init.get("particles",[]).is_empty():
		effect_cloud={"init":init.duplicate(true),"classId":effect_class,"time":Time.get_ticks_msec()/1000.0,"center":point(battle.pos(b)),"action":effect_action,"previous_ms":0,"speed":effect_rate}
	if int(init.get("spell",0)) in [19,35,47,64]:effect_cloud.runtime=effect_callbacks.start(init)
	notice("%s · %s"%[a.name,spell.name]);refresh()
	var magic_wave=magic_sound_path(spell)
	if ResourceLoader.exists(magic_wave):
		story_sfx.stream=load(magic_wave);story_sfx.play()
	await get_tree().create_timer(effect_duration).timeout
	if effect_cloud.has("runtime"):
		while not effect_cloud.runtime.done:await get_tree().process_frame
	magic_feedback.clear()
	if original_tempo() and not autoplay and not verifying:await original_magic_result(a)
	animation_states.erase(a.id);effect_cloud.clear();battle.flush_experience()
	for effect in effects:battle.units.erase(effect);animation_states.erase(effect.id)
	for r in battle.last_magic.get("targets",[]):animation_states.erase(int(r.id))
	await process_boss_defeat_event()
	busy=false;action_caption="";refresh()
func reset_story_av():
	if is_instance_valid(dialogue_history_dialog):dialogue_history_dialog.queue_free()
	action_caption=""
	chapter_handoff_pending=false
	if cast_sfx:cast_sfx.stop()
	story_av.reset();bgm_track=-1
	if bgm_player:bgm_player.stop();bgm_player.volume_linear=1.0
	if story_fade:story_fade.hide()

func resume_battle_bgm(chapter: int) -> void:
	if chapter == 1:
		play_bgm(2)
		return
	var candidates: Array[int] = []
	var faded_out := false
	for node in story.phase_nodes(chapter, "begin"):
		if not node is Dictionary:
			continue
		match node.get("type", ""):
			"music":
				var requested := int(node.get("track", -1))
				if requested < 0:
					candidates.clear()
					faded_out = false
				elif ResourceLoader.exists("res://audio/bgm%02d.ogg" % requested, "AudioStream") or FileAccess.file_exists(local_bgm_path(requested)):
					if faded_out:
						candidates.clear()
					candidates.erase(requested)
					candidates.append(requested)
					faded_out = false
			"music_fade":
				faded_out = int(node.get("direction", 0)) == 0
			"music_wait":
				if faded_out:
					candidates.clear()
			"battle", "end":
				break
	if faded_out:
		return
	# Decode only the last viable request. If its file is unreadable, try an older
	# request from the same uninterrupted stretch of music.
	for index in range(candidates.size() - 1, -1, -1):
		if play_bgm(candidates[index]):
			return

func local_bgm_path(track: int) -> String:
	return "user://campaign-audio/bgm%02d.ogg" % track

func play_bgm(track: int) -> bool:
	if not bgm_player:
		return false
	var stream: AudioStream
	if track >= 0:
		var path := "res://audio/bgm%02d.ogg" % track
		if ResourceLoader.exists(path, "AudioStream"):
			stream = ResourceLoader.load(path, "AudioStream") as AudioStream
		var local_path := local_bgm_path(track)
		if stream == null and FileAccess.file_exists(local_path):
			stream = AudioStreamOggVorbis.load_from_file(local_path)
		if stream == null:
			if not unavailable_bgm_tracks.has(track):
				unavailable_bgm_tracks[track] = true
				push_warning("배경음 파일을 열 수 없습니다: %s 또는 %s" % [path, local_path])
			return false
		stream = stream.duplicate() as AudioStream
		if stream is AudioStreamOggVorbis:
			stream.loop = true
			stream.loop_offset = 0
	bgm_track = track
	story_av.music_active = false
	story_av.music_gain = 1.0
	story_av.music_to = 1.0
	bgm_player.stop()
	bgm_player.volume_linear = 1.0
	bgm_player.stream = stream
	if stream != null:
		bgm_player.play()
	return true
func update_story_av():
	story_av.update(Time.get_ticks_msec())
	if story_fade:
		story_fade.visible=story_av.fade_alpha>0
		story_fade.color=Color(0,0,0,story_av.fade_alpha)
	if bgm_player:bgm_player.volume_linear=story_av.music_gain
func play_story_sound(sound_name:String):
	if story.skipping:return
	if sound_name.is_empty():loop_sound=false;story_audio.stop();return
	var path="res://audio/"+sound_name.trim_prefix("*").to_lower()+".wav"
	if not ResourceLoader.exists(path):return
	if sound_name.begins_with("*"):
		loop_sound=true;story_audio.stream=load(path);story_audio.play()
	else:story_sfx.stream=load(path);story_sfx.play()

func perform_ai_action(u:Dictionary):
	# Give camera/controls a frame before the next synchronous AI search.
	await get_tree().process_frame
	var plan=battle.choose_ai_plan(u)
	var use_magic=plan.has("spell")
	if plan.is_empty():return
	if original_tempo() and not autoplay and not verifying:camera_to(point(battle.pos(u)),false)
	elif plan.destination!=battle.pos(u) or plan.target!=-1:ensure_visible(u)
	var start=screen_point(battle.pos(u))
	var path=battle.move(u,plan.destination)
	if not path.is_empty():await animate_move(u,start,path)
	busy=true
	if use_magic:
		var target=battle.magic_anchor(plan.center,plan.spell,u)
		if battle.can_cast(u, target, plan.spell):
			await show_tt_group(u,battle.magic_targets(u,target,plan.spell))
			if battle.cast_magic(u,target,plan.spell):await animate_magic(u,target,plan.spell)
	elif plan.target!=-1:
		var target=battle.by_id(plan.target)
		if not target.is_empty() and not u.acted and not u.waited and battle.can_attack(u, target):
			await show_tt_encounter(u,target)
			prepare_projectile_heights()
			if battle.attack(u,target):await animate_attack(target,u)
	# Attack first may leave a movement action available; rescore once.
	if not u.moved and u.acted and battle.result=="":
		plan=battle.ai_plan(u);start=screen_point(battle.pos(u));path=battle.move(u,plan.destination)
		if not path.is_empty():await animate_move(u,start,path)
	u.waited=true;busy=true;refresh();await get_tree().create_timer(0.015 if autoplay else 0.025/play_speed).timeout

func update_scene_fades():
	if not story.active:return
	var now=Time.get_ticks_msec()
	for actor in scene_units:
		if not actor.has("scene_fade"):continue
		var fade:Dictionary=actor.scene_fade;var level=int(actor.get("fade_level",0))
		if story.skipping:level=int(fade.target)
		elif now>int(fade.last)+int(fade.period):level+=signi(int(fade.target)-level);fade.last=now
		actor.fade_level=level
		if level==int(fade.target):actor.erase("scene_fade")
func actor_visible(v:Dictionary) -> bool:
	return not v.get("hidden",false) and (story.active or int(v.get("state",0))!=10)
func draw_actor(v:Dictionary):
	if not actor_visible(v):return
	var p := actor_screen_position(v)
	draw_set_transform(p,0,Vector2(1,0.4));draw_circle(Vector2.ZERO,20*zoom,Color(0,0,0,0.3));draw_set_transform(Vector2.ZERO)
	var team_color=Color("7bddff") if v.team=="blue" else Color("e6c97f") if v.team=="npc" else Color("ff9278")
	if not story.active and not v.get("prop",false):draw_arc(p,20*zoom,0,TAU,32,team_color,2)
	var frame=visual_frame(v)
	if frame.is_empty():return
	var tex:Texture2D=frame.texture
	draw_set_transform_matrix(actor_sprite_transform(v, frame))
	var tint=Color.WHITE if v.id!=flash_id else Color(2,2,2)
	tint.a=1.0-clampf(float(v.get("fade_level",0))/8.0,0,1)
	draw_texture(tex,Vector2.ZERO,tint);draw_set_transform(Vector2.ZERO)

func draw_unit_readouts(actors: Array) -> void:
	var screen := play_rect().grow(-4.0)
	var inspected := pending if battle.cells.has(pending) else hover
	var focused_actor: Dictionary = {}
	for actor in actors:
		if not actor_visible(actor) or actor.get("prop", false) or actor.team not in ["blue", "red", "npc"]:
			continue
		var hp := int(display_hp.get(actor.id, actor.hp))
		if hp <= 0:
			continue
		if int(actor.id) == selected:
			focused_actor = actor
			continue
		draw_unit_readout(actor, hp, screen, battle.pos(actor) == inspected)
	# Keep the active unit's information legible when two units overlap on screen.
	if not focused_actor.is_empty():
		var hp := int(display_hp.get(focused_actor.id, focused_actor.hp))
		draw_unit_readout(focused_actor, hp, screen, true)

func draw_unit_readout(actor: Dictionary, hp: int, screen: Rect2, detailed: bool) -> void:
	var anchor := actor_screen_position(actor)
	if not screen.has_point(anchor):
		return
	var emphasized: bool = int(actor.id) == selected
	var maximum := maxi(1, int(actor.max))
	var remaining := clampf(float(hp) / maximum, 0.0, 1.0)
	var band := Color("#78dba0") if actor.team == "blue" else Color("#ff9b84")
	if actor.team == "npc":
		band = Color("#e8ce83")
	if remaining <= 0.25:
		band = Color("#ffcc66")
	var bar_width := (50.0 if detailed else 32.0) * hud_scale
	var x := clampf(anchor.x - bar_width / 2.0, screen.position.x, screen.end.x - bar_width)
	var bar := Rect2(Vector2(x, minf(anchor.y + 10.0 * hud_scale, screen.end.y - 7.0 * hud_scale)).round(), Vector2(bar_width, 5.0 * hud_scale))
	draw_rect(bar.grow(2.0), Color("#14242af5"))
	draw_rect(bar, Color("#34474c"))
	var fill := Rect2(bar.position, Vector2(bar.size.x * remaining, bar.size.y))
	draw_rect(fill, band)
	if not detailed:
		return

	var line := "%s  %d/%d" % [actor.name, hp, maximum]
	var frame := visual_frame(actor)
	var top := float(frame.get("offset", Vector2(0, -28)).y) * zoom + anchor.y
	var font_size := roundi(14.0 * hud_scale)
	var width := ceilf(font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x) + 20.0 * hud_scale
	var left := clampf(anchor.x - width / 2.0, screen.position.x, screen.end.x - width)
	var tag := Rect2(Vector2(left, maxf(screen.position.y, top - 28.0 * hud_scale)).round(), Vector2(width, 24.0 * hud_scale))
	draw_style_box(selected_tag_style if emphasized else unit_tag_style, tag)
	text_center(line, Vector2(tag.get_center().x, tag.position.y + 17.0 * hud_scale), font_size, Color("#ffe4a0") if emphasized else Color("#f5f4df"))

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
	var elapsed=(Time.get_ticks_msec()/1000.0-float(effect_cloud.time))*float(effect_cloud.get("speed",play_speed))
	var spell=int(init.spell)
	if spell==12 and elapsed>=4:return
	var now_ms=int(elapsed*1000)
	var delta_ms=now_ms-int(effect_cloud.get("previous_ms",0))
	effect_cloud.previous_ms=now_ms
	var camera_offset := render_offset()
	for index in range(init.particles.size()):
		var particle:Array=init.particles[index]
		if spell in [19,47] and index==0:continue
		if spell==58 and index<int(init.targets):continue
		if spell==12:battle.effect_rules.advance_blizzard(particle,delta_ms)
		var relative=battle.effect_rules.particle_position(particle,spell,elapsed)
		var p:Vector2=effect_cloud.center+relative
		if spell in [35,58]:p=(play_rect().get_center()-camera_offset)/zoom+relative
		var action="snow1" if spell==12 else "STAR" if spell in [19,47,64] else "F.RUN1" if spell==58 else "rock%d"%int(init.variants[index])
		var frame=animation_library.sample(int(effect_cloud.classId),action,0,elapsed)
		if frame.is_empty():continue
		draw_set_transform(p*zoom+camera_offset,0,Vector2(zoom,zoom));draw_texture(frame.texture,frame.offset);draw_set_transform(Vector2.ZERO)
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
	var flight_rate=maxf(1.0,presentation_speed())*maxf(1.0,duration/0.45)
	projectile={"origin":origin,"samples":samples,"path":trajectory.get("path",[]),"time":Time.get_ticks_msec()/1000.0,"duration":duration,"interval":interval,"direction":a.direction,"action":action,"indices":indices,"speed":flight_rate}
	await get_tree().create_timer(duration/flight_rate).timeout;projectile.clear()

func projectile_sample_index() -> int:
	if projectile.is_empty():
		return -1
	var elapsed := (Time.get_ticks_msec() / 1000.0 - float(projectile.time)) * float(projectile.speed)
	return mini(projectile.samples.size() - 1, int(elapsed / float(projectile.interval)))

func projectile_render_order(sample_index: int) -> Dictionary:
	if sample_index < 0:
		return {}
	var path: Array = projectile.get("path", [])
	if sample_index >= path.size():
		return {}
	# Collision samples have the same grid positions as the visual flight samples.
	var cell: Vector2i = path[sample_index]
	if not world_cells.has(cell):
		return {}
	return {"depth": float(cell.x + cell.y), "x": float(cell.x), "phase": 1.5, "flight_index": sample_index}

func draw_projectile(sample_index: int) -> void:
	if sample_index < 0:
		return
	var sample: Vector3i = projectile.samples[sample_index]
	var world_position: Vector2 = projectile.origin + Vector2(sample.x, sample.y + sample.z)
	var class_id := int(prop_classes.get("missile", -5001))
	var action := str(projectile.action)
	var sequence: Dictionary = animation_library.sequence(class_id, action, 0)
	var frame: Dictionary = animation_library.sample(class_id, action, 0, float(sequence.timeline[int(projectile.indices[sample_index])].time))
	if frame.is_empty():
		return
	var scale := Vector2(-zoom if int(projectile.direction) in [1, 3] else zoom, zoom)
	var artwork_offset: Vector2 = frame.offset
	var screen := snap_to_raster(world_position * zoom + render_offset() + artwork_offset * scale)
	draw_set_transform(screen, 0.0, scale)
	draw_texture(frame.texture, Vector2.ZERO)
	draw_set_transform(Vector2.ZERO)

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
