shader_type canvas_item;

// Шейдер ретро-монитора для игры «Архипелаг логики»
uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
uniform float scanline_count : hint_range(0.0, 1080.0) = 360.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	
	// Эффект строк кинескопа (Scanlines)
	float scanline = sin(uv.y * scanline_count * 3.14159) * 0.06;
	vec4 color = texture(screen_texture, uv) - scanline;
	
	// Лёгкое затемнение по краям (Виньетка монитора)
	float vignette = uv.x * uv.y * (1.0 - uv.x) * (1.0 - uv.y);
	vignette = clamp(pow(16.0 * vignette, 0.25), 0.0, 1.0);
	color.rgb *= vignette;
	
	// Кибер-синеватый оттенок терминала
	color.rgb *= vec3(0.9, 1.05, 1.1);

	COLOR = color;
}
