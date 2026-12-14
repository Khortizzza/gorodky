extends Node2D

const TOWN = Rect2(230, 250, 260, 260)
const KON = 1150.0
const PIVKON = 850.0
const PIN = 80.0
const BAT = 170.0
const SAVE = "user://best.save"
# Фігури: [зміщення x, зміщення y, кут у градусах]
const FIGURES = [
	["Паркан", [[-90,0,90],[-45,0,90],[0,0,90],[45,0,90],[90,0,90]]],
	["Ворота", [[-60,-20,90],[-60,60,90],[60,-20,90],[60,60,90],[0,-70,0]]],
	["Колодязь", [[0,-45,0],[0,45,0],[-45,0,90],[45,0,90],[0,0,45]]],
	["Зірка", [[0,0,0],[0,-70,90],[0,70,90],[-75,0,0],[75,0,0]]],
	["Стріла", [[0,40,90],[0,-30,90],[-30,-55,-45],[30,-55,45],[0,100,0]]],
]

var level = 0
var throws = 0
var best = 0
var pins = []
var bat = {}
var line_y = KON
var drag_from = Vector2.ZERO
var drag_time = 0
var dragging = false

func _ready():
	if FileAccess.file_exists(SAVE):
		best = FileAccess.open(SAVE, FileAccess.READ).get_32()
	load_figure()

func body(p, angle, length):
	return {"p": p, "a": angle, "v": Vector2.ZERO, "w": 0.0, "len": length}

func load_figure():
	pins.clear()
	for d in FIGURES[level][1]:
		pins.append(body(TOWN.get_center() + Vector2(d[0], d[1]), deg_to_rad(d[2]), PIN))
	line_y = KON

func ends(b):
	var half = Vector2.from_angle(b.a) * b.len / 2.0
	return [b.p - half, b.p + half]

func _unhandled_input(event):
	if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if level >= FIGURES.size():
		if event.pressed:
			level = 0
			throws = 0
			load_figure()
			queue_redraw()
		return
	if not bat.is_empty():
		return
	var pos = make_input_local(event).position
	if event.pressed:
		dragging = true
		drag_from = pos
		drag_time = Time.get_ticks_msec()
	elif dragging:
		dragging = false
		var swipe = pos - drag_from
		if swipe.y > -60:
			return
		var seconds = max((Time.get_ticks_msec() - drag_time) / 1000.0, 0.05)
		var speed = clamp(swipe.length() / seconds, 900.0, 2200.0)
		bat = body(Vector2(360, line_y), 0.0, BAT)
		bat.v = swipe.normalized() * speed
		bat.w = 9.0 if swipe.x >= 0 else -9.0
		throws += 1

func move(b, dt, friction):
	b.p += b.v * dt
	b.a += b.w * dt
	b.v = b.v.move_toward(Vector2.ZERO, friction * dt)
	b.w = move_toward(b.w, 0.0, friction / 80.0 * dt)

func hit(src, dst):
	var a = ends(src)
	var b = ends(dst)
	var c = Geometry2D.get_closest_points_between_segments(a[0], a[1], b[0], b[1])
	if c[0].distance_to(c[1]) > 20.0:
		return
	var r = c[0] - src.p
	var v = src.v + Vector2(-r.y, r.x) * src.w
	var n = c[1] - c[0]
	if n.length() < 0.5:
		n = dst.p - src.p
	n = n.normalized()
	var closing = (v - dst.v).dot(n)
	if closing <= 0:
		return
	dst.v += n * closing * 0.9
	dst.w += (c[1] - dst.p).cross(n) * closing / 1500.0
	src.v -= n * closing * 0.2

func _physics_process(delta):
	if bat.is_empty():
		queue_redraw()
		return
	var dt = delta / 8.0
	for step in 8:
		move(bat, dt, 450.0)
		for p in pins:
			move(p, dt, 650.0)
			hit(bat, p)
		for p in pins:
			for q in pins:
				if not is_same(p, q) and p.v.length() > 20:
					hit(p, q)
	var moving = bat.v.length() > 30 and Rect2(-200, -200, 1120, 1680).has_point(bat.p)
	for p in pins:
		if p.v.length() > 5:
			moving = true
	if not moving:
		end_throw()
	queue_redraw()

func end_throw():
	bat = {}
	var left = []
	for p in pins:
		var e = ends(p)
		p.v = Vector2.ZERO
		p.w = 0.0
		if Rect2(e[0], Vector2.ZERO).expand(e[1]).grow(9).intersects(TOWN):
			left.append(p)
	if left.size() < pins.size():
		line_y = PIVKON
	pins = left
	if pins.is_empty():
		level += 1
		if level < FIGURES.size():
			load_figure()
		elif best == 0 or throws < best:
			best = throws
			FileAccess.open(SAVE, FileAccess.WRITE).store_32(best)

func text(s, y, size = 36):
	draw_string(ThemeDB.fallback_font, Vector2(0, y), s, HORIZONTAL_ALIGNMENT_CENTER, 720, size, Color.WHITE)

func stick(b, color, width):
	var e = ends(b)
	draw_line(e[0], e[1], color, width, true)
	for point in e:
		draw_circle(point, width / 2.0, color.darkened(0.25))

func _draw():
	draw_rect(Rect2(0, 0, 720, 1280), Color("4f7a3a"))
	draw_rect(TOWN, Color("c9b183"))
	draw_rect(TOWN, Color.WHITE, false, 5)
	for y in [KON, PIVKON]:
		draw_line(Vector2(160, y), Vector2(560, y), Color.WHITE if y == line_y else Color(1, 1, 1, 0.3), 6)
	for p in pins:
		stick(p, Color("f2d7a0"), 20.0)
	stick(bat if not bat.is_empty() else body(Vector2(360, line_y), 0.0, BAT), Color("7a3f1d"), 24.0)
	if level >= FIGURES.size():
		text("Перемога! Кидків: %d" % throws, 660, 48)
		text("Найкращий результат: %d. Торкніться, щоб почати знову" % best, 730, 28)
		return
	text("%d/%d  %s" % [level + 1, FIGURES.size(), FIGURES[level][0]], 70, 44)
	text("Кидків: %d    Рекорд: %s" % [throws, str(best) if best else "—"], 130, 30)
	text("Проведіть пальцем угору, щоб кинути біту", 1240, 26)
