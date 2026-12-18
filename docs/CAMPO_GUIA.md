# Guía de Campo y Criaturas · Motor Vivo 1.2

## Abrir y probar (Godot 4.8)
1. Extrae el ZIP completo en carpeta nueva. Importa project.godot. Presiona F5: escena demo/granja.tscn.
2. Campo: elige manzano, peral, fresa o flor de luna, planta, riega y acelera con +1h/+4h; humedad, luz y temperatura alteran el crecimiento. Cuando el fruto esté al 100 %, cosecha. La planta vuelve a producir, sin duplicar la misma cosecha.
3. Selecciona Alba (vaca), pulsa Dar alimento y Dar agua; después Ordeñar. Cada botón mueve al granjero a rango y ejecuta la acción tras su duración. Alba empieza en lactancia; Mora (cabra) no está en lactancia y se rechaza el ordeño. Descanso de Alba: 480 minutos de juego. Tras 8h se puede repetir si mantiene salud y necesidades adecuadas y sigue lactando. Embarazo y parto de ganado todavía no se simulan; start_lactation es un evento que el juego llama cuando ocurre un parto u otra regla autorizada.
4. Día, Noche, Lluvia y Sol cambian el tiempo/clima usando el servicio existente. +1h/+4h avanzan realmente el motor. Observa vaca, cabra, ciervo, zorro, dragón y elementales de agua/fuego. Perfiles muestra sus decisiones.
5. En Perfiles selecciona varios NPC con Ctrl/clic, describe p.ej. "elemental de agua, nivel 8", pulsa Vista previa, corrige perfil/nivel en selectores y Confirmar cambios. Se guarda comportamiento y rango de inteligencia; no transforma especie, malla, identidad ni colisiones. Los NPC canónicos o bloqueados por misión no se cambian. Texto ambiguo/no reconocido requiere elegir manualmente. Se rechaza una propuesta obsoleta.
6. Imágenes: prueba las seis referencias locales (iconos de persona, vehículo, vaca, zorro, dragón y fuego), o carga PNG/JPG/WebP hasta 16 MB/16 megapíxeles. Similitud no es probabilidad ni reconocimiento universal. Corrige la categoría o marca No reconocido. Guardar como ejemplo añade un descriptor de la imagen validada por ti; no entrena una red neuronal. No modifica NPC automáticamente. Los ejemplos corregidos se guardan en la partida.
7. Prueba habilidad del dragón contra el objetivo de práctica y alerta al ciervo. Autoataque está apagado por defecto; se activa mediante API específicamente.
8. Guardar/Cargar usa user://motor_vivo_granja_demo.sav; los perfiles de Memoria y granja tienen IDs distintos. Laboratorio original abre la escena anterior.

## Catálogo inicial (45 perfiles)
- 2 categorías generales: persona y vehículo.
- 20 animales: vaca, cabra, oveja, caballo, perro, gato, gallina, cerdo, ciervo, conejo, zorro, lobo, oso, águila, tortuga, pez, tiburón, cocodrilo, mono y murciélago.
- 15 seres mitológicos: dragón, grifo, unicornio, fénix, trol, gólem, sirena, espíritu, centauro, minotauro, kraken, pegaso, hada, hidra, quimera.
- 8 elementales: fuego, agua, tierra, aire, hielo, rayo, luz, sombra.
Prototipos de patrones compartidos (ganado, compañero, presa, acechador, manada, territorio, aéreo, acuático, guardián, afinidad), no representación científica de todas las especies. Mitológicos: reglas ficticias modificables. Rango 1-10 separado de LOD. Influye en percepción, refugio, defensa y retirada. Los animales recuerdan el cuidado mediante el bus de eventos. No genera código ni aprende sin límites. Criaturas parlantes requieren can_speak y canon del juego.

## API reutilizable
    var p = MotorVivo.make_profile("fantasia")
    p.dimension = "3d"
    p.modules.append("campo") # opcional
    MotorVivo.configure(p)
    # Registrar actores con posición, hogar, trabajo, agua, comida (Vector3)
    var c = MotorVivo.service("creatures")
    var proposal = c.preview(["npc1","npc2"], "un dragón, nivel 8")
    # Mostrar propuesta; confirmar después de revisión:
    c.apply_preview(proposal, "dragon", 8)
    c.alert("npc1","amenaza",30.0) # región y percepción
    c.set_auto_cast("npc1",true) # solo si el creador lo autoriza

creatures.assign(id,profile_id,rank), define_profile(id,dictionary), record(id), profile_of(id). Los perfiles personalizados eligen patrón, vocabulario en español, ciclo day/night/any, clase human/vehicle/animal/myth/elemental, elemento y habilidad existente o cadena vacía. group(id,leader,members) registra hasta 16 de perfil pack; group_alert comparte alertas dentro del alcance. cast(id,target) valida vida, alcance, zona, maná y descanso con combat; escudo usa defensa, sanación modifica salud, aliento/ola/ráfaga/descarga llaman attack. Afinidades ficticias: mismo elemento reduce daño, fuego/hielo y agua/fuego ventaja. No son proyectiles físicos/VFX completos. creature_action conecta VFX/animaciones. La defensa automática solo ocurre ante amenaza registrada explícitamente y cuando se habilita.

### Campo
plot(id,position,zone,owner), register_animal(id,species,owner,female,adult,lactation_minutes), start_lactation, stop_lactation, request(actor,action,target,options) y perform(...) (ejecución inmediata validada), inspect, crop, animal. Acciones plantar (options={"species":"manzano"}), regar, cosechar, alimentar, dar_agua, ordenar (sin tilde en ID). Productos y semillas entran al inventario real, XP de farming y husbandry. define_plant y define_livestock permiten especies con ítems ya definidos en profile.items antes de configure. farm_started señala comienzo de animación y farm_action resultado al terminar. Requisitos de propiedad, distancia, inventario, lactancia y descansos.
La humedad/germinación usa hasta 64 parcelas por tick (máx. 20.000), muestreo climático actual y tiempo transcurrido. Lotes grandes aproximan clima del intervalo, no simulan cada gota pasada. NPC usan actualizaciones por distancia de Memoria, no nodo por cada NPC remoto. No hay simulación cuando el juego está cerrado.

### Integrar arte
- campo/animaciones.gd es un Node: conecta AnimationPlayer (3D/2D) o AnimatedSprite2D, llama attach(MotorVivo,id). animation_map traduce acciones a clips walk, eat, drink, milk, plant, harvest, fly, swim, cast; si no hay clip, devuelve false. No fabrica rig.
- campo/creature_body_3d.gd es CharacterBody3D optativo: añade CollisionShape3D, opcional navigation y mesh_pivot; attach(motor,id). Sigue target con move_and_slide y gravedad o vuelo/nado (flight_enabled/swim_enabled, según reglas/volúmenes del juego). Lejano se oculta y deja de colisionar, estado lógico continúa. No crea/descarga escenas, usa streaming original. No deduce volumen acuático, navmesh, malla ni rig desde imágenes.
- Demo: mallas simples, animación procedural de crecimiento, pasos, cabeza, alas, postura/utensilios; no modelos de producción ni colisiones/navegación de granja completas. El adaptador 3D está probado aparte.
- Otro proyecto: copia addons/motor_vivo a una copia de tu proyecto, compara conflictos si ya existe, habilita plugin y autoload. No sobrescribas rama diferente. El editor lista Granja/Fantasía y módulos opcionales. No se mezcló Física 1.1.


## Pruebas y límites

Consulta el [registro de la edición pública](../README.md#pruebas) para reproducir las pruebas en Godot 4.8. La escena usa mallas de ejemplo. Integra tus propias mallas, animaciones, colisiones y navegación. Al exportar la demo incluye las seis imágenes de demo/referencias/.
