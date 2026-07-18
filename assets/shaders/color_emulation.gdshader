shader_type canvas_item;

// Required in Godot 4.5 to access screen texture
uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;

uniform float scanline_intensity : hint_range(0.0, 1.0) = 0.2;
uniform float bloom_intensity : hint_range(0.0, 1.0) = 0.1;
uniform vec3 color_tint = vec3(1.0, 0.75, 0.0); // RGB for color

void fragment() {
    vec2 uv = SCREEN_UV;
    vec4 tex_color = texture(SCREEN_TEXTURE, uv);

	float luminance = dot(tex_color.rgb, vec3(0.299, 0.587, 0.114));
	tex_color.rgb = color_tint * luminance;

    float scanline = sin(uv.y * 3.14159 * 240.0) * scanline_intensity;
    tex_color.rgb -= scanline;

    tex_color.rgb += bloom_intensity * tex_color.rgb * tex_color.rgb;

    COLOR = tex_color;
}
