class_name Player
extends CharacterBody2D

# --- movement settings --- 
@export var move_speed := 300.0
@export var ground_accel := 2000.0
@export var air_accel := 900.0
@export var ground_friction := 1800.0
@export var jump_velocity := -450.0
@export var gravity := 1200.0
@export var push_speed := 150.0

@export var max_jumps := 2

# --- dash settings ---
@export var dash_speed := 850.0
@export var dash_duration := 0.16
@export var dash_cooldown := 0.65
@export_range(0.0, 1.0, 0.05) var dash_impact_transfer := 0.5
@export_range(0.0, 1.0, 0.05) var air_dash_vertical_momentum := 1.0



# --- player state ---
var jumps_remaining := 0
var team := 0

var pending_overhead_launch_y: float = 0.0

var facing_direction := 1.0

# --- dash state and timers ---
var is_dashing := false
var dash_time_left := 0.0
var dash_cooldown_left := 0.0
var dash_direction := Vector2.RIGHT
var dash_velocity := Vector2.ZERO
var dash_exit_velocity := Vector2.ZERO
var dash_started_in_air := false

# tracks objects already hit during the current dash
var dash_hit_targets: Dictionary = {}

@onready var animated_sprite = $AnimatedSprite2D

@onready var input: PlayerInput = $PlayerInput
@onready var grapple: Grapple = $Grapple
@onready var grappleable: Grappleable = $Grappleable

@onready var grapple_indicator: AnimatedSprite2D = $GrappleIndicator

# --- overhead escape ---
@export var overhead_jump_impulse := 500.0
@export var overhead_player_launch_velocity := -350.0
@export var overhead_restore_delay := 0.12

var overhead_exceptions: Dictionary = {}

@onready var overhead_detector: Area2D = $OverheadDectector




func _physics_process(delta: float) -> void:
	input.poll()
	if input.fire_pressed:
		show_grapple_indicator()
	
	_apply_pending_overhead_launch()
		
	_update_overhead_escape(delta)
	dash_cooldown_left = maxf(dash_cooldown_left - delta, 0.0)
	
	if input.dash_pressed and dash_cooldown_left <= 0.0 and not is_dashing:
		_start_dash()
		
	var dash_frame := is_dashing
	
	if dash_frame:
		dash_time_left -= delta
		
		velocity = dash_velocity
		
	else:
		velocity.y += gravity * delta
		_apply_horizontal_input(delta)
		
		if is_on_floor():
			jumps_remaining = max_jumps
		
		if input.jump_pressed and jumps_remaining > 0:
			velocity.y = jump_velocity
			jumps_remaining -= 1
			_apply_pending_overhead_launch()
			
		grapple.tick(input, delta)
	move_and_slide()
	
	if dash_frame:
		# checks whether the dash hit anything
		_apply_dash_impacts()
		
		if dash_time_left <= 0.0:
			is_dashing = false
			
		if dash_started_in_air:
			
			var carried_x := dash_exit_velocity.x
			
			if signf(carried_x) != dash_direction.x:
				carried_x = 0.0
			
			velocity.x = dash_direction.x * maxf(absf(carried_x), move_speed)
			velocity.y = 0.0
			
			
			#velocity.x = dash_exit_velocity.x
			#velocity.y = dash_exit_velocity.y * air_dash_vertical_momentum
		else:
			velocity = Vector2(dash_direction.x * move_speed, 0.0)
	else:
		_push_bodies()
		
func _start_dash() -> void:
	is_dashing = true
	dash_time_left = dash_duration
	dash_cooldown_left = dash_cooldown
	
	# save the momentum the player had before dashing
	dash_started_in_air = not is_on_floor()
	dash_exit_velocity = velocity
	
	var direction := signf(input.move_axis)

	if direction == 0.0:
		direction = facing_direction
	
	dash_direction = Vector2(direction, 0.0)
	dash_velocity = dash_direction * dash_speed
	velocity = dash_velocity
	
	dash_hit_targets.clear()
	grapple.release()
	
func _apply_dash_impacts() -> void:
	var player_mass := maxf(grappleable.mass_value, 0.01)
	
	for i in get_slide_collision_count():
		var collision := get_slide_collision(i)
		var normal := collision.get_normal()
		
		if normal.dot(dash_direction) > -0.5:
			continue
		var target := collision.get_collider() as Node2D
		
		if target == null:
			continue
			
		var target_id := target.get_instance_id()
		
		#each target can only be hit once per dash
		if dash_hit_targets.has(target_id):
			continue
			
		var target_grappleable := target.get_node_or_null("Grappleable") as Grappleable
		var impulse := dash_velocity * player_mass * dash_impact_transfer
		
		if target_grappleable != null:
			target_grappleable.apply_impulse(impulse)
			
		elif target is RigidBody2D:
			var body := target as RigidBody2D
			var contact_offset := collision.get_position() - body.global_position
			body.apply_impulse(impulse, contact_offset)
		else:
			continue
			
		# DEBUG: shows which objects are being hit
		#print("DASH HIT: ", target.name, " | Impulse: ", impulse)
		
		dash_velocity -= impulse / player_mass
		velocity = dash_velocity
		
		dash_hit_targets[target_id] = true
		
func _apply_horizontal_input(delta: float) -> void:
	var axis := input.move_axis
	if axis != 0.0:
		facing_direction = signf(axis)
		animated_sprite.flip_h = facing_direction < 0
		
	if axis == 0:
		animated_sprite.play("idle")
	else:
		animated_sprite.play("run")
		
	if axis == 0.0:
		if is_on_floor():
			velocity.x = move_toward(velocity.x, 0.0, ground_friction * delta)
		return
		
		
		
	var already_faster := signf(velocity.x) == signf(axis) and absf(velocity.x) > move_speed
	
	if already_faster:
		return
	var accel := ground_accel if is_on_floor() else air_accel
	velocity.x = move_toward(velocity.x, axis * move_speed, accel * delta)

func _push_bodies() -> void:
	if input.move_axis == 0.0:
		return
		
	# checks every collision from the most recent move_and_slide() call
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var normal := c.get_normal()
		
		var dir := signf(-normal.x)
		
		# only push sideways, and only in the direction the player is pressing
		# & ignore floor and ceiling collisions
		if absf(normal.x) <= 0.5 or dir != signf(input.move_axis):
			continue
			
		var collider := c.get_collider()
		
		if collider is RigidBody2D:
			# push physics objects; heavier objects receive less velocity
			var body := collider as RigidBody2D
			var speed := push_speed / body.mass
			
			if body.linear_velocity.x * dir < speed:
				body.linear_velocity.x = dir * speed
				
		elif collider is Player:
			var other := collider as Player
			var speed := push_speed / other.grappleable.mass_value
			
			if other.velocity.x * dir < speed:
				other.velocity.x = dir * speed
				
func _ready() -> void:
	
	add_to_group("players")
	
	# reduce collision recovery margin to improve tsability when players stand on each other
	safe_margin = 0.01
	
func _update_overhead_escape(delta: float) -> void:
	
	# get all bodies currently detected above 
	var detected_bodies := overhead_detector.get_overlapping_bodies()
	
	
	# restore previous collision exceptions
	
	
	for body in overhead_exceptions.keys():
		
		if not is_instance_valid(body):
			overhead_exceptions.erase(body)
			continue
			
		if detected_bodies.has(body):
			overhead_exceptions[body] = overhead_restore_delay
			
		else:
			overhead_exceptions[body] -= delta
			
			if overhead_exceptions[body] <= 0.0:
				remove_collision_exception_with(body)
				body.remove_collision_exception_with(self)
				
				overhead_exceptions.erase(body)
				
	#check player input
	
	var wants_horizontal_escape := (
		input.move_axis != 0.0
		or input.dash_pressed
	)
	
	for body in detected_bodies:
		
		if not is_instance_valid(body):
			continue
			
		if body == self:
			continue
			
		if not body is PhysicsBody2D:
			continue
		
		# jump interaction
		
		
		if input.jump_pressed:
			
			if body is Player:
				
				var other := body as Player
				
				other.pending_overhead_launch_y = minf(
					other.pending_overhead_launch_y,
					overhead_player_launch_velocity
				)
				
			elif body is RigidBody2D:
				
				var crate := body as RigidBody2D
				
				crate.apply_central_impulse(
					Vector2.UP * overhead_jump_impulse
				)
				
		
		# horizontal escape
		
		elif wants_horizontal_escape:
			if is_on_floor():
				if overhead_exceptions.has(body):
					continue
					
				add_collision_exception_with(body)
				body.add_collision_exception_with(self)
				
				overhead_exceptions[body] = overhead_restore_delay
				
func _apply_pending_overhead_launch() -> void:
	
	if pending_overhead_launch_y >= 0.0:
		return
		
	velocity.y = minf(
		velocity.y,
		pending_overhead_launch_y
	)
	
	pending_overhead_launch_y = 0.0
	
	
func _clear_overhead_exceptions() -> void:
	
	for body in overhead_exceptions.keys():
		
		if is_instance_valid(body):
			remove_collision_exception_with(body)
			body.remove_collision_exception_with(self)
			
	overhead_exceptions.clear()
func show_grapple_indicator() -> void:
	grapple_indicator.visible = true
	grapple_indicator.play("pop")

	await grapple_indicator.animation_finished

	while grapple.mode == Grapple.Mode.SWING:
		await get_tree().process_frame

	grapple_indicator.visible = false
