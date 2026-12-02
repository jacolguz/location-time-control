# Location & Time Control

[English](README.md) | **Español**

Un mod de utilidad ligero y personalizable para Factorio que reúne la ubicación actual, el reloj planetario, el control de velocidad y la pausa de la simulación en una interfaz compacta y fiel al estilo original del juego.

Diseñado para integrarse de forma natural en la interfaz de Factorio, reduciendo al mínimo el consumo de CPU y el impacto sobre los UPS.

## Funcionalidades

### Ubicación

- Muestra el icono y el nombre de la ubicación que estás observando.
- Se adapta a la vista remota, independientemente de dónde se encuentre tu personaje.
- Compatible con planetas, superficies y plataformas espaciales.
- Muestra el nombre de la plataforma, el lugar donde se encuentra en órbita o su destino durante el viaje.
- Detecta los cambios de sentido durante los desplazamientos entre ubicaciones espaciales.
- Permite abrir Factoriopedia pulsando el icono de ubicación, de forma opcional.

### Reloj planetario

- Muestra la hora local del planeta en formato de 24 horas.
- Se adapta automáticamente a la superficie que estás observando.
- Al observar una plataforma espacial en órbita, muestra la hora local del planeta siempre que su superficie esté disponible.
- Indica que no hay hora local disponible mediante `--:--` en color gris.
- Distingue visualmente las superficies cuyo ciclo de día y noche está congelado.
- Permite elegir entre precisión fija y dinámica.

#### Precisión del reloj

Puedes elegir entre intervalos fijos de 1, 5, 10, 15, 20, 30 o 60 minutos, o activar el modo dinámico.

La precisión dinámica selecciona automáticamente el intervalo más adecuado entre 5, 10, 15, 20 o 30 minutos, en función de la duración del día en cada planeta y con independencia de la velocidad de simulación.

La precisión predeterminada es de 1 minuto.

### Controles de simulación

- Pausa y reanuda la simulación sin necesidad de acceder al editor de mapas.
- Reduce a la mitad o duplica la velocidad de simulación.
- Alterna entre la velocidad normal y la utilizada anteriormente.
- Permite configurar la velocidad máxima entre x2 y x128.
- Detecta y refleja automáticamente los cambios de velocidad realizados fuera del mod.

La velocidad mínima es /8 y la máxima predeterminada es x16.

El indicador de velocidad utiliza tres colores:

| Color | Velocidad de simulación |
|---|---|
| Blanco | Velocidad normal (x1) |
| Azul claro | Inferior a la velocidad normal |
| Ámbar | Superior a la velocidad normal |

### Atajos de teclado

| Acción | Atajo predeterminado |
|---|---|
| Pausar / reanudar simulación | Alt + Pausa/Inter |
| Reducir velocidad a la mitad | Mayús + Num − |
| Duplicar velocidad | Mayús + Num + |
| Alternar velocidad normal / anterior | Mayús + Num * |

Todos los atajos pueden reasignarse desde los ajustes de controles de Factorio.

Los atajos de velocidad predeterminados coinciden con los del editor de mapas del propio juego. El mod no ejecuta estos atajos mientras está activo el modo editor, evitando así que una misma pulsación modifique la velocidad dos veces.

### Personalización

Cada jugador puede personalizar la interfaz de forma independiente desde los ajustes del mod.

| Ajuste | Valor predeterminado |
|---|---|
| Mostrar ubicación actual | Activado |
| Mostrar icono | Activado |
| Abrir Factoriopedia desde el icono | Desactivado |
| Mostrar nombre | Activado |
| Mostrar reloj planetario | Activado |
| Precisión del reloj | 1 minuto |
| Mostrar controles de simulación | Activado |
| Mostrar botón de pausa | Activado |
| Desplazamiento experimental de la cámara remota | Desactivado |

La velocidad máxima de simulación es un ajuste global.

Las preferencias individuales se conservan aunque se desactive la opción principal de la que dependen. Los jugadores autorizados pueden seguir utilizando los atajos de teclado aunque los controles de simulación estén ocultos.

### Desplazamiento experimental de la cámara remota

Esta función opcional permite desplazar la cámara remota mientras la simulación está pausada.

Cada pulsación de una tecla de movimiento desplaza la cámara dos casillas sin avanzar la simulación.

Esta función tiene algunas limitaciones:

- Solo está disponible en la vista remota.
- Mantener pulsada una tecla no permite el desplazamiento continuo.
- Los inventarios y las interfaces de las entidades siguen sin estar disponibles durante la pausa.
- No afecta al movimiento habitual del personaje.

Esta función está desactivada de forma predeterminada.

## Multijugador

Location & Time Control es compatible con el modo multijugador.

- Solo los administradores pueden cambiar la velocidad, pausar o reanudar la simulación.
- Todos los jugadores pueden consultar su ubicación actual, la hora planetaria y la velocidad de simulación.
- Las preferencias de visualización se configuran de forma individual.
- Los jugadores que no sean administradores conservan el indicador de velocidad con sus colores correspondientes, aunque los controles de simulación permanezcan desactivados.
- Los jugadores que observan una misma superficie con idéntica precisión horaria comparten los cálculos del reloj.

El funcionamiento en multijugador se ha probado en una partida LAN con dos jugadores.

## Rendimiento

Location & Time Control está diseñado para minimizar su impacto sobre el rendimiento de la simulación.

Entre las técnicas de optimización utilizadas se incluyen:

- Planificación adaptativa del reloj en función del momento en que sea necesario actualizar la hora mostrada.
- Cálculos horarios compartidos entre jugadores que observan una misma superficie.
- Registro condicional de los eventos del reloj que se ejecutan en cada tick.
- Almacenamiento en caché de las referencias a elementos de la interfaz y de la información de ubicación.
- Actualización de la interfaz únicamente cuando cambian los valores mostrados.
- Actualizaciones basadas en eventos siempre que la API de Factorio lo permite.
- Comprobaciones periódicas ligeras para detectar cambios externos en la simulación.
- Ausencia de recorridos periódicos de entidades, chunks o plataformas que no se estén observando.

Las comprobaciones generales de estado se realizan cada seis ticks de simulación. Las muestras del reloj se programan de forma adaptativa, con un intervalo máximo de seguridad de 60 ticks de simulación para detectar cambios externos en la hora planetaria y en la duración del día.

El mod no requiere bibliotecas de terceros.

## Compatibilidad

- **Factorio:** versión 2.1.25 o posterior dentro de la rama 2.1.
- **Space Age:** compatible, pero no es necesario tenerlo instalado.
- **Un jugador:** compatible.
- **Multijugador:** compatible.
- **Vista remota:** compatible.
- **Mods que añaden planetas:** el mod está diseñado para admitirlos mediante las API nativas de superficies y ubicaciones espaciales de Factorio, aunque no se ha probado individualmente con estos mods.

El uso simultáneo de otros mods que controlen la velocidad, la pausa o la hora planetaria puede provocar la aparición de elementos duplicados en la interfaz o conflictos entre atajos de teclado.

## Idiomas

La interfaz del mod está completamente traducida a 14 idiomas.

| Idioma | Idioma |
|---|---|
| Inglés | Japonés |
| Español | Coreano |
| Alemán | Portugués de Brasil |
| Francés | Polaco |
| Ruso | Italiano |
| Chino simplificado | Ucraniano |
| Checo | Turco |

Cualquier corrección o sugerencia para mejorar las traducciones será bienvenida.

## Instalación

Puedes instalar Location & Time Control directamente desde el navegador de mods integrado en Factorio.

Si prefieres realizar la instalación manualmente, coloca el archivo ZIP en la carpeta de mods de Factorio sin descomprimirlo.

En Windows, la ruta predeterminada es:

`%APPDATA%\Factorio\mods`

El mod puede incorporarse a una partida ya iniciada. Se recomienda realizar una copia de seguridad de la partida antes de instalar o desinstalar cualquier mod.

## Desinstalación y recuperación

Antes de desinstalar el mod, reanuda la simulación y restablece la velocidad normal (x1).

Si la simulación está pausada y el botón de pausa habitual está oculto, aparecerá un botón de recuperación para los jugadores autorizados.

También puedes utilizar el siguiente comando:

`/ltc-resume`

En multijugador, solo los administradores pueden ejecutar este comando.

Si has desinstalado el mod mientras la simulación estaba pausada y no puedes reanudarla con normalidad, vuelve a instalarlo y utiliza los controles de recuperación.

## Desarrollo

El proyecto está desarrollado en Lua y utiliza las API nativas de Factorio, tanto para la ejecución del mod como para la definición de prototipos.

| Archivo o directorio | Finalidad |
|---|---|
| `control.lua` | Gestión de eventos, interfaz y controles de simulación |
| `data.lua` | Estilos de interfaz, fuentes, sprites y atajos de teclado |
| `settings.lua` | Definición de los ajustes del mod |
| `scripts/model.lua` | Resolución de ubicaciones y cálculos horarios |
| `scripts/clock.lua` | Planificador adaptativo del reloj y suscripciones compartidas |
| `locale/` | Traducciones de la interfaz del mod |
| `tests/` | Pruebas independientes en Lua |

Las pruebas automatizadas abarcan los cálculos horarios, la planificación de actualizaciones, los controles de simulación, el comportamiento de la interfaz y las suscripciones compartidas del reloj.

Estas pruebas complementan las realizadas dentro del juego y pueden ejecutarse sin necesidad de tener Factorio en funcionamiento.

Documentación oficial de la API: [Factorio Lua API](https://lua-api.factorio.com/2.1.25/).

## Sugerencias y contribuciones

Los informes de errores, las sugerencias, las mejoras de traducción y las contribuciones al código son bienvenidos.

Al comunicar un problema, indica la versión de Factorio, la versión del mod, los ajustes relevantes y los pasos necesarios para reproducirlo.

## Agradecimientos

Inspirado parcialmente en [Time Tools](https://mods.factorio.com/mod/TimeTools) por sus controles de velocidad y en [It's About Time!](https://mods.factorio.com/mod/its-about-time) por su reloj planetario y el concepto de precisión dinámica.

## Licencia

Copyright © 2026 jacolguz.

Location & Time Control se distribuye bajo la Licencia Pública General de GNU, versión 3 o, a tu elección, cualquier versión posterior (`GPL-3.0-or-later`).

Consulta el archivo [LICENSE](LICENSE) para acceder al texto completo de la licencia y [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) para consultar los avisos legales de terceros.
