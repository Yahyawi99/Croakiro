extends CharacterBody2D

# ── Constants ──────────────────────────────────────────────────
const SPEED               := 300.0
const JUMP_POWER_MIN      := 450.0
const JUMP_POWER_MAX      := 1100.0
const HORIZONTAL_BOOST    := 0.65
const CHARGE_TIME         := 0.85
const GRAVITY             := 2100.0
const WALL_BOUNCE_RETENTION := 0.65
const WALK_DELAY_WINDOW   := 0.06

# ── State (Initialized with default values) ───────────────────
var charge               : float = 0.0
var is_charging          : bool  = false
var facing_right         : bool  = true

# ── Input Buffer State ──────────────────────────────────────────
var walk_delay_timer     : float = 0.0
var is_waiting_to_walk   : bool  = false

# ── Physics loop ─────────────────────────────────────────────────
func _physics_process(delta: float) -> void:
    _apply_gravity(delta)
    _handle_horizontal(delta)
    _handle_jump(delta)

    var collided := move_and_slide()

    if collided and is_on_wall() and not is_on_floor():
        _handle_wall_bounce()

# ── Gravity ──────────────────────────────────────────────────────
func _apply_gravity(delta: float) -> void:
    if not is_on_floor():
        velocity.y += GRAVITY * delta

# ── Horizontal movement ──────────────────────────────────────────
func _handle_horizontal(delta: float) -> void:
    if not is_on_floor():
        return

    if is_charging:
        velocity.x = move_toward(velocity.x, 0, SPEED * 8 * delta)
        return

    var stick := Input.get_vector("move_left", "move_right", "move_up", "move_down")
    # Using stick.length() to check any direction
    var is_tilting := stick.length() > 0.05

    if is_tilting:
        if velocity.x == 0.0 and not is_waiting_to_walk:
            is_waiting_to_walk = true
            walk_delay_timer = WALK_DELAY_WINDOW

        if is_waiting_to_walk:
            walk_delay_timer -= delta
            if walk_delay_timer <= 0.0:
                is_waiting_to_walk = false
            else:
                velocity.x = 0.0
                return

        velocity.x = stick.x * SPEED
        facing_right = stick.x > 0
    else:
        is_waiting_to_walk = false
        velocity.x = move_toward(velocity.x, 0, SPEED * 12 * delta)

# ── Jump ─────────────────────────────────────────────────────────
func _handle_jump(delta: float) -> void:
    if is_on_floor():
        if Input.is_action_just_pressed("jump"):
            is_charging = true
            is_waiting_to_walk = false
            charge = 0.0

        if is_charging:
            if Input.is_action_pressed("jump"):
                charge = minf(charge + delta / CHARGE_TIME, 1.0)
                if charge >= 1.0:
                    _launch_jump()
            elif Input.is_action_just_released("jump"):
                _launch_jump()
    else:
        is_charging = false

# ── The Analog Launch ────────────────────────────────────────────
func _launch_jump() -> void:
    is_charging = false

    var vertical_power := lerpf(JUMP_POWER_MIN, JUMP_POWER_MAX, charge)
    velocity.y = -vertical_power

    var stick := Input.get_vector("move_left", "move_right", "move_up", "move_down")

    if stick.length() > 0.05:
        velocity.x = stick.x * (vertical_power * HORIZONTAL_BOOST)
        if abs(stick.x) > 0.05:
            facing_right = stick.x > 0
    else:
        velocity.x = 0.0

    charge = 0.0

# ── The Wall Bounce ──────────────────────────────────────────────
func _handle_wall_bounce() -> void:
    velocity.x = -velocity.x * WALL_BOUNCE_RETENTION
