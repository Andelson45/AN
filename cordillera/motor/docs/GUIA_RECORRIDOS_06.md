# Cordillera 0.6 · Recorridos portátiles

`recorridos.gd` es un catálogo y una sonda de diseño, no un controlador de personajes ni un autoload. No mueve, autoriza ni equipa a nadie. No posee un guardado. Emplea coordenadas del `World3D` en metros; la escena suministra capas físicas de terreno/obstáculo.

```gdscript
var rutas := preload("res://addons/nudos_recorridos/recorridos.gd").new()
rutas.registrar({
    "id": "garganta/atajo_bajo",
    "nombre": "Atajo bajo",
    "desde": $Inicio, "hasta": $Meta, # Marker3D del mismo World3D; o Vector3 mundial
    "tags": ["hueco_tilo"],
    "ancho": .95, "despeje": 1.15,
    "obligatoria": false
})
# Leer datos declarados (sin física), no supone que Tilo está disponible:
var datos := rutas.ficha("garganta/atajo_bajo")
# Llamar con el World3D listo, desde paso de física si se usa física en hilo:
var muestra := rutas.sondear("garganta/atajo_bajo", get_world_3d(), 1)
```

- El id es único y estable (ASCII alfanumérico, guión, barra, punto y guión bajo). `via` añade posiciones intermedias Vector3 o Marker3D y `ids()` devuelve orden estable. El acceso es opcional por defecto. El marcador fuera del mundo, ruta vertical sin soporte o máscara vacía no aprueban un recorrido.
- Las etiquetas conocidas declaran los requisitos del mismo nombre para `agilidad_junco`, `planeo_tilo`, `hueco_tilo`. Puede añadir `requisitos` explícitos. `ficha(id, habilidades)` y el quinto argumento opcional de `sondear` comparan únicamente capacidades **explícitas**; no enseñan, instalan, reservan ni permiten una maniobra. Un requisito no confirmado en una ruta obligatoria es una advertencia de diseño diferente de un desvío opcional.
- `ficha` devuelve dimensiones declaradas y `faltantes`. La sonda reporta muestras de piso, huecos, ancho estimado por rayos laterales y altura libre estimada. Un techo fuera del rango es `INF` (sin obstáculo probado hasta **6 m**); `-1` significa que ninguna muestra tiene piso. El ancho estimado puede ser sólo una cota inferior. El muestreo no detecta necesariamente juntas entre rayos, no barre una cápsula completa ni prueba salto, vuelo, entrada de agua, puertas móviles o control real del jugador.
- Ejemplo del Motor ligero: F5 → **5 Probar recorridos**. Los caminos marcados son una plataforma principal y tres inspecciones opcionales. El hueco de ejemplo incluye deliberadamente una declaración más ancha/alta que el hueco físico. Esc vuelve al menú del Motor. Los cuatro laboratorios previos (desierto, flora, río y mareas) se conservan.

Prueba Godot 4.8 Linux del proyecto ligero:
```bash
XDG_DATA_HOME="$(mktemp -d)" godot --headless --fixed-fps 60 --path <carpeta Motor extraída> --script res://tests/recorridos06.gd
```

Cubre menú real, mediciones nativas, ancho/dintel, detección de huecos, requisitos sin concesión, vuelta con Esc y las cuatro entradas anteriores. No mide Windows ni avance del personaje del juego.
