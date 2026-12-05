extends CanvasLayer

signal bomb_requested
signal pause_requested
signal vehicle_switch_requested
var aircraft: Node3D
var speed_label: Label
var altitude_label: Label
var throttle_label: Label
var ammo_label: Label
var message_label: Label
var joystick_origin := Vector2.ZERO
var joystick_touch := -1
var joystick_value := Vector2.ZERO
var throttle_slider: VSlider
var vertical_value := 0.0
var camera_label: Label

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    _build_ui()

func bind_aircraft(value: Node3D) -> void:
    aircraft = value
    if aircraft.has_signal("camera_mode_changed"):
        aircraft.camera_mode_changed.connect(_on_camera_mode_changed)

func _process(_delta: float) -> void:
    if not is_instance_valid(aircraft):
        return
    speed_label.text = "SPEED  %03d km/h" % int(aircraft.get("speed_kmh"))
    altitude_label.text = "ALT    %04d m" % int(aircraft.get("altitude"))
    throttle_label.text = "POWER  %02d%%" % int(aircraft.get("throttle") * 100.0)
    var payload = aircraft.get("bombs")
    if payload == null:
        payload = aircraft.get("missiles")
    ammo_label.text = "PAYLOAD  %d" % int(payload if payload != null else 0)
    if aircraft.has_method("set_touch_inputs"):
        aircraft.call("set_touch_inputs", -joystick_value.y, joystick_value.x, 0.0)
    if aircraft.has_method("set_vertical_input"):
        aircraft.call("set_vertical_input", vertical_value)
    if throttle_slider and aircraft.has_method("set_throttle"):
        aircraft.call("set_throttle", throttle_slider.value)

func show_message(value: String) -> void:
    message_label.text = value
    message_label.visible = true

func set_pause_state(paused: bool) -> void:
    show_message("PAUSED" if paused else "RESUMED")

func _on_camera_mode_changed(mode_name: String) -> void:
    if is_instance_valid(camera_label):
        camera_label.text = "CAM " + mode_name

func _build_ui() -> void:
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(root)
    speed_label = _label(root, "SPEED 000 km/h", Vector2(22, 18), 22)
    altitude_label = _label(root, "ALT 0000 m", Vector2(22, 50), 22)
    throttle_label = _label(root, "POWER 55%", Vector2(22, 82), 20)
    ammo_label = _label(root, "PAYLOAD 8", Vector2(22, 114), 20)
    message_label = _label(root, "", Vector2.ZERO, 24)
    message_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
    message_label.visible = false
    var joystick := Panel.new()
    joystick.position = Vector2(28, -205)
    joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    joystick.size = Vector2(185, 185)
    joystick.modulate = Color(1, 1, 1, 0.32)
    root.add_child(joystick)
    var stick_label := Label.new()
    stick_label.text = "FLIGHT\nJOYSTICK"
    stick_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    stick_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    stick_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    joystick.add_child(stick_label)
    throttle_slider = VSlider.new()
    throttle_slider.min_value = 0.0
    throttle_slider.max_value = 1.0
    throttle_slider.step = 0.01
    throttle_slider.value = 0.55
    throttle_slider.position = Vector2(-70, -265)
    throttle_slider.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    throttle_slider.size = Vector2(42, 230)
    root.add_child(throttle_slider)
    var power_label := _label(root, "POWER", Vector2(-115, -295), 14)
    power_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    _button(root, "DROP", Vector2(-250, -170), Vector2(105, 64), func(): bomb_requested.emit())
    var up_button := _button(root, "UP", Vector2(-125, -255), Vector2(82, 58), func(): pass)
    up_button.button_down.connect(func(): vertical_value = 1.0)
    up_button.button_up.connect(func(): vertical_value = 0.0)
    var down_button := _button(root, "DOWN", Vector2(-125, -188), Vector2(82, 58), func(): pass)
    down_button.button_down.connect(func(): vertical_value = -1.0)
    down_button.button_up.connect(func(): vertical_value = 0.0)
    _button(root, "SWITCH", Vector2(-250, -24), Vector2(105, 58), func(): vehicle_switch_requested.emit())
    _button(root, "CAMERA", Vector2(-250, -92), Vector2(105, 58), func():
        if is_instance_valid(aircraft):
            if aircraft.has_method("cycle_camera_mode"):
                aircraft.call("cycle_camera_mode")
            elif aircraft.has_method("toggle_camera"):
                aircraft.call("toggle_camera")
    )
    camera_label = _label(root, "CAM FOLLOW", Vector2(-250, -122), 14)
    camera_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    _button(root, "ENGINE", Vector2(22, 205), Vector2(100, 52), func():
        aircraft.set("engine_on", not aircraft.get("engine_on"))
    )
    _button(root, "PAUSE", Vector2(-110, 18), Vector2(90, 52), func(): pause_requested.emit())

func _label(parent: Control, value: String, pos: Vector2, size: int) -> Label:
    var label := Label.new()
    label.text = value
    label.position = pos
    label.add_theme_font_size_override("font_size", size)
    label.add_theme_color_override("font_color", Color(0.86, 1.0, 0.82))
    label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
    label.add_theme_constant_override("shadow_offset_x", 2)
    label.add_theme_constant_override("shadow_offset_y", 2)
    parent.add_child(label)
    return label

func _button(parent: Control, value: String, pos: Vector2, button_size: Vector2, callback: Callable) -> Button:
    var button := Button.new()
    button.text = value
    button.position = pos
    button.size = button_size
    button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT if pos.x < 0 else Control.PRESET_BOTTOM_LEFT)
    button.add_theme_font_size_override("font_size", 15)
    button.modulate = Color(0.86, 0.94, 1.0, 0.9)
    button.pressed.connect(callback)
    parent.add_child(button)
    return button

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed and event.position.x < get_viewport().get_visible_rect().size.x * 0.43:
            joystick_touch = event.index
            joystick_origin = event.position
            joystick_value = Vector2.ZERO
        elif not event.pressed and event.index == joystick_touch:
            joystick_touch = -1
            joystick_value = Vector2.ZERO
    elif event is InputEventScreenDrag and event.index == joystick_touch:
        var drag := event as InputEventScreenDrag
        var drag_delta: Vector2 = (drag.position - joystick_origin) / 75.0
        joystick_value = Vector2(clampf(drag_delta.x, -1.0, 1.0), clampf(drag_delta.y, -1.0, 1.0))
