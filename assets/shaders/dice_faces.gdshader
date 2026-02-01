shader_type spatial;
render_mode cull_back;

// Tekstura z oczkami (64x384, wartości 1-6 od góry do dołu)
uniform sampler2D albedo_texture : source_color;

// Wartości na każdej ścianie (0 = brak, 1-6 = oczka)
// Domyślnie: standardowy układ (przeciwne = 7)
uniform int top_value : hint_range(0, 6) = 1;
uniform int bottom_value : hint_range(0, 6) = 6;
uniform int front_value : hint_range(0, 6) = 2;
uniform int back_value : hint_range(0, 6) = 5;
uniform int left_value : hint_range(0, 6) = 3;
uniform int right_value : hint_range(0, 6) = 4;

// Kolor dla pustej ściany (wartość 0)
uniform vec4 empty_color : source_color = vec4(0.3, 0.3, 0.35, 1.0);

// Skala UV (jeśli model ma UV większe niż 0-1)
uniform float uv_scale : hint_range(0.1, 4.0) = 1.0;

// Przekazujemy ID ściany jako float (varying nie wspiera int)
varying float face_id_float;

void vertex() {
	// NORMAL w vertex() jest w przestrzeni modelu (przed transformacją)
	vec3 n = normalize(NORMAL);
	vec3 abs_n = abs(n);
	
	if (abs_n.y > abs_n.x && abs_n.y > abs_n.z) {
		face_id_float = n.y > 0.0 ? 0.0 : 1.0;  // top = 0, bottom = 1
	} else if (abs_n.x > abs_n.z) {
		face_id_float = n.x > 0.0 ? 5.0 : 4.0;  // right = 5, left = 4
	} else {
		face_id_float = n.z > 0.0 ? 3.0 : 2.0;  // back = 3, front = 2
	}
}

void fragment() {
	// Konwertuj z powrotem na int
	int face_id = int(round(face_id_float));
	
	// Wartość dla tej ściany
	int face_value;
	if (face_id == 0) {
		face_value = top_value;
	} else if (face_id == 1) {
		face_value = bottom_value;
	} else if (face_id == 2) {
		face_value = front_value;
	} else if (face_id == 3) {
		face_value = back_value;
	} else if (face_id == 4) {
		face_value = left_value;
	} else {
		face_value = right_value;
	}
	
	// Jeśli wartość 0 - pokaż pusty kolor
	if (face_value <= 0) {
		ALBEDO = empty_color.rgb;
	} else {
		// Oblicz offset UV (tekstura podzielona na 6 części w pionie)
		float v_offset = float(face_value - 1) / 6.0;
		float v_size = 1.0 / 6.0;
		
		// Przeskaluj UV do odpowiedniej sekcji
		vec2 uv = UV * uv_scale;
		uv.y = v_offset + fract(uv.y) * v_size;
		uv.x = fract(uv.x);
		
		// Próbkuj teksturę
		vec4 albedo = texture(albedo_texture, uv);
		
		ALBEDO = albedo.rgb;
	}
}
