// Motorun ışık hesabının bize gereken kadarı: tek güneş ve düz ortam rengi.
// Işık alan malzemeler "unshaded" yazılır ve ışığı buradan hesaplar. Yoksa Godot her malzemenin lamba, spot ve alan
// ışıklı biçimini de derler; oyunda bunlar yok ama tarayıcıda her biri ilk açılışa 4 saniye ekliyordu.
// Değerleri saha.gd verir (gece_ayarla). Hesap doğrusal renkte yapılır, sonuç ALBEDO'ya ekrana() ile yazılır.
global uniform vec3 gunes_yon;    // dünya ekseninde, güneşe doğru
global uniform vec3 gunes_renk;   // doğrusal renk x güç
global uniform vec3 ortam_renk;   // doğrusal renk x güç

// Motorun renk çevirme formülü ve tersi (motor ALBEDO'yu yeniden doğrusala çevirir).
vec3 dogrusal(vec3 c) {
	return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878);
}

vec3 ekrana(vec3 y) {
	y = max(y, vec3(0.0));
	vec3 a = 0.682171111 + 0.305306011 * sqrt(y);
	vec3 x = (sqrt(0.000156822 + 4.0 * a * y) - 0.012522878) / (2.0 * a);
	return max(x - (dogrusal(x) - y) / (x * (x * 0.915918033 + 1.364342222) + 0.012522878), vec3(0.0));
}

// Basamaklı (toon) ışık + kenar parlaması. a: doğrusal renk; n, l, v: normal, güneş ve bakış (kamera ekseninde).
vec3 toon_isik(vec3 a, vec3 n, vec3 l, vec3 v, vec3 golge, float kenar) {
	float d = dot(n, l);
	float bas = smoothstep(0.0, 0.05, d) * 0.65 + smoothstep(0.55, 0.6, d) * 0.35;
	float rim = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 3.0);
	vec3 isik = a * mix(golge, vec3(1.0), bas) / 3.14159 + vec3(rim * kenar * 0.12 * step(0.0, d + 0.3));
	return a * (isik * gunes_renk + ortam_renk);
}

// Motorun metal olmayan varsayılan malzemesi: düz dağılan ışık + pürüze göre yayılan parlama.
vec3 mat_isik(vec3 a, vec3 n, vec3 l, vec3 v, float puruz, float parlak) {
	float nl = clamp(dot(n, l), 0.0, 1.0);
	float nv = max(dot(n, v), 0.0001);
	vec3 h = normalize(v + l);
	float nh = clamp(dot(n, h), 0.0, 1.0);
	float f0 = 0.16 * parlak * parlak;
	float al = puruz * puruz;
	float k = al / (1.0 - nh * nh + nh * al * nh * al);
	float f = f0 + (min(50.0 * f0, 1.0) - f0) * pow(1.0 - clamp(dot(l, h), 0.0, 1.0), 5.0);
	float s = nl * k * k / PI * 0.5 / mix(2.0 * nl * nv, nl + nv, al) * f;
	return a * (nl / PI * gunes_renk + ortam_renk) + s * gunes_renk;
}
