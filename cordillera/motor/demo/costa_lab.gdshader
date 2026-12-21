shader_type spatial;
render_mode cull_disabled;
#include "res://addons/nudos_marea/marea.gdshaderinc"

uniform float segundos = 0.0;
uniform vec2 brisa = vec2(0.0);
varying vec2 piso_xz;

// Perfil didáctico local: debe coincidir con altura_fondo() del laboratorio.
float fondo(vec2 p) {
 float rampa = (p.y < 0.0) ? p.y * .175 : p.y * .184;
 return -.31 + rampa + sin(p.x * .131 + p.y * .045) * .14 + sin(p.y * .21) * .05;
}

void vertex() {
 vec3 lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
 piso_xz = lugar.xz;
 vec2 costa = piso_xz - vec2(0.0, 2080.0);
 VERTEX.y = marea_superficie(costa, segundos, brisa) + .008;
}

void fragment() {
 vec2 costa = piso_xz - vec2(0.0, 2080.0);
 float nivel = marea_superficie(costa, segundos, brisa);
 float profundidad = nivel - fondo(piso_xz);
 if (profundidad <= .011) { discard; }
 float ola = marea_ola(costa, segundos, brisa);
 vec3 orilla = vec3(.23,.65,.57);
 vec3 alta = vec3(.058,.39,.52);
 vec3 color = mix(orilla, alta, smoothstep(.10, 4.15, profundidad));
 float espuma = (1.0 - smoothstep(.02, .14, profundidad)) * (.63 + .20 * sin(piso_xz.x * 1.03 + segundos * 2.0));
 ALBEDO = mix(color * (1.0 + ola * .55), vec3(.81,.93,.80), espuma);
 ROUGHNESS = .38 - ola * .13;
}
