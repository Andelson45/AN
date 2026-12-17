# Cora y la panadería: estancias de NPC

Este ejemplo publica el [módulo de estancias](estancias.gd) usado en el prototipo de Cora de *El correo de las mareas*. No contiene el juego ni sustituye los complementos de este repositorio.

El módulo registra una sola ubicación por vecino. Cuando llega a la puerta de un interior, lo oculta en el mapa y lo mueve dentro de la sala. Si cambia su destino, vuelve a la puerta antes de reaparecer fuera. El anfitrión puede consultar quién está presente y recuperar la ubicación interior al cargar una partida.

## Cómo se conecta

- `decidir(vida, vecino)` interpreta el destino y el oficio asignados por el juego anfitrión.
- `avanzar(vida, vecino, delta)` mueve al vecino dentro del edificio y devuelve `true` si gestionó ese tramo.
- `presentes(sala)` y `ubicacion(vida, nombre)` sirven para decidir con quién se puede hablar y explicar dónde está un vecino ausente.
- El anfitrión guarda los registros de `dentro` conservando sus valores `Vector2`, y llama a `restaurar(vida, datos)` al cargar.

El módulo espera las rutas, fichas y destinos del juego anfitrión. El mapa, la interfaz, el reparto y los diálogos completos no forman parte de esta carpeta. El ejemplo de Ada y Leo sigue siendo la escena que abre F5 en este repositorio.

En la copia del juego, las pruebas de Godot 4.8 sin ventana verificaron las transiciones de Cora, el reparto y la restauración de su ubicación al cargar. Este archivo por sí solo no es una escena jugable.
