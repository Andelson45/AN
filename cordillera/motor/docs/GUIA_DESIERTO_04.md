# Desierto · perfil reutilizable
`addons/nudos_desierto/desierto.gd` es un cálculo puro y coincide byte a byte con el que usa Cordillera. No necesita textura, conexión, gestor ni autoload.

```gdscript
const Desierto=preload("res://addons/nudos_desierto/desierto.gd")
var d:Dictionary=Desierto.muestra(.12,.85,Vector2.RIGHT,0.0,true)
```

Entradas: humedad 0–1, fuerza normalizada 0–1, dirección en plano XZ, refugio 0–1 e indicador de bioma desértico real. Salidas: `arena` normalizada, `vision_m` en metros, vector local `viento`, `refugio`, multiplicador `marcha` y bandera `tormenta`. El propietario decide si usa estas salidas para niebla, materiales, locomoción o partículas. El perfil no añade daño, necesidades, clima global ni movimiento obligatorio. Al salir del bioma se conserva viento regional, sin tormenta de arena ni reducción de marcha.

El laboratorio usa iluminación, suelo, abrigo y representación de arena propios de la escena. Su propósito es comparar parámetros locales; no es un mapa jugable con la campaña. Sus cinco ejemplares áridos y los 27 del vivero usan los módulos de `addons/nudos_naturaleza`. La escena no guarda esta muestra ni toca el perfil del usuario.
