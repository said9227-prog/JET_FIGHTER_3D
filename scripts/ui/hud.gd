extends CanvasLayer

signal fire_requested
signal missile_requested
signal pause_requested

var aircraft: Node3D
var speed_label: Label
var altitude_label: Label
var throttle_label: Label
var fuel_label: Label
var ammo_label: Label
var target_label: Label
var message_label: Label
var joystick_origin := Vector2.ZERO
var joystick_touch := -1
var joystick_value := Vector2.ZERO
var throttle_slider: VSlider
var gear_button: Button
var flap_button: Button
var brake_button: Button
var engine_button: Button

func _ready() -> void:
    _build_ui()

func bind_aircraft(value: Node3D) -> void:
    aircraft = value

func _process(_delta: float) -> void:
    if not is_instance_valid(aircraft):
        return
    speed_label.text = "IAS  %03d km/h" % int(aircraft.get("speed_kmh"))
    altitude_label.text = "ALT  %04d m" % int(aircraft.get("altitude"))
    throttle_label.text = "THR  %02d%%" % int(aircraft.get("throttle") * 100.0)
    fuel_label.text = "FUEL %02d%%" % int(aircraft.get("fuel"))
    ammo_label.text = "GUN %d   MISSILES %d" % [aircraft.get("gun_ammo"), aircraft.get("missiles")]
    aircraft.call("set_touch_inputs", -joystick_value.y, joystick_value.x, 0.0)
    if throttle_slider:
        aircraft.set("throttle", throttle_slider.value)

func set_target_data(distance: float, target_health: Variant) -> void:
    if target_label:
        target_label.text = "TARGET  %dm   HP %s" % [int(distance), str(int(target_health))]

func show_message(value: String) -> void:
    message_label.text = value
    message_label.visible = true

func set_pause_state(paused: bool) -> void:
    show_message("PAUSED" if paused else "RESUMED")

func _build_ui() -> void:
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(root)

    speed_label = _label(root, "IAS 000 km/h", Vector2(22, 18), 24)
    altitude_label = _label(root, "ALT 0000 m", Vector2(22, 52), 22)
    throttle_label = _label(root, "THR 00%", Vector2(22, 84), 20)
    fuel_label = _label(root, "FUEL 100%", Vector2(22, 114), 20)
    ammo_label = _label(root, "GUN 600   MISSILES 4", Vector2(22, 146), 20)
    target_label = _label(root, "TARGET  ---", Vector2(22, 180), 18)
    message_label = _label(root, "", Vector2(0, 12), 24)
    message_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
    message_label.visible = false

    var joystick := Panel.new()
    joystick.position = Vector2(30, -210)
    joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    joystick.size = Vector2(190, 190)
    joystick.modulate = Color(1,1,1,0.28)
    root.add_child(joystick)
    var jlabel := Label.new()
    jlabel.text = "FLIGHT\nSTICK"
    jlabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    jlabel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    jlabel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    joystick.add_child(jlabel)

    throttle_slider = VSlider.new()
    throttle_slider.min_value = 0
    throttle_slider.max_value = 1
    throttle_slider.step = 0.01
    throttle_slider.value = 0.0
    throttle_slider.position = Vector2(-70, -270)
    throttle_slider.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    throttle_slider.size = Vector2(45, 240)
    root.add_child(throttle_slider)
    var tlabel := _label(root, "THROTTLE", Vector2(-120, -300), 14)
    tlabel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)

    _button(root, "FIRE", Vector2(-245, -180), Vector2(100, 64), func(): fire_requested.emit())
    _button(root, "MISSILE", Vector2(-135, -255), Vector2(105, 64), func(): missile_requested.emit())
    _button(root, "CAM", Vector2(-120, 20), Vector2(90, 54), func(): aircraft.call("toggle_camera"))
    engine_button = _button(root, "ENGINE", Vector2(22, 220), Vector2(100, 52), func():
        aircraft.set("engine_on", not aircraft.get("engine_on"))
        engine_button.text = "ENGINE ON" if aircraft.get("engine_on") else "ENGINE"
    )
    gear_button = _button(root, "GEAR", Vector2(132, 220), Vector2(85, 52), func():
        aircraft.set("gear_down", not aircraft.get("gear_down"))
        gear_button.text = "GEAR DOWN" if aircraft.get("gear_down") else "GEAR UP"
    )
    flap_button = _button(root, "FLAPS", Vector2(227, 220), Vector2(85, 52), func():
        aircraft.set("flaps", not aircraft.get("flaps"))
        flap_button.text = "FLAPS ON" if aircraft.get("flaps") else "FLAPS"
    )
    brake_button = _button(root, "AIR BRAKE", Vector2(322, 220), Vector2(110, 52), func():
        aircraft.set("air_brake", not aircraft.get("air_brake"))
        brake_button.text = "BRAKE ON" if aircraft.get("air_brake") else "AIR BRAKE"
    )
    _button(root, "PAUSE", Vector2(-110, 90), Vector2(90, 54), func(): pause_requested.emit())

    root.gui_input.connect(_on_root_input)

func _label(parent: Control, text_value: String, pos: Vector2, font_size: int) -> Label:
    var label := Label.new()
    label.text = text_value
    label.position = pos
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", Color(0.86, 1.0, 0.82))
    label.add_theme_color_override("font_shadow_color", Color(0,0,0,0.9))
    label.add_theme_constant_override("shadow_offset_x", 2)
    label.add_theme_constant_override("shadow_offset_y", 2)
    parent.add_child(label)
    return label

func _button(parent: Control, text_value: String, pos: Vector2, size_value: Vector2, callback: Callable) -> Button:
    var button := Button.new()
    button.text = text_value
    button.position = pos
    button.size = size_value
    button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT if pos.x < 0 else Control.PRESET_BOTTOM_LEFT)
    button.add_theme_font_size_override("font_size", 16)
    button.modulate = Color(0.85, 0.92, 1.0, 0.88)
    button.pressed.connect(callback)
    parent.add_child(button)
    return button

func _on_root_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed and event.position.x < get_viewport().get_visible_rect().size.x * 0.42:
            joystick_touch = event.index
            joystick_origin = event.position
            joystick_value = Vector2.ZERO
        elif not event.pressed and event.index == joystick_touch:
            joystick_touch = -1
            joystick_value = Vector2.ZERO
    elif event is InputEventScreenDrag and event.index == joystick_touch:
        var delta := (event.position - joystick_origin) / 75.0
        joystick_value = Vector2(clampf(delta.x, -1.0, 1.0), clampf(delta.y, -1.0, 1.0))
