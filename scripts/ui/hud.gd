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
var camera_label: Label
var joystick_panel: Panel
var joystick_knob: Panel
var joystick_origin := Vector2.ZERO
var joystick_touch := -1
var joystick_value := Vector2.ZERO
var throttle_slider: VSlider
var fire_held := false

const JOYSTICK_RADIUS := 76.0
const JOYSTICK_DEAD_ZONE := 0.10

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    _build_ui()

func bind_aircraft(value: Node3D) -> void:
    aircraft = value
    if aircraft.has_signal("camera_mode_changed"):
        var callback := Callable(self, "_on_camera_mode_changed")
        if not aircraft.camera_mode_changed.is_connected(callback):
            aircraft.camera_mode_changed.connect(callback)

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
        # Right stick movement banks right; upward movement pitches the nose up.
        var roll_axis := joystick_value.x if aircraft.has_method("drop_bomb") else -joystick_value.x
        aircraft.call("set_touch_inputs", -joystick_value.y, roll_axis, 0.0)
    if absf(joystick_value.y) < 0.001 and aircraft.has_method("set_vertical_input"):
        pass
    if throttle_slider and aircraft.has_method("set_throttle"):
        aircraft.call("set_throttle", throttle_slider.value)
    if fire_held and aircraft.has_method("fire_gun"):
        aircraft.call("fire_gun", null)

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
    root.mouse_filter = Control.MOUSE_FILTER_PASS
    add_child(root)

    speed_label = _label(root, "SPEED 000 km/h", Vector2(22, 16), 20)
    altitude_label = _label(root, "ALT 0000 m", Vector2(22, 45), 20)
    throttle_label = _label(root, "POWER 55%", Vector2(22, 74), 18)
    ammo_label = _label(root, "PAYLOAD 8", Vector2(22, 102), 18)

    message_label = _label(root, "", Vector2.ZERO, 24)
    message_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
    message_label.visible = false

    _build_joystick(root)

    throttle_slider = VSlider.new()
    throttle_slider.min_value = 0.0
    throttle_slider.max_value = 1.0
    throttle_slider.step = 0.01
    throttle_slider.value = 0.55
    throttle_slider.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    throttle_slider.offset_left = -76
    throttle_slider.offset_top = -290
    throttle_slider.offset_right = -38
    throttle_slider.offset_bottom = -64
    throttle_slider.custom_minimum_size = Vector2(38, 226)
    root.add_child(throttle_slider)

    var power_label := _label(root, "THR", Vector2(-80, -318), 14)
    power_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)

    _button(root, "FIRE", Vector2(-270, -235), Vector2(112, 62), func(): pass)
    var fire_button := root.get_child(root.get_child_count() - 1) as Button
    fire_button.button_down.connect(func(): fire_held = true)
    fire_button.button_up.connect(func(): fire_held = false)

    _button(root, "MISSILE", Vector2(-148, -235), Vector2(112, 62), func():
        if is_instance_valid(aircraft):
            if aircraft.has_method("launch_missile"):
                aircraft.call("launch_missile", null)
            elif aircraft.has_method("drop_bomb"):
                aircraft.call("drop_bomb")
    )
    _button(root, "BOMB", Vector2(-270, -164), Vector2(112, 58), func(): bomb_requested.emit())
    _button(root, "CAMERA", Vector2(-148, -164), Vector2(112, 58), func():
        if is_instance_valid(aircraft):
            if aircraft.has_method("cycle_camera_mode"):
                aircraft.call("cycle_camera_mode")
            elif aircraft.has_method("toggle_camera"):
                aircraft.call("toggle_camera")
    )
    _button(root, "SWITCH", Vector2(-270, -96), Vector2(112, 54), func(): vehicle_switch_requested.emit())
    _button(root, "ENGINE", Vector2(-148, -96), Vector2(112, 54), func():
        if is_instance_valid(aircraft):
            var current = aircraft.get("engine_on")
            aircraft.set("engine_on", not bool(current))
    )
    camera_label = _label(root, "CAM FOLLOW", Vector2(-270, -60), 14)
    camera_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    _button(root, "PAUSE", Vector2(-112, -18), Vector2(94, 48), func(): pause_requested.emit())

func _build_joystick(root: Control) -> void:
    joystick_panel = Panel.new()
    joystick_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    joystick_panel.offset_left = 28
    joystick_panel.offset_top = -220
    joystick_panel.offset_right = 220
    joystick_panel.offset_bottom = -28
    joystick_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var base_style := StyleBoxFlat.new()
    base_style.bg_color = Color(0.08, 0.15, 0.19, 0.38)
    base_style.border_color = Color(0.68, 0.88, 0.94, 0.82)
    base_style.set_border_width_all(3)
    base_style.set_corner_radius_all(96)
    joystick_panel.add_theme_stylebox_override("panel", base_style)
    root.add_child(joystick_panel)

    joystick_knob = Panel.new()
    joystick_knob.position = Vector2(58, 58)
    joystick_knob.size = Vector2(76, 76)
    joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var knob_style := StyleBoxFlat.new()
    knob_style.bg_color = Color(0.40, 0.78, 0.91, 0.78)
    knob_style.border_color = Color(0.88, 0.98, 1.0, 0.95)
    knob_style.set_border_width_all(2)
    knob_style.set_corner_radius_all(40)
    joystick_knob.add_theme_stylebox_override("panel", knob_style)
    joystick_panel.add_child(joystick_knob)

    var hint := Label.new()
    hint.text = "FLIGHT"
    hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hint.position = Vector2(0, 158)
    hint.size = Vector2(192, 24)
    hint.add_theme_font_size_override("font_size", 12)
    hint.add_theme_color_override("font_color", Color(0.9, 1.0, 1.0, 0.75))
    joystick_panel.add_child(hint)

func _update_joystick_visual() -> void:
    if not is_instance_valid(joystick_knob):
        return
    var offset := joystick_value * 52.0
    joystick_knob.position = Vector2(58, 58) + offset

func _label(parent: Control, value: String, pos: Vector2, size: int) -> Label:
    var label := Label.new()
    label.text = value
    label.position = pos
    label.add_theme_font_size_override("font_size", size)
    label.add_theme_color_override("font_color", Color(0.86, 1.0, 0.82))
    label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
    label.add_theme_constant_override("shadow_offset_x", 2)
    label.add_theme_constant_override("shadow_offset_y", 2)
    parent.add_child(label)
    return label

func _button(parent: Control, value: String, pos: Vector2, button_size: Vector2, callback: Callable) -> Button:
    var button := Button.new()
    button.text = value
    button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    button.offset_left = pos.x
    button.offset_top = pos.y
    button.offset_right = pos.x + button_size.x
    button.offset_bottom = pos.y + button_size.y
    button.add_theme_font_size_override("font_size", 15)
    button.add_theme_color_override("font_color", Color(0.94, 1.0, 1.0))
    button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
    button.modulate = Color(0.78, 0.91, 0.98, 0.94)
    button.pressed.connect(callback)
    parent.add_child(button)
    return button

func _input(event: InputEvent) -> void:
    var screen_width := get_viewport().get_visible_rect().size.x
    if event is InputEventScreenTouch:
        if event.pressed and joystick_touch == -1 and event.position.x < screen_width * 0.43:
            joystick_touch = event.index
            joystick_origin = event.position
            joystick_value = Vector2.ZERO
            _update_joystick_visual()
        elif not event.pressed and event.index == joystick_touch:
            joystick_touch = -1
            joystick_value = Vector2.ZERO
            _update_joystick_visual()
    elif event is InputEventScreenDrag and event.index == joystick_touch:
        var drag := event as InputEventScreenDrag
        var delta := (drag.position - joystick_origin) / JOYSTICK_RADIUS
        joystick_value = Vector2(clampf(delta.x, -1.0, 1.0), clampf(delta.y, -1.0, 1.0))
        if joystick_value.length() < JOYSTICK_DEAD_ZONE:
            joystick_value = Vector2.ZERO
        _update_joystick_visual()
