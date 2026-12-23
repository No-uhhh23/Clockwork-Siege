class_name KsGlyphs
## Every letter the game can show, drawn before it is needed.
## Why: with the render thread on "Separate" (surges need it) Godot 4.8 isn't safe when an image is changed after it was handed to a
## texture. Godot does that itself when a text needs a letter it hasn't drawn at that size: the main thread adds it to the font's
## picture while the render thread may be copying that picture. Now and then that frees the memory under one of them: a crash.
## So the letters are all drawn here, while the render thread is held, and none is added later.
## Rules for new UI:
##  - text made by Kit (label, rich, btn) with any size: nothing to do, Kit.fs() calls need(). A size that isn't in SIZES costs a short
##    stall the first time it is used, so add it there.
##  - a size set another way (add_theme_font_size_override, [font_size=], draw_string): add it to SIZES. A new outline: OUTLINES. A title above 34: BIG.
##    A Label3D: WORLD. Japanese at a new size: JP. A new symbol or kanji in a script or data file: SYMBOLS / KANJI.
##  - your own picture: never change an Image after ImageTexture.create_from_image / update. Make a new Image for every update.
## tests/glyph_test.gd walks the menus and fails when a letter, size or symbol is missing.

const SIZES: Array[int] = [14, 15, 16, 17, 18, 19, 20, 22, 26, 30, 34]
const OUTLINES: Array[int] = [0, 1, 6]      # 1 = the shadow of a label, 6 = Kit.on_world
const BIG := {21: [0, 1, 6], 23: [0, 1], 28: [0, 1], 40: [0, 1], 46: [0, 1, 6, 8], 48: [0, 1, 10], 54: [0, 1], 58: [0, 1, 14], 64: [0, 1, 12], 84: [0, 1]}   # titles: the upright serif only
const WORLD := [[true, 30, 10], [true, 34, 10], [true, 30, 0], [true, 34, 0], [false, 17, 0], [false, 17, 1]]   # at scale 1: FX.text, tooltips in a window of their own
const JP := [15, 16, 17]                    # sizes Kit.jp is used at (after Kit.fs)
const SYMBOLS := "°·×Ōōū–—’“”…‹›←↑→↓↺−∞⌂▲◆◇●★☆☰⚔⚠✓✕❚"
const KANJI := "〇うえかきくしたちつてのはりれろ一七万三下不中串之九亀二五亡人仁伊住侍備入八六兵具冥凰刀刃切刺前剣動勢勾十千半印却原友合名善喰四団国土地坂坊垣城堂墜士大天太奉姓嫁子守安家密射将導居山峡島崩嵐巣師幡年府廃建弁弓引弘弩影後御徹心必忍忘息慶憑房打拍掛撃散斬旋旗日星時晶曜最月朝本村条林柄柳桜棒業極槍橋機櫓正武歯死段毒毘気法波注浪海深淵渡湖滅漆潮火灰灼炎為烏焔焦煙照熱燠燼片牙牛犬狐狗狙狼猿獄獣玄玉王球生甲発百盟目眼矢石砦砲破硝磁磔神種竜第筋筒箭篠紅紫組絡縄繰罰群老者舎船荼華菱落葉蒸蔵薬藻虚蛇蛛蛸蜂蜘血行術計谷貫賀赤超足車軍転軽輪迦送通連過道都配野金鉄鉛銃鍵鎌鎖鏡鐘長門閃関闇陣陰陽隊雨雪雷電霜霰面頭風餓館首骸髏髑鬼魂魔鯉鯰鳳鳴鷹麒麟黄黒鼓龍"

static var _go := Semaphore.new()
static var _held := Semaphore.new()
static var _ci := RID()
static var _z := 0.0           # the text scale the letters are drawn at; the window is pinned to it
static var _sizes := {}        # sizes done at _z
static var _text := ""
static var _turn := 0
static var ms := 0.0           # what it has cost so far (tests read it)

static func _root() -> Window: return (Engine.get_main_loop() as SceneTree).root
static func _wait() -> void: _held.post(); _go.wait()

## run f while the render thread stands still between two commands: nothing reads a font's picture then
static func _hold(f: Callable) -> void:
	var t0 := Time.get_ticks_usec()
	_ci = RenderingServer.canvas_item_create()
	if RenderingServer.is_on_render_thread(): f.call()   # "Safe": one thread, nothing to hold
	else:
		RenderingServer.call_on_render_thread(_wait); _held.wait()
		f.call()
		_go.post()
	RenderingServer.free_rid(_ci)
	ms += (Time.get_ticks_usec() - t0) / 1000.0

static func _draw(f: Font, s: String, size: int, o: int, z: float) -> void:
	var n := 4 if size * z <= 16.0 else 2 if size * z <= 20.0 else 1   # small letters have up to four pictures, a part of a pixel apart
	for i in n:
		var p := Vector2(float(i) / n, 0)
		if o == 0: f.draw_string(_ci, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color.WHITE, 3, TextServer.DIRECTION_AUTO, TextServer.ORIENTATION_HORIZONTAL, z)
		else: f.draw_string_outline(_ci, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, o, Color.WHITE, 3, TextServer.DIRECTION_AUTO, TextServer.ORIENTATION_HORIZONTAL, z)

static func _size(size: int) -> void:
	_sizes[size] = true
	for f in [Kit.serif, Kit.serif_b]:
		for o in OUTLINES: _draw(f, _text, size, o, _z)

## Kit.fs: a size nobody listed
static func need(size: int) -> void:
	if _z > 0.0 and not _sizes.has(size) and not BIG.has(size): _hold(_size.bind(size))

static func _all() -> void:
	for s in SIZES: _size(s)
	for s in BIG:
		for o in BIG[s]: _draw(Kit.serif, _text, s, o, _z)
	for s in JP:
		for o in [0, 1]: _draw(Kit.jp, KANJI, s, o, _z)

static func natural() -> float:
	var s := _root().get_stretch_transform().get_scale()
	return maxf(s.x, s.y)

## called once by UI, before the first text
static func begin() -> void:
	if DisplayServer.get_name() == "headless": return   # nothing is drawn, and no window to match
	_text = "fi fl ff ffi ffl "
	for c in range(33, 127): _text += char(c)
	_text += " " + SYMBOLS
	_set_scale()
	_hold(func():
		for q in WORLD: _draw(Kit.serif_b if q[0] else Kit.serif, _text, q[1], q[2], 1.0))
	_root().size_changed.connect(resized)

## the window or the interface size changed: the text keeps its old scale until the change has settled, then gets the new letters
static func resized() -> void:
	if _z <= 0.0 or is_equal_approx(natural(), _z): return
	_turn += 1
	var me := _turn
	await (Engine.get_main_loop() as SceneTree).create_timer(0.3, true, false, true).timeout
	if me == _turn: _set_scale()

static func _set_scale() -> void:
	var z := natural()
	if is_equal_approx(z, _z): return
	_z = z; _sizes.clear()
	_hold(_all)
	_root().oversampling_override = z
