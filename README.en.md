# Motor Vivo Universal 1.2 · Farming and Creatures

[Download for Godot 4.8](https://github.com/Andelson45/AN/archive/refs/heads/motor-vivo-1.2.0.zip) · [Spanish guide](README.md) · [Original manual in Spanish](docs/Manual_Motor_Vivo_1_2_Campo_y_Criaturas.pdf)

This GDScript plugin adds two optional modules to the Memory 1.1 variant. Farming handles crops, animal care and milking. Creatures provides 45 starter profiles, group assignment and local image matching against example icons.

## Run the example

1. Extract the ZIP into a new folder, import `project.godot` in Godot 4.8 and press F5. The farm opens in Spanish.
2. Plant and water a tree. Advance the clock until fruit is ready. Feed Alba, give her water and try milking her. Mora starts outside lactation.
3. In **Perfiles**, Ctrl-click several agents. Type “elemental de agua, nivel 8”, review the proposed profile and confirm. The six example icons demonstrate local similarity matching. The designer supplies the final art, collision shapes and navigation.
4. **Laboratorio original** opens the memory demo. Press F5 to reopen the farm.

## Integrate

Copy `addons/motor_vivo/` into a test copy of your project. Enable Motor Vivo Universal in Project Settings → Plugins. Check for a single `MotorVivo` autoload pointing to `res://addons/motor_vivo/core/motor.gd`. Configure the `granja` or `fantasia` profile once before registering agents. See the [GDScript example](README.md#integración-en-otro-juego) and [module guide](docs/CAMPO_GUIA.md).

Keep Physics 1.1 separate because both variants share a plugin path and autoload. Include the six PNGs under `demo/referencias/` when exporting this demo.

## Verification

All nine test scripts passed on Linux with Godot 4.8 in headless mode, including 237 counted checks and additional profile, body and load tests. The original PDF includes game-specific integration tests omitted from the public edition. Check rendering and frame rate on the target device.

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
