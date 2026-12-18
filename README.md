# Motor Vivo Universal 1.2 · Campo y Criaturas

[Descargar para Godot 4.8](https://github.com/Andelson45/AN/archive/refs/heads/motor-vivo-1.2.0.zip) · [Manual PDF](docs/Manual_Motor_Vivo_1_2_Campo_y_Criaturas.pdf) · [Guía de campo](docs/CAMPO_GUIA.md) · [API base](docs/API.md) · [English](README.en.md)

Motor Vivo simula rutinas y recuerdos de los personajes. Esta edición incorpora dos módulos opcionales sobre Memoria 1.1. **Campo** gestiona cultivos, cuidado de animales y ordeño. **Criaturas** asigna perfiles de comportamiento a uno o varios agentes. La demostración se ejecuta localmente con figuras 3D sencillas.

## Prueba la granja en cinco minutos

1. Extrae el ZIP en una carpeta nueva. En Godot 4.8 elige **Importar**, selecciona `project.godot` y espera a que termine la importación.
2. Pulsa **F5**. Se abrirá [la granja](demo/granja.tscn). En **Campo**, planta un manzano, riégalo y adelanta el reloj. Cosecha cuando el fruto alcance el 100 %. Compara el crecimiento con sol y lluvia.
3. Elige a Alba, dale comida y agua. Espera a que termine cada acción antes de ordeñarla. Si lo intentas con Mora al inicio, el motor rechazará el ordeño porque la cabra aún no está en lactancia.
4. En **Perfiles**, selecciona varios agentes con Ctrl y clic. Escribe «elemental de agua, nivel 8», revisa la propuesta y confirma el cambio. Se mantienen la identidad y la apariencia del agente.
5. Abre **Laboratorio original** para explorar las rutinas y la memoria. Vuelve a pulsar F5 para regresar a la granja.

## Integración en otro juego

Copia `addons/motor_vivo/` dentro de una copia de tu proyecto. En **Proyecto → Configuración del proyecto → Plugins**, activa **Motor Vivo Universal**. Comprueba que haya un único AutoLoad llamado `MotorVivo` con la ruta `res://addons/motor_vivo/core/motor.gd`. El complemento lo añade si falta.

El siguiente ejemplo inicializa la simulación en una escena vacía. Configura el perfil una sola vez por partida, antes de registrar agentes. Para conservar el progreso, restaura la partida guardada en lugar de volver a configurarla.

```gdscript
extends Node

func _ready() -> void:
    var perfil = MotorVivo.make_profile("granja")
    perfil.dimension = "3d"
    if not MotorVivo.configure(perfil):
        return
    MotorVivo.register_agent("animal_1", {
        "species": "cow", "role": "animal", "zone": "granja",
        "position": Vector3.ZERO, "home": Vector3.ZERO,
        "food": Vector3.RIGHT, "water": Vector3.LEFT
    })
    var criaturas = MotorVivo.service("creatures")
    var propuesta = criaturas.preview(["animal_1"], "vaca nivel 4")
    print(propuesta)
```

El ejemplo solo previsualiza el cambio. Tras la confirmación del jugador o del diseñador, llama a `criaturas.apply_preview(propuesta, "vaca", 4)` con la propuesta guardada. La [guía de integración](docs/CAMPO_GUIA.md) detalla el registro de perfiles, las acciones de campo y la conexión con animaciones.

## Qué incluye esta edición

| Componente | Alcance |
| --- | --- |
| Perfiles | 45 perfiles iniciales con nivel de inteligencia de 1 a 10. El nivel gráfico se controla aparte. |
| Imágenes | Comparación local de siluetas, colores y proporciones con seis iconos de muestra. Una referencia desconocida puede requerir corrección manual. |
| Movimiento | Adaptador para CharacterBody3D, objetivos, vuelo y nado en escenas preparadas. Cada juego aporta mallas, navegación, colisiones y animaciones. |
| Guardado | La granja utiliza `user://motor_vivo_granja_demo.sav`. Conserva una copia si pruebas cambios. |

**Compatibilidad.** La variante [Física 1.1](https://github.com/Andelson45/AN/tree/motor-vivo-1.1-fisica) utiliza la misma carpeta y AutoLoad. Mantén las variantes en proyectos separados. Al exportar la demo incluye las seis imágenes de `demo/referencias/`.

## Pruebas

En Linux y Godot 4.8 sin ventana se verificaron la importación, la granja, el laboratorio y los nueve scripts de prueba. Pasaron **237 comprobaciones** distribuidas entre base (72), avanzadas (49), adaptación (37), campo (22), demo de granja (8) y criaturas (49). También pasaron las pruebas de perfiles, cuerpo 3D y carga con 4096 agentes y 1024 parcelas. Queda por comprobar la presentación visual y el rendimiento gráfico en cada equipo.

El PDF original recoge pruebas de una integración específica de desarrollo. Esta edición pública omite sus conectores y las pruebas que dependen de ellos. Para reproducir los resultados desde la carpeta que contiene `project.godot`, ejecuta los siguientes comandos.

```sh
godot --headless --import
godot --headless --quit-after 20
godot --headless --script res://tests/adaptacion.gd
godot --headless --script res://tests/advanced.gd
godot --headless --script res://tests/campo.gd
godot --headless --script res://tests/creature_body.gd
godot --headless --script res://tests/criaturas.gd
godot --headless --script res://tests/demo_granja.gd
godot --headless --script res://tests/demo_perfiles.gd
godot --headless --script res://tests/presupuesto_campo.gd
godot --headless --script res://tests/run.gd
```

[Volver al catálogo de versiones](https://github.com/Andelson45/AN#motor-vivo-universal-para-godot-48)
