# Motor Vivo · Enlaces 07

Laboratorio independiente construido desde Recorridos 06; no reemplaza Studio.
Pulsa F5 y entra en «6 · Conectar destinos de forma segura». E prueba una ida
o vuelta, B añade/quita un obstáculo sobre el punto de llegada, Escape vuelve.
Al bloquear el punto, la sonda no se mueve. No hay barcos ni pagos en el módulo.

## Reutilizar
Copiar addons/motor_vivo_enlaces y cargar enlaces.gd. Desde el mundo que
controla el viaje: registrar(id, llegada, acción_opcional, amarre_opcional,
radio), conectar(origen, destino), cercano(pos), destino_desde(id), y
llegada_de(id). El mundo elige requisitos de misión, input, pose inicial,
checkpoint, mensajes, carga del terreno y el tipo de salto o transición.

Después de cargar la colisión del destino, validar_apoyo(espacio, posicion,
RIDs_excluidos, máscara) exige cinco rayos con base firme y espacio libre
para la cápsula. Devuelve ok y p al validar, o causa en un rechazo. No ejecuta
el movimiento por sí mismo. Las medidas de la cápsula visualizada son
aproximadamente 1.27 m de altura y 0.305 m de radio; no asumir ese tamaño
para cualquier avatar. El amarre es referencia de vehículo, nunca aparición.

No escribe guardados ni registra acciones automáticas. Un destino retirado
no deja enlace válido. El ejemplo integrado se prueba en Cordillera 0.25.
