# Módulo reutilizable · Naturaleza 3D
La demostración es independiente del juego Cordillera de los Nudos. Sus plantas son geometría nativa de Godot, no imágenes de referencia ni descargas externas.

## Montaje en otro proyecto
Copia solo `addons/nudos_naturaleza/` manteniendo juntas ambas fuentes. No requiere plugin, autoload, texturas, terreno ni cambios a controles. Añade el módulo como hijo de un nodo y monta las plantas bajo un `Node3D` que ya esté en el árbol:

```gdscript
const Naturaleza = preload("res://addons/nudos_naturaleza/naturaleza.gd")
var flora := Naturaleza.new()

func _ready() -> void:
    add_child(flora)
    if not flora.configurar(615021, "user://naturaleza/mi_mundo.json"):
        push_warning("La flora no pudo cargar su archivo; no se sobrescribe.")
        return
    flora.plantar("collado/mz_01", "manzano", Vector3(0, 0, 0), self)
    flora.cosecha.connect(_anotar_cosecha)
    flora.viento(Vector2(0.8, 0.35), 0.27)

func _anotar_cosecha(entrega: Dictionary) -> void:
    print(entrega.producto, ": ", entrega.cantidad)
```

La posición se expresa local al nodo padre; proyecta primero las coordenadas al suelo de tu mundo. El director de interacción del juego comprueba alcance, permisos y reglas de inventario, después llama `cosechar(id)` y solo añade la recompensa si `ok == true`. No conectes el ejemplo de impresión y tu inventario como dos recompensas independientes. Las copas son visuales; los troncos sólidos usan capa 1. Musgo y hierba son decorativos, sin cuerpo. Usar IDs únicos y estables por planta permite retirar instancias al descargar un sector y restaurar su rebrote al volver.

## Contrato
- `especies()`, `perfil(id)`: lista 27 especies de siete ambientes y devuelve una ficha de configuración.
- `configurar(semilla, archivo="")`: memoria temporal por defecto; para guardar, ruta JSON exclusiva en `user://`. No cambia una partida de otro sistema.
- `plantar(id, especie, posición, padre)`, `retirar(id)`, `activas()`: gestiona las instancias visibles (máximo 64 activas por módulo). No coloca terreno, agua ni enemigos.
- `ficha(id)`, `cosechar(id)`: existencias, producto y horas de rebrote; no se duplica al recoger dos veces.
- `avanzar(horas)`, `viento(dirección, fuerza)`, `guardar()`: reloj en horas simuladas, copa animada con fuerza 0–1 y persistencia explícita del reloj. Un módulo con ruta persistente también registra automáticamente cada cosecha exitosa.
- El laboratorio usa memoria temporal, no afecta inventarios ni guardados de otros proyectos.

La prueba headless verifica F5 y controles, una colisión física, cosecha y rebrote. No acredita Windows, estética de GPU ni exportación a otras plataformas.
