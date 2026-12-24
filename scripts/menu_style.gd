extends RefCounted

static func box(fill: Color, line: Color, width: int = 1) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = line
	style.set_border_width_all(width)
	style.set_corner_radius_all(3)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style

static func decorate(btn: Button, primary: bool = false) -> void:
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size",17)
	btn.add_theme_stylebox_override("normal",box(Color("922f32") if primary else Color("241c1df2"),Color("d4a15d") if primary else Color("654e3b")))
	btn.add_theme_stylebox_override("hover",box(Color("693330"),Color("ffd28a")))
	btn.add_theme_stylebox_override("focus",box(Color.TRANSPARENT,Color("f7c882")))
	btn.add_theme_stylebox_override("pressed",box(Color("492927"),Color("d4a15d")))
	btn.add_theme_stylebox_override("disabled",box(Color("191617c0"),Color("382e2a")))
	btn.add_theme_color_override("font_color",Color("ffe7bd"))
	btn.add_theme_color_override("font_hover_color",Color("fff5da"))
	btn.add_theme_color_override("font_disabled_color",Color("897e76"))

static func curtain() -> TextureRect:
	var shade: TextureRect = TextureRect.new()
	var ramp: GradientTexture2D = GradientTexture2D.new()
	ramp.gradient = Gradient.new()
	ramp.gradient.offsets = PackedFloat32Array([0,0.33,0.72,1])
	ramp.gradient.colors = PackedColorArray([Color("100c10ff"),Color("150e11ec"),Color("180d0f53"),Color("1b101443")])
	ramp.fill_to = Vector2.RIGHT
	shade.texture = ramp
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return shade
