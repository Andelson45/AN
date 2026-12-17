# Motor Vivo Universal 1.1.0 · Física

Complemento modular en GDScript para simular agentes en Godot. Esta edición pública incluye una escena de laboratorio, ejemplos con figuras sencillas y pruebas reproducibles. Funciona localmente.

Esta variante amplía la versión 1.0 con diez scripts de física. Revisa [physics](addons/motor_vivo/physics) y el [ejemplo de integración](tests/physics.gd) para conectar colisiones, desplazamiento, salto, proyectiles e interacciones. El reloj de acciones emite una señal al cruzar el fotograma de un evento. Así puedes sincronizar el lanzamiento de un objeto con la animación. La escena principal sigue siendo el laboratorio general. Las pruebas de física se ejecutan por separado.

## Probar en Godot 4.8

1. [Descarga el ZIP de esta edición](https://github.com/Andelson45/AN/archive/refs/heads/motor-vivo-1.1-fisica.zip) y extrae su contenido en una carpeta nueva.
2. En el gestor de proyectos, pulsa **Importar** y selecciona `project.godot`. Espera a que termine la importación.
3. Pulsa **F5** para abrir `demo/laboratorio.tscn`. Mueve al explorador con las flechas y prueba **Hablar con Iris** y **Alternar tormenta**. Cambia la vista a 3D desde la cabecera.

## Instalar en tu proyecto

1. Trabaja sobre una copia. Copia `addons/motor_vivo/` a `res://addons/motor_vivo/`. Si esa carpeta ya existe, revisa las diferencias antes de reemplazar archivos.
2. Activa **Motor Vivo Universal** en **Proyecto → Configuración del proyecto → Plugins**. El complemento registra `MotorVivo` como AutoLoad si falta. Verifica que haya una sola entrada apuntando a `res://addons/motor_vivo/core/motor.gd`.
3. En una escena de prueba vacía, añade un nodo con este script. Configura el perfil una sola vez al iniciar la simulación. Reconfigurarlo reinicia el estado.

```gdscript
extends Node

func _ready() -> void:
    var perfil = MotorVivo.make_profile("rpg")
    MotorVivo.configure(perfil)
    MotorVivo.register_agent("visitante", {"name": "Visitante", "position": Vector3.ZERO})
    print(MotorVivo.metrics())
```

Consulta la [API](docs/API.md) y la [escena de ejemplo](demo/laboratorio.gd) para vincular eventos y personajes a tu juego. Cada proyecto aporta sus propios gráficos, mapas y reglas de navegación.

## Verificación

Ejecuta estos comandos desde la carpeta de `project.godot` con Godot 4.8 disponible como `godot`.

```sh
godot --headless --import
godot --headless --quit-after 10
godot --headless --script res://tests/run.gd
godot --headless --script res://tests/advanced.gd
godot --headless --script res://tests/physics.gd
```

Se comprobaron 72 casos básicos, 49 avanzados y 12 grupos de física. Las pruebas se ejecutaron en Linux sin ventana con Godot 4.8. La presentación visual, el rendimiento gráfico y la exportación requieren pruebas en el equipo de destino.

## Ediciones independientes

| Edición | Qué puedes probar | Descarga |
| --- | --- | --- |
| [0.1.0](https://github.com/Andelson45/AN/tree/motor-vivo-0.1.0) | 14 módulos de simulación, rutinas, clima y diálogo. | [ZIP](https://github.com/Andelson45/AN/archive/refs/heads/motor-vivo-0.1.0.zip) |
| [1.0.0](https://github.com/Andelson45/AN/tree/motor-vivo-1.0.0) | 30 módulos, perfiles de juego, economía y terreno. | [ZIP](https://github.com/Andelson45/AN/archive/refs/heads/motor-vivo-1.0.0.zip) |
| [1.1.0 · Memoria](https://github.com/Andelson45/AN/tree/motor-vivo-1.1-memoria) | Hábitos, evaluación del riesgo y recuerdos de ayuda. | [ZIP](https://github.com/Andelson45/AN/archive/refs/heads/motor-vivo-1.1-memoria.zip) |
| [1.1.0 · Física](https://github.com/Andelson45/AN/tree/motor-vivo-1.1-fisica) | Cuerpos 2D y 3D, proyectiles y eventos por fotograma. | [ZIP](https://github.com/Andelson45/AN/archive/refs/heads/motor-vivo-1.1-fisica.zip) |

Memoria y Física son variantes independientes de 1.0. Ambas usan el mismo directorio y AutoLoad. Instala una sola variante por proyecto. Las demos pueden compartir ranuras de guardado en el mismo equipo.

[Índice de motores](https://github.com/Andelson45/AN) · [English guide](README.en.md)
