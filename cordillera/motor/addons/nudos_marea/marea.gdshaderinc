// Gemelo de marea.gd. Debe recibir los mismos X/Z mundiales, segundos y
// vector de viento (longitud 0…1). No usar TIME si hay pausa/reinicio del reloj.
const float MAREA_TAU = 6.283185307179586;
const float MAREA_PERIODO = 112.0;
const float MAREA_NIVEL_MEDIO = -0.40;
const vec2 MAREA_DIR_CALMA = vec2(0.91381155, 0.40613847);

bool marea_dentro(vec2 p) {
 return abs(p.x) <= 2500.0 && abs(p.y) <= 2500.0 && abs(p.y) > 2000.0;
}

float marea_ribera(vec2 p) {
 if (!marea_dentro(p)) { return 0.0; }
 return smoothstep(0.0, 24.0, abs(p.y) - 2000.0);
}

float marea_nivel(vec2 p, float segundos) {
 float peso = marea_ribera(p);
 if (peso <= 0.0) { return MAREA_NIVEL_MEDIO; }
 float t = mod(segundos, MAREA_PERIODO);
 float fase = MAREA_TAU * t / MAREA_PERIODO + (p.y < 0.0 ? 0.0 : 0.83);
 return MAREA_NIVEL_MEDIO + peso * (0.32 * cos(fase) + 0.044 * cos(2.0 * fase - 0.37));
}

float marea_ola(vec2 p, float segundos, vec2 viento) {
 float peso = marea_ribera(p);
 if (peso <= 0.0) { return 0.0; }
 float t = mod(segundos, MAREA_PERIODO);
 float f = clamp(length(viento), 0.0, 1.0);
 float estado_calmo = 0.025 * (1.0 - 0.35 * f) * sin(MAREA_TAU * (dot(p, MAREA_DIR_CALMA) / 10.7 - t / 4.0));
 if (f < 0.000001) { return peso * estado_calmo; }
 vec2 dir = normalize(viento);
 vec2 lado = vec2(-dir.y, dir.x);
 float empuje = 0.60 * sin(MAREA_TAU * (dot(p, dir) / 9.7 - t / 4.0));
 empuje += 0.29 * sin(MAREA_TAU * (dot(p, dir * 0.82 + lado * 0.57) / 5.8 - t / 2.8) + 1.24);
 empuje += 0.11 * sin(MAREA_TAU * (dot(p, dir * 0.63 - lado * 0.77) / 2.9 - t / 1.75) - 0.79);
 return peso * (estado_calmo + 0.162 * f * empuje);
}

float marea_superficie(vec2 p, float segundos, vec2 viento) {
 return marea_nivel(p, segundos) + marea_ola(p, segundos, viento);
}
