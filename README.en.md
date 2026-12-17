# Motor Vivo Universal 1.1.0 · Memory

A local GDScript simulation toolkit for Godot 4.8. This variant adds adaptive memory. Open Memoria in the lab and trigger Hurto twice. Try Sin guardia to see how the choice changes without a nearby guard.

## Quick start

1. [Download this edition](https://github.com/Andelson45/AN/archive/refs/heads/motor-vivo-1.1-memoria.zip), extract it to a new folder and import `project.godot` in Godot 4.8.
2. Press F5 to run the lab. Use the arrow keys to move, **Hablar con Iris** to talk and **Alternar tormenta** to change the weather. The demo interface is in Spanish.
3. To integrate the plugin, copy `addons/motor_vivo/` into a test copy of your project and enable **Motor Vivo Universal** in Project Settings → Plugins. Verify that the single `MotorVivo` autoload points to `res://addons/motor_vivo/core/motor.gd`. Initialize the profile once at startup.

Memory and Physics are separate variants based on 1.0. Choose one per project. Check existing files and saves before switching versions.

## Headless checks

```sh
godot --headless --import
godot --headless --quit-after 10
godot --headless --script res://tests/run.gd
godot --headless --script res://tests/advanced.gd
godot --headless --script res://tests/adaptacion.gd
```

Tested on Linux with Godot 4.8 in headless mode. Verify rendering and export on your target device. See the [Spanish guide and sample code](README.md) and the [demo script](demo/laboratorio.gd).
