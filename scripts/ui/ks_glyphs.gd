class_name KsGlyphs
## Every letter the game can show, drawn before it is needed.
## Why: with the render thread on "Separate" (surges need it) Godot 4.8 isn't safe when an image is changed after it was handed to a
## texture. Godot does that itself when a text needs a letter it hasn't drawn at that size: the main thread adds it to the font's
## picture while the render thread may be copying that picture. Now and then that frees the memory under one of them: a crash.
## So the letters are drawn here, all of a size at once and while the render thread is held, and none is added to it later.
## The lists are drawn over the first frames; a size that is needed sooner (or isn't listed) is drawn on the spot by Kit.fs().
## Rules for new UI:
##  - text made by Kit (label, rich, btn), any size: safe. Add a new size to SIZES (above 34: TITLES), else its first use is a short stall.
##  - a size set another way (add_theme_font_size_override, [font_size=], draw_string) must be in SIZES; a new outline in OUTLINES / TITLES.
##    A Label3D: WORLD. Japanese at a new size: JP. A new symbol or kanji in a script or data file: SYMBOLS / KANJI.
##  - your own picture: never change an Image after ImageTexture.create_from_image / update. Make a new Image for every update.
## tests/glyph_test.gd walks the menus and fails when a letter, size or symbol is missing.

enum { SERIF, BOLD, JAPANESE }
const SIZES: Array[int] = [17, 16, 15, 14, 18, 19, 20, 22, 24, 26, 29, 30, 32, 34]   # both serifs; drawn in this order
const OUTLINES: Array[int] = [0, 1, 6]                                   # 1 = a label's shadow, 6 = Kit.on_world
const TITLES := {11: [0], 21: [0, 1, 6], 23: [0, 1], 28: [0, 1], 40: [0, 1], 46: [0, 1, 6, 8], 48: [0, 1, 10], 54: [0, 1, 6], 58: [0, 1, 14],
	64: [0, 1, 12], 84: [0, 1]}                                          # (11: the minimap) upright only, but:
const TITLES_BOLD := {11: [0, 3], 21: [0, 1], 23: [0, 1], 28: [0, 1]}
const JP: Array[int] = [15, 16, 17, 34]                                  # sizes Kit.jp is used at (after Kit.fs)
const WORLD := [[BOLD, 30, 0], [BOLD, 30, 10], [BOLD, 34, 0], [BOLD, 34, 10], [SERIF, 17, 0], [SERIF, 17, 1]]   # at scale 1: FX.text; tooltips in a window of their own
const SYMBOLS := "°·×Ōōū–—’“”…‹›←↑→↓↺−∞⌂▲◆◇●★☆☰⚔⚠✓✕❚"
const KANJI := "〇うえかきくしたちつてのはりれろ一七万三下不中串之九亀二五亡人仁伊住侍備入八六兵具冥凰刀刃切刺前剣動勢勾十千半印却原友合名善喰四団国土地坂坊垣城堂墜士大天太奉姓嫁子守安家密射将導居山峡島崩嵐巣師幡年府廃建弁弓引弘弩影後御徹心必忍忘息慶憑房打拍掛撃散斬旋旗日星時晶曜最月朝本村条林柄柳桜棒業極槍橋機櫓正武歯死段毒毘気法波注浪海深淵渡湖滅漆潮火灰灼炎為烏焔焦煙照熱燠燼片牙牛犬狐狗狙狼猿獄獣玄玉王球生甲発百盟目眼矢石砦砲破硝磁磔神種竜第筋筒箭篠紅紫組絡縄繰罰群老者舎船荼華菱落葉蒸蔵薬藻虚蛇蛛蛸蜂蜘血行術計谷貫賀赤超足車軍転軽輪迦送通連過道都配野金鉄鉛銃鍵鎌鎖鏡鐘長門閃関闇陣陰陽隊雨雪雷電霜霰面頭風餓館首骸髏髑鬼魂魔鯉鯰鳳鳴鷹麒麟黄黒鼓龍"

static var _go := Semaphore.new()
static var _held := Semaphore.new()
static var _ci := RID()
static var _text := ""
static var _z := 0.0           # the text scale in use: the window is pinned to it, so no text is ever drawn at another
static var _zn := 0.0          # the one being drawn (the window or the interface size changed), used once its letters are complete
static var _done := {}         # [font, size, outline, scale] drawn
static var _queue := []        # ... still to draw
static var _extra := {}        # sizes asked for that no list has (tests read it)
static var _turn := 0
static var ms := 0.0           # what it has cost so far (tests read it)

static func _tree() -> SceneTree: return Engine.get_main_loop() as SceneTree
static func _wait() -> void: _held.post(); _go.wait()
static func idle() -> bool: return _queue.is_empty()

## draws jobs from the list, at least one, until `budget` ms are used, while the render thread stands still between two commands:
## nothing reads a font's picture then. (Only these draws may run in here: a call that waits for the render thread would never return.)
static func _draw(jobs: Array, budget := INF) -> void:
	var t0 := Time.get_ticks_usec()
	var one := RenderingServer.is_on_render_thread()   # "Safe": one thread, nothing to hold
	_ci = RenderingServer.canvas_item_create()
	if not one: RenderingServer.call_on_render_thread(_wait); _held.wait()
	var t1 := Time.get_ticks_usec()
	while jobs.size():
		var j: Array = jobs.pop_front()
		if not _done.has(j): _done[j] = true; _job(j[0], j[1], j[2], j[3])
		if Time.get_ticks_usec() - t1 > budget * 1000.0: break
	if not one: _go.post()
	RenderingServer.free_rid(_ci)
	ms += (Time.get_ticks_usec() - t0) / 1000.0

static func _job(font: int, size: int, o: int, z: float) -> void:
	var f: Font = [Kit.serif, Kit.serif_b, Kit.jp][font]
	var s := KANJI if font == JAPANESE else _text
	var n := 4 if size * z <= 16.0 else 2 if size * z <= 20.0 else 1   # small letters have up to four pictures, a part of a pixel apart
	for i in n:
		var p := Vector2(float(i) / n, 0)
		if o == 0: f.draw_string(_ci, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color.WHITE, 3, TextServer.DIRECTION_AUTO, TextServer.ORIENTATION_HORIZONTAL, z)
		else: f.draw_string_outline(_ci, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, o, Color.WHITE, 3, TextServer.DIRECTION_AUTO, TextServer.ORIENTATION_HORIZONTAL, z)

static func _jobs(size: int, z: float) -> Array:
	var out := []
	if TITLES.has(size):
		for o in TITLES[size]: out.append([SERIF, size, o, z])
		for o in TITLES_BOLD.get(size, []): out.append([BOLD, size, o, z])
	else:
		for f in [SERIF, BOLD]:
			for o in OUTLINES: out.append([f, size, o, z])
	if size in JP:
		for o in [0, 1]: out.append([JAPANESE, size, o, z])
	return out

## Kit.fs: text of this size is coming
static func need(size: int) -> void:
	if _z <= 0.0 or _done.has([SERIF, size, 1, _z]) and _queue.is_empty(): return
	var todo := _jobs(size, _z).filter(func(j): return not _done.has(j))
	if todo.is_empty(): return
	if not (size in SIZES or TITLES.has(size)) and not _extra.has(size):
		_extra[size] = true
		if _zn != _z: _queue.append_array(_jobs(size, _zn))
	_draw(todo)

static func natural() -> float:
	var s := _tree().root.get_stretch_transform().get_scale()
	return maxf(s.x, s.y)

## called once by UI, before the first text
static func begin() -> void:
	if DisplayServer.get_name() == "headless": return   # nothing is drawn, and no window to match
	_text = "fi fl ff ffi ffl "
	for c in range(33, 127): _text += char(c)
	_text += " " + SYMBOLS
	_z = natural(); _zn = _z
	_tree().root.oversampling_override = _z
	_fill()
	need(17)   # the theme's own size
	for w in WORLD: _queue.append(w + [1.0])
	_tree().process_frame.connect(_tick)
	_tree().root.size_changed.connect(resized)

static func _fill() -> void:
	_queue.clear()
	for s in SIZES + TITLES.keys() + _extra.keys(): _queue.append_array(_jobs(s, _zn))

static func _tick() -> void:
	if _queue.is_empty(): return
	_draw(_queue, 5.0)
	if _queue.is_empty() and _zn != _z:
		_z = _zn; _tree().root.oversampling_override = _z

## the window or the interface size changed: the text keeps its old scale until the change has settled and the new letters are drawn
static func resized() -> void:
	if _z <= 0.0: return
	_turn += 1
	var me := _turn
	await _tree().create_timer(0.3, true, false, true).timeout
	if me != _turn or is_equal_approx(natural(), _zn): return
	_zn = natural(); _fill()
	for w in WORLD: _queue.append(w + [1.0])
