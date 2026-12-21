# Mareas de costa · Laboratorio 4
Desde F5 → **4 Mareas de costa**. Prueba a comparar **Bajamar** y **Pleamar**
en el mismo punto. El ciclo didáctico dura 112 segundos. Los botones fijan
una fase y detienen el reloj; **Avanzar reloj** reanuda. El deslizador de
viento modifica la altura de onda, no la componente de marea.

- **Playa baja:** muestra seca en bajamar. En la pleamar de prueba hay
  aproximadamente 0,37 m de agua en ese punto, con brisa predeterminada.
- **Muelle:** el tablero a 2,42 m permanece seco. El agua debajo puede tener
  más de un metro de profundidad desde la lámina hasta el suelo.
- **Mar costero** y **Duna alta:** referencias profunda y seca.
- **Nivel de marea** es la cota base de ese momento. **Ola** es la desviación
  instantánea. **Altura del agua** suma las dos. **Sobre apoyo** mide el agua
  por encima de la arena o del tablero, no desde el fondo que hay debajo.
- **V:** vista elevada. **1-4:** elegir sonda. **Esc:** volver al menú.

El laboratorio usa el mismo marea.gd y el mismo include del shader de
Cordillera. El mapa es una muestra local de la costa norte, no la campaña.
El terreno y los pilotes del muelle no se mueven con las olas. No implementa
un personaje, natación, barcos, daño ni dinámica de fluidos.
