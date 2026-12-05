extends Node2D

const LEVELS = preload("res://scripts/level_data.gd").LEVELS
const W = 960.0
const H = 540.0
const GROUND = 475.0
const BALL_R = 19.0
const REST = Vector2(115, 385)
const MAX_PULL = 115.0
const POWER = 6.0

var level_index := 0
var balloons: Array[Vector2] = []
var popped: Array[bool] = []
var obstacles: Array[Rect2] = []
var ball_pos := REST
var ball_vel := Vector2.ZERO
var launched := false
var aiming := false
var aim_pos := REST
var shots_left := 4
var level_won := false
var level_failed := false
var message := ""
var message_time := 0.0

func _ready() -> void:
    get_window().size = Vector2i(960, 540)
    load_level(0)

func load_level(index: int) -> void:
    level_index = clampi(index, 0, LEVELS.size() - 1)
    var data: Dictionary = LEVELS[level_index]
    balloons.clear()
    popped.clear()
    obstacles.clear()
    ball_pos = REST
    ball_vel = Vector2.ZERO
    launched = false
    aiming = false
    level_won = false
    level_failed = false
    shots_left = int(data.shots)
    # 10 deterministic balloon arrangements, scaled by each stage's fixed count.
    var count := int(data.balloons)
    var recipe := int(data.layout)
    for i in range(count):
        var x := 470.0 + float(i % 4) * 95.0 + float(recipe % 3) * 13.0
        var y := 365.0 - float(i / 4) * 82.0 - float((i + recipe) % 3) * 15.0
        match recipe:
            1: x = 545.0 + float(i) * 48.0; y = 390.0 - float(i % 3) * 85.0
            2: x = 610.0 + float(i % 3) * 75.0; y = 360.0 - float(i / 3) * 80.0
            3: x = 470.0 + float(i) * 62.0; y = 320.0 + sin(float(i) * 1.1) * 95.0
            4: x = 520.0 + float(i % 2) * 120.0; y = 385.0 - float(i / 2) * 75.0
            5: x = 510.0 + float(i) * 45.0; y = 385.0 - float(i % 4) * 80.0
            6: x = 650.0 + float(i % 3) * 60.0; y = 390.0 - float(i / 3) * 90.0
            7: x = 490.0 + float(i % 4) * 90.0; y = 280.0 + float(i / 4) * 70.0
            8: x = 560.0 + float(i) * 55.0; y = 390.0 - float(i % 2) * 120.0
            9: x = 480.0 + float(i % 3) * 105.0; y = 350.0 - float(i / 3) * 90.0
        balloons.append(Vector2(clampf(x, 420, 880), clampf(y, 105, 410)))
        popped.append(false)
    # Stage obstacles are fixed from the level's obstacle count and recipe.
    for j in range(int(data.obstacles)):
        var ox := 430.0 + float((j * 127 + recipe * 41) % 420)
        var oy := 420.0 - float((j * 53 + recipe * 17) % 235)
        var width := 42.0 + float((j + recipe) % 3) * 24.0
        obstacles.append(Rect2(ox, oy, width, 13.0))
    message = "LEVEL %03d" % (level_index + 1)
    message_time = 1.2
    queue_redraw()

func _physics_process(delta: float) -> void:
    if message_time > 0.0:
        message_time -= delta
    if launched and not level_won and not level_failed:
        ball_vel.y += 620.0 * delta
        var next_pos := ball_pos + ball_vel * delta
        # Solid screen bounds and floor/ceiling.
        if next_pos.x < BALL_R or next_pos.x > W - BALL_R:
            next_pos.x = clampf(next_pos.x, BALL_R, W - BALL_R)
            ball_vel.x *= -0.78
        if next_pos.y < 70.0:
            next_pos.y = 70.0
            ball_vel.y *= -0.78
        if next_pos.y > GROUND - BALL_R:
            next_pos.y = GROUND - BALL_R
            ball_vel.y *= -0.72
            ball_vel.x *= 0.985
        for rect in obstacles:
            if rect.grow(BALL_R).has_point(next_pos):
                ball_vel.y = -absf(ball_vel.y) * 0.78
                ball_vel.x *= 0.82
                next_pos.y = rect.position.y - BALL_R - 1.0
        for i in range(balloons.size()):
            if not popped[i] and next_pos.distance_to(balloons[i]) < 29.0:
                popped[i] = true
                ball_vel *= 0.96
        ball_pos = next_pos
        if ball_pos.y >= GROUND - BALL_R - 1.0 and absf(ball_vel.x) < 40.0 and absf(ball_vel.y) < 55.0:
            launched = false
            if shots_left > 0 and not all_popped():
                ball_pos = REST
                ball_vel = Vector2.ZERO
        if all_popped():
            level_won = true
            message = "LEVEL CLEARED!"
            message_time = 3.0
        elif shots_left <= 0 and not launched:
            level_failed = true
            message = "OUT OF SHOTS  •  TAP TO RETRY"
            message_time = 3.0
    queue_redraw()

func all_popped() -> bool:
    for p in popped:
        if not p:
            return false
    return true

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            _press(event.position)
        else:
            _release(event.position)
    elif event is InputEventScreenDrag:
        _drag(event.position)
    elif event is InputEventMouseButton:
        if event.button_index == MOUSE_BUTTON_LEFT:
            if event.pressed:
                _press(event.position)
            else:
                _release(event.position)
    elif event is InputEventMouseMotion and aiming:
        _drag(event.position)

func _press(pos: Vector2) -> void:
    if level_won:
        load_level((level_index + 1) % LEVELS.size())
        return
    if level_failed:
        load_level(level_index)
        return
    if not launched and shots_left > 0 and pos.distance_to(REST) < 100.0:
        aiming = true
        aim_pos = pos
    elif level_won == false and pos.x > 840 and pos.y < 75:
        load_level(level_index)

func _drag(pos: Vector2) -> void:
    if aiming:
        aim_pos = REST + (pos - REST).limit_length(MAX_PULL)

func _release(pos: Vector2) -> void:
    if not aiming:
        return
    aiming = false
    aim_pos = REST + (pos - REST).limit_length(MAX_PULL)
    var pull := REST - aim_pos
    if pull.length() > 12.0:
        ball_vel = pull * POWER
        launched = true
        shots_left -= 1

func _draw() -> void:
    # Sky and distant hills
    draw_rect(Rect2(0, 0, W, H), Color("#d9efff"))
    draw_circle(Vector2(820, 95), 43, Color("#ffdc70"))
    draw_colored_polygon(PackedVector2Array([Vector2(0, 390),Vector2(180,250),Vector2(340,390)]), Color("#b9d9c6"))
    draw_colored_polygon(PackedVector2Array([Vector2(230,390),Vector2(460,225),Vector2(700,390)]), Color("#a6d0bb"))
    draw_rect(Rect2(0, GROUND, W, H-GROUND), Color("#7dc66d"))
    draw_line(Vector2(0, GROUND), Vector2(W, GROUND), Color("#468b43"), 5)
    # Slingshot
    draw_line(Vector2(92, 415), Vector2(105, 335), Color("#74482b"), 13)
    draw_line(Vector2(105, 335), Vector2(128, 415), Color("#74482b"), 13)
    # Platforms / hazards
    for rect in obstacles:
        draw_rect(rect, Color("#805d43"))
        draw_line(rect.position, rect.position + Vector2(rect.size.x, 0), Color("#b98a5d"), 4)
    # Balloons
    for i in range(balloons.size()):
        if popped[i]:
            draw_circle(balloons[i] + Vector2(-10, -4), 4, Color("#ff6b65"))
            draw_circle(balloons[i] + Vector2(9, 7), 3, Color("#ff6b65"))
            continue
        var c: Color = [Color("#ff5964"),Color("#ffca3a"),Color("#55c8ff"),Color("#a879ff"),Color("#ff8f45")][i % 5]
        draw_circle(balloons[i], 22, c)
        draw_circle(balloons[i] + Vector2(-7, -8), 6, Color(1,1,1,0.48))
        draw_line(balloons[i] + Vector2(0, 22), balloons[i] + Vector2(0, 45), Color("#8d9ba6"), 2)
    # Spiky ball, with 12 triangular spikes
    var center := ball_pos if launched else REST
    if aiming and not launched:
        draw_line(REST, aim_pos, Color("#526f87"), 3)
        draw_line(REST, REST + (REST - aim_pos) * 1.35, Color("#526f87"), 2, true)
        draw_circle(aim_pos, 5, Color("#526f87"))
    var points := PackedVector2Array()
    for i in range(24):
        var angle := TAU * float(i) / 24.0
        var radius := 27.0 if i % 2 == 0 else BALL_R
        points.append(center + Vector2(cos(angle), sin(angle)) * radius)
    draw_colored_polygon(points, Color("#34495e"))
    draw_circle(center, 12, Color("#b8c7d4"))
    draw_circle(center + Vector2(-4,-4), 4, Color("#f1f6fa"))
    # HUD
    draw_rect(Rect2(18, 15, 300, 48), Color(1,1,1,0.78), true, 10)
    draw_string(ThemeDB.fallback_font, Vector2(34, 45), "SPIKY BALLOONS", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#24394a"))
    draw_string(ThemeDB.fallback_font, Vector2(345, 44), "LEVEL %03d / 100" % (level_index + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("#24394a"))
    draw_string(ThemeDB.fallback_font, Vector2(790, 43), "SHOTS: %d" % shots_left, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#24394a"))
    if message_time > 0.0 or level_won or level_failed:
        draw_rect(Rect2(300, 210, 360, 75), Color(1,1,1,0.9), true, 16)
        draw_string(ThemeDB.fallback_font, Vector2(320, 255), message, HORIZONTAL_ALIGNMENT_CENTER, 320, 24, Color("#24394a"))
    if level_won:
        draw_string(ThemeDB.fallback_font, Vector2(330, 315), "Tap anywhere for next level", HORIZONTAL_ALIGNMENT_CENTER, 300, 17, Color("#367b39"))
    elif not launched and not level_failed:
        draw_string(ThemeDB.fallback_font, Vector2(250, 510), "PULL THE BALL BACK  •  RELEASE TO LAUNCH", HORIZONTAL_ALIGNMENT_CENTER, 460, 18, Color("#28465b"))
