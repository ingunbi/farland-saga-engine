extends RefCounted
# Device-class profile shared by every build. Rules and data are identical on all targets;
# only window handling, layout metrics, labels and input affordances differ.
# Export presets pin the class with a custom feature ("mac", "phone", "tablet"); otherwise
# mobile devices are classified by their physical screen diagonal.
const VERSION:="0.13"
const PHONE_MAX_DIAGONAL_INCHES:=7.0

var form:="desktop" # desktop | phone | tablet
var os_name:="macOS"
var touch:=false

static func classify(mobile:bool,forced:String,diagonal_inches:float) -> String:
	if forced in ["desktop","phone","tablet"]:return forced
	if not mobile:return "desktop"
	return "phone" if diagonal_inches>0 and diagonal_inches<PHONE_MAX_DIAGONAL_INCHES else "tablet"

static func detect():
	var profile=new()
	var forced:=""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--form="):forced=argument.trim_prefix("--form=")
	if forced.is_empty():
		for tag in ["phone","tablet"]:
			if OS.has_feature(tag):forced=tag
		if OS.has_feature("mac"):forced="desktop"
	var diagonal:=0.0
	if OS.has_feature("mobile") and DisplayServer.get_name()!="headless":
		var pixels=Vector2(DisplayServer.screen_get_size());var dpi=float(DisplayServer.screen_get_dpi())
		if dpi>0:diagonal=pixels.length()/dpi
	profile.form=classify(OS.has_feature("mobile"),forced,diagonal)
	profile.os_name=OS.get_name()
	profile.touch=profile.form!="desktop" or DisplayServer.is_touchscreen_available() and OS.has_feature("mobile")
	return profile

func is_phone() -> bool:return form=="phone"
func is_mobile() -> bool:return form!="desktop"

func label() -> String:
	match [os_name,form]:
		["Android","phone"]:return "Android 휴대폰"
		["Android","tablet"]:return "Android 태블릿"
		["iOS","phone"]:return "iPhone"
		["iOS","tablet"]:return "iPad"
	return {"phone":"휴대폰","tablet":"태블릿"}.get(form,"Mac")

func title() -> String:return "파랜드 택틱스 · %s %s"%[label(),VERSION]

# Logical canvas size. Aspect "expand" widens/heightens it to the real screen ratio.
func design_size() -> Vector2i:
	return Vector2i(960,540) if is_phone() else Vector2i(1280,800)

# Button captions: keyboard shortcuts only where a keyboard is the primary input.
func caption(text:String,shortcut:String) -> String:
	return text if touch else (text+" "+shortcut if not shortcut.is_empty() else text)

func help_title() -> String:return label()+" 조작 안내"
func help_text() -> String:
	if touch:
		return "탭: 선택 · 이동/공격 미리보기   같은 칸 다시 탭 또는 확정 버튼: 실행\n한 손가락 드래그: 지도 이동   두 손가락 벌리기/모으기: 확대·축소\n두 손가락 탭 또는 뒤로 가기: 취소·창 닫기\n상단 아군 버튼: 행동할 아군 선택\n이동 · 공격 · 마법 · 대기 · 회전 · 턴 종료: 하단 버튼\n메뉴: 저장 슬롯 · 설정(음량·속도) · 되돌리기 · 격자 · 적 위협 범위 · 기록\n이야기 장면: 화면을 탭하면 다음 대사"
	return "클릭: 선택·이동/공격 미리보기   재클릭 / Enter: 확정\n우클릭: 취소   드래그: 지도 이동\n휠·핀치·+/−: 확대/축소   트랙패드 두 손가락: 이동\n1–9: 아군 선택   Tab / Shift Tab: 행동할 아군 순회\nV: 이동(가려진 칸 우선)   A: 공격   S: 마법·특수기   W: 대기   R: 회전\n방향키: 지도 이동   F: 선택 유닛 보기   M: 전체 지도\n⌘S: 저장   ⌘O: 불러오기   ⌘Z: 되돌리기   ⌘,: 설정\nSpace: 턴 종료   L: 전투 기록   H: 지난 대사   G: 격자   D: 적 위협 범위\n이동 후 공격 모드로 전환 · 연출 중 선택은 끝난 뒤 미리보기
한글 입력 중에도 영문 키 위치로 단축키 사용
적 위에 마우스를 올리면 그 적의 이동·공격 범위 표시\n⌃⌘F: 전체 화면   Esc: 취소·창 닫기   메뉴 막대: 게임·보기·전투·도움말"

# Screen-space layout for a canvas of size (w,h) inside safe-area insets.
# Each entry is [position, size]; action_button is the per-button minimum size.
func layout(w:float,h:float,safe:Rect2) -> Dictionary:
	var l=safe.position.x;var t=safe.position.y;var r=w-safe.end.x;var b=h-safe.end.y
	var right=w-r;var bottom=h-b;var inner=right-l
	if is_phone():
		return {
			"top":[Vector2(l+8,t+6),Vector2(inner-16,50)],
			"roster":[Vector2(l+10,t+62)],
			"hero_card":[Vector2(l+8,bottom-92),Vector2(300,86)],
			"action_bar":[Vector2(right-8-6*86-5*6,bottom-64)],
			"action_button":Vector2(86,58),
			"target_panel":[Vector2(right-308,bottom-202),Vector2(300,130)],
			"menu_panel":[Vector2(right-268,t+62),Vector2(260,bottom-t-70)],
			"result_panel":[Vector2(w/2-210,h/2-115),Vector2(420,230)],
			"hint":[Vector2(l+316,bottom-96),Vector2(maxf(0,inner-324),28)],
			"journal_panel":[Vector2(l+8,t+62),Vector2(330,bottom-t-162)],
			"help_panel":[Vector2(w/2-minf(330,inner/2-8),t+10),Vector2(minf(660,inner-16),bottom-t-20)],
			"story_panel":[Vector2(l+10,bottom-180),Vector2(inner-20,172)],
			"story_caption":[Vector2(l+14,t+10),Vector2(inner-28,34)],
			"story_portrait":Vector2(104,104),
			"play":Rect2(0,t+58,w,bottom-t-58-70),
		}
	var bar_width=(6 if touch else 5)*(116+8)-8
	return {
		"top":[Vector2(l+12,t+12),Vector2(inner-24,66)],
		"roster":[Vector2(l+16,t+88)],
		"hero_card":[Vector2(l+12,bottom-122),Vector2(370,110)],
		"action_bar":[Vector2(right-12-bar_width,bottom-(84 if touch else 76))],
		"action_button":Vector2(116,60 if touch else 52),
		"target_panel":[Vector2(right-340,bottom-(242 if touch else 234)),Vector2(328,144)],
		"menu_panel":[Vector2(right-300,t+88),Vector2(288,minf(bottom-t-106,640))],
		"result_panel":[Vector2(w/2-240,h/2-125),Vector2(480,250)],
		"hint":[Vector2(l+400,bottom-114),Vector2(maxf(0,inner-750),32)],
		"journal_panel":[Vector2(l+12,t+150),Vector2(360,minf(360,bottom-t-290))],
		"help_panel":[Vector2(w/2-330,h/2-235),Vector2(660,470)],
		"story_panel":[Vector2(l+20,bottom-260),Vector2(inner-40,240)],
		"story_caption":[Vector2(l+24,t+20),Vector2(inner-48,38)],
		"story_portrait":Vector2(150,145),
		"play":Rect2(0,t+145,w,bottom-t-280),
	}
