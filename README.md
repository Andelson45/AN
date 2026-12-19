# Motor Vivo Studio · Previas 4.0, 4.1 y 4.2

Tres kits independientes para **Godot 4.8**. Cada ZIP es una versión completa, no un parche. Si es tu primera prueba, empieza por **4.2 Previa 1**: conserva las herramientas anteriores y añade las misiones.

## Descargas

| Versión | ZIP original | Tamaño | Qué añade |
|---|---|---:|---|
| 4.0 Previa 1 | [Descargar ZIP](https://github.com/Andelson45/AN/raw/refs/heads/motor-vivo-studio-4-previas/descargas/Motor_Vivo_4_0_Previa_1_Godot_Portable.zip) | 8.12 MiB | Instalador y control directo |
| 4.1 Previa 1 | [Descargar ZIP](https://github.com/Andelson45/AN/raw/refs/heads/motor-vivo-studio-4-previas/descargas/Motor_Vivo_Studio_4_1_Previa_1_Completo.zip) | 8.14 MiB | Estudio rápido y personajes |
| 4.2 Previa 1 | [Descargar ZIP](https://github.com/Andelson45/AN/raw/refs/heads/motor-vivo-studio-4-previas/descargas/Motor_Vivo_Studio_4_2_Previa_1_Completo.zip) | 8.16 MiB | Taller visual de misiones |


## 4.0 Previa 1 · Instalador y control directo
- Instala o actualiza el complemento por proyecto, con revisión del destino, respaldo y restauración del complemento y de la configuración. No es un respaldo del juego completo.
- Permite preparar, revisar y aplicar cambios acotados en escenas 2D y 3D, con deshacer y rehacer. Incluye un ejemplo jugable con suelo, jugador, plataforma móvil y luz.
- El puente con ChatGPT web intercambia JSON manualmente. ATLAS y VozLocal son opcionales; el puente no ejecuta código pegado.
- Prueba: **Motor Vivo → Control directo de Godot → Ejemplo jugable**, en una escena de prueba.

## 4.1 Previa 1 · Estudio rápido y personajes
- Añade **Abrir Estudio** y un formulario para crear, probar, guardar e insertar personajes 2D/3D.
- Ofrece jugador, NPC que saluda, aliado que sigue y guardia que patrulla, con modelos provisionales y colisiones.
- Incluye plantillas editables de GDScript. No genera arte final, rig ni animaciones para los recursos importados.
- Prueba: abre el laboratorio y pulsa **Jugador 2D → Probar personaje**.

## 4.2 Previa 1 · Taller visual de misiones
- Añade recados, exploración, recogida de cristales y secuencias con palancas. Los objetivos se pueden editar y reordenar.
- Incluye diario, ensayo jugable, guardado local y recompensa del taller. Permite exportar el ensayo o insertar solo un kit de marcadores en una escena propia.
- El progreso y las recompensas del taller no sustituyen el inventario, los diálogos ni el guardado de un juego existente.
- Prueba: **Misiones → Recado del mensajero → Probar misión**.

## Instalación
Descomprime cada versión en una carpeta distinta. Importa **MotorVivoUniversal/project.godot** con tu Godot 4.8 y pulsa **F5** para abrir el laboratorio. Si vas a instalar el complemento, usa **INSTALAR_MOTOR_VIVO.cmd** o el proyecto de la carpeta **Instalador**, y elige primero una **copia** del juego. No se incluyen el ejecutable de Godot ni los modelos de voz.

## Verificación
Se comprobó la integridad de los tres ZIP. Los archivos **PRUEBAS_40.md**, **PRUEBAS_41.md** y **PRUEBAS_42.md** documentan las pruebas anteriores en Godot 4.8, Linux y sin ventana. La revisión visual en Windows, los proveedores de IA reales y la integración en un proyecto de producción requieren pruebas por separado. Estas previas no son juegos terminados.

La integridad del contenido coincide con el manifiesto interno de cada kit. Las sumas SHA‑256 de los ZIP originales están en [SHA256SUMS.txt](SHA256SUMS.txt).
