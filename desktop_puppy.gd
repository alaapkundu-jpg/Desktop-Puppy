
extends Node2D
@onready var puppy = $AnimatedSprite2D
var walk_speed = 150
var run_speed = 300
var speed = 150
var direction = 1
var paused = false
var dragging = false
var clicked = false
var drag_start = Vector2.ZERO
var drag_offset = Vector2.ZERO
var doing_action = false
var dog_hidden = false
var ball: Sprite2D
var fetch = false
var home_position = Vector2.ZERO
var target_position = Vector2.ZERO
var fetch_state = "chasing"
var screen_size = Vector2.ZERO
var empty_bowl: Sprite2D
var full_bowl: Sprite2D
var food_bag: Sprite2D
var food_drag = false
var feed = "off"
var eating = 0.0
var doghouse: Sprite2D
var bowl_position = Vector2(850, 540)
func _ready():
	randomize()
	var screen = DisplayServer.screen_get_size()
	get_window().size = screen
	get_window().position = Vector2i.ZERO
	screen_size = get_viewport_rect().size
	puppy.scale = Vector2(3, 3)
	puppy.play("walk")
	target_position = puppy.position
	puppy.animation_finished.connect(_on_animation_finished)
	ball = Sprite2D.new()
	ball.texture = load("res://artwork/red_ball.png")
	ball.scale = Vector2(1, 1)
	ball.hide()
	add_child(ball)
	empty_bowl = Sprite2D.new()
	empty_bowl.texture = load("res://artwork/bowl_empty.png")
	empty_bowl.position = bowl_position
	empty_bowl.scale = Vector2(2, 2)
	empty_bowl.hide()
	add_child(empty_bowl)
	full_bowl = Sprite2D.new()
	full_bowl.texture = load("res://artwork/bowl_kibble.png")
	full_bowl.position = bowl_position
	full_bowl.scale = Vector2(2, 2)
	full_bowl.hide()
	add_child(full_bowl)
	food_bag = Sprite2D.new()
	food_bag.texture = load("res://artwork/dog_food_bag.png")
	food_bag.position = Vector2(600, 500)
	food_bag.scale = Vector2(2, 2)
	food_bag.hide()
	add_child(food_bag)
	doghouse = Sprite2D.new()
	doghouse.texture = load("res://artwork/doghouse.png")
	doghouse.position = Vector2(1050, 540)
	doghouse.scale = Vector2(3, 3)
	add_child(doghouse)
func _process(delta):
	if dog_hidden or paused or dragging or doing_action:
		return
	if fetch:
		var destination = target_position if fetch_state == "chasing" else home_position
		move_dog(destination, delta)
		if puppy.position.distance_to(destination) < 10:
			if fetch_state == "chasing":
				fetch_state = "returning"
			else:
				fetch = false
				ball.hide()
				puppy.play("walk")
		if fetch and fetch_state == "returning":
			ball.position = puppy.position + Vector2(25 * direction, -5)
		return
	if feed == "approach":
		var destination = bowl_position - Vector2(55, 0)
		move_dog(destination, delta)
		if puppy.position.distance_to(destination) < 10:
			feed = "eating"
			eating = 4
			puppy.play("licking1")
		return
	if feed == "eating":
		eating -= delta
		if eating <= 0:
			feed = "finishing"
			doing_action = true
			puppy.play("licking2")
		return
	if puppy.position.distance_to(target_position) < 20:
		target_position = Vector2(randf_range(180, screen_size.x - 180), randf_range(180, screen_size.y - 180))
	move_dog(target_position, delta)
func move_dog(target, delta):
	direction = 1 if target.x > puppy.position.x else -1 if target.x < puppy.position.x else direction
	puppy.flip_h = direction == -1
	puppy.position = puppy.position.move_toward(target, speed * delta)
	puppy.position.x = clamp(puppy.position.x, 180.0, screen_size.x - 180.0)
	puppy.position.y = clamp(puppy.position.y, 180.0, screen_size.y - 180.0)
func _input(event):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if dog_hidden and event.double_click and over(doghouse, get_global_mouse_position()):
				wake_dog()
			elif not dog_hidden:
				if food_bag.visible and over(food_bag, get_global_mouse_position()):
					food_drag = true
					drag_offset = food_bag.position - get_global_mouse_position()
				elif over(puppy, get_global_mouse_position()):
					clicked = true
					drag_start = get_global_mouse_position()
					drag_offset = puppy.position - drag_start
		else:
			if food_drag:
				food_drag = false
				if over(empty_bowl, food_bag.position):
					pour_food()
			elif clicked:
				if dragging and over(doghouse, puppy.position):
					hide_dog()
				elif dragging:
					paused = false
					speed = walk_speed
					puppy.play("walk")
				else:
					paused = not paused
					puppy.play("idle" if paused else "walk")
				dragging = false
				clicked = false
	if event is InputEventMouseMotion:
		if food_drag:
			food_bag.position = get_global_mouse_position() + drag_offset
		elif clicked and not dog_hidden:
			if get_global_mouse_position().distance_to(drag_start) > 8:
				dragging = true
				paused = true
			if dragging:
				puppy.position = get_global_mouse_position() + drag_offset
				puppy.position.x = clamp(puppy.position.x, 180.0, screen_size.x - 180.0)
				puppy.position.y = clamp(puppy.position.y, 180.0, screen_size.y - 180.0)
	if event is InputEventKey and event.pressed and not event.echo and not dog_hidden:
		match event.keycode:
			KEY_1:
				start_fetch()
			KEY_2:
				start_feeding()
			KEY_B:
				play_action("bark")
			KEY_G:
				play_action("stretching")
			KEY_I:
				play_action("itching")
			KEY_L:
				play_action("licking1")
			KEY_R:
				start_moving("run", run_speed)
			KEY_S:
				paused = true
				puppy.play("sleeping")
			KEY_W:
				start_moving("walk", walk_speed)
			KEY_SPACE:
				paused = true
				puppy.play("sitting")
func start_fetch():
	if paused or fetch or feed != "off":
		return
	home_position = puppy.position
	target_position = get_global_mouse_position()
	target_position.x = clamp(target_position.x, 180.0, screen_size.x - 180.0)
	target_position.y = clamp(target_position.y, 180.0, screen_size.y - 180.0)
	if target_position.distance_to(home_position) < 80:
		target_position = home_position + Vector2(250 * direction, 0)
		target_position.x = clamp(target_position.x, 180.0, screen_size.x - 180.0)
	ball.position = target_position
	ball.show()
	fetch = true
	fetch_state = "chasing"
	puppy.play("run")
func start_feeding():
	if paused or feed != "off" or fetch:
		return
	empty_bowl.show()
	food_bag.position = Vector2(600, 500)
	food_bag.show()
	feed = "setup"
func pour_food():
	food_bag.hide()
	empty_bowl.hide()
	full_bowl.show()
	feed = "approach"
	puppy.play("run")
func _on_animation_finished():
	if feed == "finishing":
		full_bowl.hide()
		feed = "off"
	doing_action = false
	puppy.play("idle" if paused else "walk")
func over(object, position):
	if object == null or not object.visible:
		return false
	var texture
	if object is AnimatedSprite2D:
		texture = object.sprite_frames.get_frame_texture(object.animation, object.frame)
	else:
		texture = object.texture
	if texture == null:
		return false
	var size = texture.get_size() * object.scale
	return Rect2(-size / 2, size).has_point(object.to_local(position))
func play_action(animation):
	paused = false
	doing_action = true
	puppy.play(animation)
func start_moving(animation, new_speed):
	paused = false
	doing_action = false
	speed = new_speed
	puppy.play(animation)
func hide_dog():
	dog_hidden = true
	puppy.hide()
func wake_dog():
	dog_hidden = false
	puppy.show()
	paused = false
	speed = walk_speed
	puppy.play("walk")
