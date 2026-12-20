# Motor Vivo · índice de versiones

| Versión | Dónde verla | Qué aporta |
|---|---|---|
| Universal 0.1.0–1.2.0 | [Cinco ediciones y manuales](https://github.com/Andelson45/AN#motor-vivo-universal-para-godot-48) | Base, memoria, físicas y mundo vivo. |
| Universal 1.5 | [Fuentes históricas](historico/Motor_Vivo_1_5_Fuentes.zip.base64) | Personajes y aldeas. Código del complemento, sin activos ni escenarios privados. |
| Studio 3.1 | [Fuentes históricas](historico/Motor_Vivo_3_1_Fuentes.zip.base64) | Taller integrado y controles. Código del complemento, sin el kit externo ni binarios. |
| Studio 4.0–5.9 | [16 ediciones explicadas y descargas](https://github.com/Andelson45/AN/blob/motor-vivo-studio-4-previas/README.md) | Herramientas del editor, acciones 2D/3D, diálogos, inventario, audio y comercio. |
| U0.19 | [Módulos fuente](modulos/u019) · [Taller y pruebas](addons/mvu_taller) | Población por distancia, expedientes ficticios, reparto persistente, respaldo alterno y modificación de vehículos. |

El **taller** acepta pintura RGB o paleta, acabado, llantas y kit de carrocería. Mantiene una ficha por vehículo, acepta reparación y rechaza órdenes viejas por número de revisión. La integración del juego decide si el vehículo está detenido y autorizado.

### Recuperar los ZIP históricos

Los archivos terminan en `.zip.base64`. Descarga cada archivo desde **Raw**. En Windows, desde PowerShell en esa carpeta:

```powershell
$n = 'Motor_Vivo_1_5_Fuentes'
[IO.File]::WriteAllBytes("$n.zip",[Convert]::FromBase64String([IO.File]::ReadAllText("$n.zip.base64")))
```

Repite cambiando `1_5` por `3_1`. Son recuperaciones históricas de **fuentes**, no instaladores. No incluyen juegos, modelos, personajes, vehículos, sonidos ni guardados privados. Los paquetes separados correspondientes a 1.3–1.4, 2.0–2.4 y 3.0 no están verificados como descargas públicas independientes.
