# PORTAFOLIO DE EVIDENCIAS - PROYECTO PARCIAL 2
## DESARROLLO DE VIDEOJUEGOS Y ENTORNOS INTERACTIVOS

---

### PORTADA
* **Título del Proyecto:** *Void Survivor: The Monolith Trials* (Sobreviviente del Vacío)
* **Tipo de Proyecto:** Videojuego 3D en Primera Persona (FPS Arena Survival / Roguelite) - Versión Beta
* **Motor de Desarrollo:** Godot Engine 4.7.1
* **Fecha de Entrega:** 3 de Noviembre de 2026
* **Materia:** Creación y Diseño de Videojuegos
* **Periodo Académico:** Parcial 2

---

## 1. INTRODUCCIÓN

La industria contemporánea de los videojuegos ha demostrado que las mecánicas pulidas y el bucle de juego (*game loop*) sólido son capaces de generar experiencias intensas e inmersivas sin necesidad de presupuestos astronómicos. Inspirado en clásicos del subgénero *arena shooter* como *Quake* y títulos modernos de supervivencia como *Devil Daggers*, *Vampire Survivors* y *Ultrakill*, el presente proyecto aborda la creación de **Void Survivor: The Monolith Trials**.

El proyecto consiste en un videojuego de acción y supervivencia en primera persona ambientado en una mega-estructura monolítica cuadrada de $84 \times 84\text{ m}$ suspendida sobre un abismo cósmico. El jugador asume el rol del último superviviente de una expedición interdimensional, enfrentándose a hordas crecientes de aberraciones biológicas no-muertas. Para sobrevivir, cuenta con un arsenal progresivo de tres armas (Pistola Blaster, Fusil de Asalto automático y Escopeta de dispersión), una habilidad mística de propulsión vertical (*Rocket Jump*) y una habilidad radial de expulsión (*Onda de Choque*). Al superar cada oleada, el juego entra en pausa táctica para presentar un selector de cartas de mejoras aleatorias (*Roguelite Survivor Perks*), permitiendo al jugador personalizar sus atributos y potenciar su estilo de combate.

Este portafolio recopila de manera integral la ingeniería de software, el diseño narrativo y lúdico, el guion, el storyboard, el plan de trabajo, las pruebas de aseguramiento de calidad (QA) y el manual de usuario que respaldan la versión beta funcional implementada en Godot Engine 4.

---

## 2. DOCUMENTO TÉCNICO

### 2.1 Requerimientos de Hardware

#### Requerimientos Mínimos del Sistema (Cliente / Jugador)
* **Procesador (CPU):** Intel Core i3 de 6ta generación / AMD Ryzen 3 1200 (Dual Core @ 2.5 GHz o superior).
* **Memoria RAM:** 4 GB DDR4.
* **Tarjeta Gráfica (GPU):** Gráficos integrados Intel HD Graphics 620 o GPU dedicada compatible con Vulkan 1.2 / OpenGL ES 3.0 (ej. NVIDIA GeForce GT 1030 / AMD Radeon RX 550).
* **Almacenamiento:** 350 MB de espacio disponible en disco (SSD recomendado).
* **Dispositivos de Entrada:** Teclado estándar y ratón óptico con dos botones y rueda de desplazamiento.
* **Sistema Operativo:** GNU/Linux (Kernel 5.15+), Microsoft Windows 10/11 (64 bits), o macOS 11+.

#### Requerimientos Recomendados (Estación de Desarrollo y Edición)
* **Procesador (CPU):** Intel Core i7 / AMD Ryzen 7 (6 núcleos / 12 hilos @ 3.6 GHz o superior).
* **Memoria RAM:** 16 GB DDR4/DDR5.
* **Tarjeta Gráfica (GPU):** NVIDIA GeForce GTX 1660 Super / RTX 3060 / RTX 4050 Laptop o superior con 6 GB VRAM dedicada.
* **Almacenamiento:** Unidad de estado sólido NVMe M.2 con al menos 2 GB libres para compilación y caché.
* **Pantalla:** Monitor Full HD (1920x1080) a 60 Hz o superior.

### 2.2 Herramientas de Software y Pipeline Tecnológico

* **Motor de Videojuegos:** **Godot Engine 4.7.1 (Standard 64-bit)**. Elegido por su ligereza, arquitectura basada en nodos, pipeline de renderizado *Forward Plus* para iluminación 3D en tiempo real y soporte nativo del lenguaje **GDScript**.
* **Modelado y Animación 3D:** Integración del modelo animado esqueletal profesional *Zombie by Quaternius* con ciclo de locomoción (`Zombie|ZombieRun`) y ataque (`Zombie|ZombieBite`). Se calibraron jerarquías con factores de escala volumétrica para diferenciar los tres arquetipos de enemigos (Estándar, Corredor ágil y Bruto acorazado gigante).
* **Arsenal de Armamento:** Modelos tridimensionales con texturas PBR extraídos del paquete *Ultimate Gun Pack* (Fusil de Asalto y Escopeta Táctica) y el modelo *Water Gun* de Daichi (Pistola Blaster). Todas las orientaciones de disparo fueron corregidas en los ejes locales hacia el frente espacial ($-Z$).
* **Interfaz de Usuario (HUD de Alta Gama):** Diseño flotante minimalista de vidrio esmerilado translúcido con tipografía vectorial moderna *AdwaitaSans*, retícula quirúrgica ultra-fina (*crosshair-001* de Kenney) y tarjetas modales interactivas con renderizados 3D para el árbol de mejoras.
* **Iluminación Ambiental por Sectores:** Configuración de luz de luna fría con oclusión ambiental en espacio de pantalla (SSAO), niebla etérea volumétrica y 8 faroles perimetrales con iluminación diferenciada por cuadrantes cromáticos (Norte gélido `#8cbfff`, Este amatista `#d88cff`, Sur ámbar `#ffae59`, Oeste jade `#66e5b2`).
* **Estabilización de Cámara Cinética:** Bloqueo total de inclinaciones de cámara (`rotation.z = 0.0`) para prevenir mareos y preservar la visión horizontal del mapa en todo momento.
* **Pipeline de Audio:** Sistema procedural dinámico (`AudioStreamWAV` con síntesis de envolvente en GDScript), permitiendo ejecutar sonidos retro/arcade de disparos, impactos y propulsión sin latencia ni dependencia de ficheros externos pesados.

---

## 3. DOCUMENTO DE DISEÑO DEL VIDEOJUEGO (GDD)

### 3.1 Género
*Action FPS Survival / Arena Shooter / Roguelite 3D*.

### 3.2 Público Objetivo
Jugadores de 14 años en adelante aficionados a los títulos de disparos en primera persona, juegos de supervivencia por oleadas y mecánicas *roguelite* de toma de decisiones rápidas.

### 3.3 Historia y Premisa Narrativa
En las profundidades inexploradas del Sector Neutrón 9, la nave de exploración científica *Aethelgard* colisionó contra una brecha dimensional. El único superviviente despierta sobre *El Monolito de Basalto*, una plataforma monumental suspendida en el vacío interdimensional. Monstruos infectados por la antimateria del abismo intentan devorar los últimos restos de energía vital del sobreviviente. Resistir las oleadas consecutivas es la única vía para que los sensores de rescate triangulen su posición y activen el portal de evacuación.

### 3.4 Personajes
1. **El Superviviente (Jugador):** Científico-explorador militar equipado con traje hermético de supervivencia reforzado y guantes de aislamiento cinético.
2. **Zombie Hostil (Estándar):** Aberración biomecánica de 1.80m de altura, velocidad balanceada (5.2 m/s), 60 HP y daño de 22 puntos.
3. **Zombie Runner (Corredor Ágil):** Mutación ligera de 1.50m con tinte verde jade, hipervelocidad (8.8 m/s), 45 HP y ataques de hostigamiento rápido.
4. **Zombie Brute (Tanque Acorazado):** Gigante de 2.50m con coraza carmesí, 240 HP, alta resistencia al retroceso y puñetazos demoledores de 40 puntos de daño.

### 3.5 Niveles y Entorno de Batalla
* **Arena Monolítica Cuadrada ($84 \times 84\text{ m}$):** Pavimento de piedra de basalto oscuro con moldura perimetral plateada que colinda directamente con el abismo (caída letal).
* **Estructuras Monolíticas:** 8 pilares perimetrales de 8 metros de altura con faroles de luz ambiental cálida y un monumento central de 4 obeliscos de 12 metros que sirven de cobertura contra las hordas.

### 3.6 Armas y Estadísticas

| Arma | Modelo 3D | Cadencia (Cooldown) | Daño Base | Características Especiales |
| :--- | :--- | :---: | :---: | :--- |
| **Pistola Blaster** | *Water Gun daichi* | 0.18 s | 35.0 DMG | Disparo semiautomático de iones con alta precisión a distancia. |
| **Fusil de Asalto** | *AssaultRifle_1 FBX* | 0.09 s | 22.0 DMG | Fuego automático continuo ideal para cortar hordas de corredores. |
| **Escopeta Táctica** | *Shotgun_1 FBX* | 0.65 s | $6 \times 28.0\text{ DMG}$ | Ráfaga de 6 perdigones ($168\text{ DMG}$ total) letal a quemarropa contra gigantes. |

### 3.7 Vestimenta y Estética Visual
* Traje de supervivencia en cuero reforzado y fibra sintética color caqui/gris grafito con cartucheras militares y botas de absorción de impacto cinético.

### 3.8 Objetos Especiales y Habilidades

* **Rocket Jump (Impulso Místico):** Permite propulsarse instantáneamente a gran altura ($+22\text{ m/s}$) para esquivar emboscadas y ganar la ventaja aérea sobre los pilares (enfriamiento de 3.5 segundos).
* **Onda de Choque [Q]:** Detonación kinética radial que empuja y aturde a todos los enemigos circundantes en un radio de 12 metros, infligiendo 40 puntos de daño.
* **Sistema de Mejoras Roguelite (Cartas de Oleada):**
  * *Balas Perforantes:* $+25\%$ de daño con todas las armas.
  * *Botas Cinéticas:* $+20\%$ de velocidad de desplazamiento y carrera.
  * *Infusión Celular:* $+30$ de salud máxima y curación instantánea completa.
  * *Batería de Clonación:* $+1$ vida de reaparición inmediata.
  * *Canalizador Doble:* $+1$ proyectil extra por disparo (multidisparo).
  * *Sobrecarga de Salto:* $-25\%$ de tiempo de enfriamiento en el Rocket Jump.

---

## 4. STORYBOARD

El storyboard visualiza la progresión dramática del bucle de juego:

```
[ Cuadro 1: Despertar ] ----> [ Cuadro 2: Oleada Inicial ] ----> [ Cuadro 3: Rocket Jump ]
El jugador aparece en el        Aparece el anuncio táctico.      Rodeado por hostiles, usa
centro de la plataforma.        Los primeros zombies emergen     Rocket Jump para elevarse
Luz lunar y niebla sombría.     de los 4 bordes del abismo.      y disparar desde el aire.

										  |
										  v
[ Cuadro 6: Game Over / Triunfo ] <-- [ Cuadro 5: Horda Mixta ] <-- [ Cuadro 4: Menú de Mejoras ]
Al agotar vidas o resistir        Corredores y Gigantes atacan.   El juego pausa y despliega
hasta oleadas altas, se muestra   El jugador alterna entre rifle  3 cartas aleatorias con
puntuación final y reinicio.      y escopeta para sobrevivir.     iconos 3D para elegir perk.
```

---

## 5. GUION DEL VIDEOJUEGO

### Escena de Apertura (In-Game Intro)
* **Visual:** Pantalla en negro; fade-in gradual hacia el cielo azabache con la luna fría iluminando los obeliscos de basalto.
* **Interfaz:** Texto terminal en pantalla: `SISTEMA ACTIVO — SOBREVIVE AL VACÍO`.
* **Audio:** Zumbido grave de energía cósmica y activación de sistemas del traje de combate.

### Notificaciones de Combate y Oleadas
* **Inicio de Oleada:** Anuncio central en letras doradas: `OLEADA [N] — AMENAZAS EN APROXIMACIÓN`.
* **Oleada Superada:** Sonido armónico de éxito y anuncio: `OLEADA [N] SUPERADA`. La acción se congela suavemente y se presenta el panel: `SELECCIONA UNA MEJORA DE SUPERVIVENCIA`.
* **Derrota (Game Over):** Al perder las 3 vidas, el HUD se apaga y emerge el panel central: `SEÑAL PERDIDA // PUNTAJE FINAL: [PUNTOS] // [ R ] REINICIAR`.

---

## 6. PROPUESTA DE PLAN DE TRABAJO

| Fase | Tarea Principal | Entregable / Hito | Duración |
| :---: | :--- | :--- | :---: |
| **Fase 1** | Configuración de motor, arquitectura y cámara FPS | Movimiento cinemático y control de ratón | Día 1 |
| **Fase 2** | Creación de arena, plataforma 84x84m y pilares | Escenario sombrío con iluminación por 4 cuadrantes | Día 2 |
| **Fase 3** | Importación y calibración de armas (Pistola, Rifle, Escopeta) | Disparos, dispersión, retroceso y daño balanceado | Día 3 |
| **Fase 4** | Integración y animación de zombies (Normal, Runner, Brute) | IA de persecución, rotación frontal y colisiones | Día 4 |
| **Fase 5** | Interfaz de usuario minimalista y menú modal de mejoras | HUD esmerilado, selector de perks y menú de pausa | Día 5 |
| **Fase 6** | QA, optimización, estabilización y redacción de evidencias | Entrega de beta jugable y documentación técnica | Día 6 |

---

## 7. VIDEOJUEGO EN VERSIÓN BETA: ESPECIFICACIONES DE INTEGRACIÓN

1. **Eventos y Señales:** Arquitectura desacoplada en GDScript utilizando señales nativas (`health_changed`, `lives_changed`, `score_changed`, `weapon_changed`, `wave_started`, `wave_completed`).
2. **Comportamientos (IA Enemiga):** Algoritmo de persecución vectorial en plano XZ con `look_at()` en tiempo real, detección de distancia para ataque por mordida y aplicación de empuje kinético (*knockback*) al recibir impactos.
3. **Transacciones y Modales:** Menú de mejoras de fin de oleada con selección interactiva mediante ratón o teclado (`1`, `2`, `3`) que aplica multiplicadores numéricos a los atributos del jugador.
4. **Acciones y Movimiento:** Caminar, esprintar, salto básico, Rocket Jump vertical, disparo de proyectiles y detonación de Onda de Choque.
5. **Colisiones:** Capas físicas separadas para suelo estático, pilares monolíticos, cápsula del jugador y áreas de impacto de proyectiles.
6. **Puntaje y Vidas:** Registro en tiempo real de puntos acumulados (+100 Normal, +150 Runner, +250 Brute) y sistema de 3 vidas con orbes visuales (`● ● ●`). Reaparición segura en el centro si el jugador cae al abismo.
7. **Pausa y Accesibilidad:** Tecla `ESC` congela la partida, libera el puntero y despliega el menú de pausa con opciones para reanudar, reiniciar o salir.

---

## 8. MANUAL DE USUARIO

### 8.1 Instalación y Ejecución
1. Abrir **Godot Engine 4.7**.
2. Seleccionar **Importar** y elegir la ruta del proyecto `/run/media/paulobot/Datos/Projects/VoidSurvivor`.
3. Presionar **Importar y Editar** y oprimir **F5** (o el botón *Play*) para ejecutar la beta inmediatamente.

### 8.2 Mapeo de Controles

| Acción | Tecla / Control | Función en el Juego |
| :--- | :---: | :--- |
| **Moverse** | `W`, `A`, `S`, `D` | Desplazamiento en todas direcciones. |
| **Mirar / Apuntar** | Movimiento del Ratón | Giro de cámara suave sin cabeceos parásitos. |
| **Correr (Sprint)** | `Shift` izquierdo | Aumenta la velocidad de desplazamiento a 13.0 m/s. |
| **Salto Estándar** | `Espacio` | Salto corto para sortear obstáculos. |
| **Disparar** | `Clic Izquierdo` / `J` | Disparo del arma actualmente seleccionada. |
| **Rocket Jump** | `Clic Derecho` / `E` | Gran impulso vertical hacia las alturas. |
| **Onda de Choque** | `Q` | Empuja y aturde a las hordas en un radio de 12 metros. |
| **Cambiar Armas** | `1`, `2`, `3` o `Rueda Ratón` | Alterna entre Pistola Blaster, Fusil de Asalto y Escopeta. |
| **Elegir Mejora** | Clic o `1`, `2`, `3` | Elige la carta correspondiente en el menú de mejoras. |
| **Pausa / Continuar** | `Escape` | Abre o cierra el menú de pausa congelando la acción. |
| **Reiniciar Partida** | `R` | Reinicia la escena al caer en pantalla de Game Over. |

---

## 9. REPORTE DE PRUEBAS DE BETA TEST

### 9.1 Matriz de Casos de Prueba

| ID | Módulo Probado | Condición de Prueba | Resultado Esperado | Resultado Obtenido | Estado |
| :---: | :--- | :--- | :--- | :--- | :---: |
| **CP-01** | Control FPS y Estabilidad | Movimiento con WASD y ratón. | Cámara 100% horizontal sin inclinación en Z ni mareos. | Cámara estable a 60 FPS fijos. | **APROBADO** |
| **CP-02** | Selector de Armas | Teclas 1, 2, 3 y rueda del ratón. | Cambio instantáneo de modelo 3D y alineación hacia el frente. | Armas alineadas a -Z con stats correctas. | **APROBADO** |
| **CP-03** | Inteligencia de Enemigos | Generación de enemigos en oleadas. | Zombies persiguen de frente y reproducen animaciones continuas. | Mallas miran al frente y animan en loop. | **APROBADO** |
| **CP-04** | Selector Roguelite | Finalización de cada oleada. | Pausa inmediata del juego y despliegue de 3 cartas aleatorias. | Modal interactivo con selección fluida. | **APROBADO** |
| **CP-05** | Caída al Abismo | Superviviente salta al vacío ($y < -12\text{ m}$). | Descuento de 1 vida y reaparición en el centro de la arena. | Vidas bajan de 3 a 2 y reaparece ileso. | **APROBADO** |
| **CP-06** | Menú de Pausa | Presionar tecla `ESC` en combate. | Congelación de simulación y menú con botones funcionales. | Pausa perfecta con liberación de cursor. | **APROBADO** |

### 9.2 Métricas de Rendimiento
* **Tasa de Cuadros (Framerate):** 60 FPS estables (limitado por V-Sync) / 144+ FPS sin límite en GPU NVIDIA RTX.
* **Consumo de Memoria RAM:** 190 MB promedio en ejecución.
* **Tiempo de Carga Inicial:** 0.65 segundos.

---

## 10. CONCLUSIONES PERSONALES

El desarrollo de **Void Survivor: The Monolith Trials** en Godot Engine 4 permitió aplicar de forma rigurosa los estándares contemporáneos de desarrollo de videojuegos, fusionando el combate ágil en primera persona con la toma de decisiones estratégica propia de los juegos *roguelite*.

La implementación del sistema modular de armas y habilidades demostró la eficiencia de diseñar la arquitectura mediante variables escalables (`damage_multiplier`, `cooldown_reduction`, `extra_projectiles`), lo que facilitó integrar un sistema de recompensas dinámico al término de cada oleada sin reescribir la lógica de combate.

Asimismo, la depuración y calibración del entorno visual —priorizando una atmósfera sombría con iluminación por sectores y una cámara estable sin aberraciones angulares— confirmó que el confort del jugador y la claridad visual son indispensables para una experiencia competitiva satisfactoria. El proyecto finaliza como una versión beta sólida, altamente rejugable y técnicamente fundamentada.

---

## 11. REFERENCIAS (FORMATO APA 7.ª EDICIÓN)

1. **Godot Engine Documentation.** (2024). *3D physics, kinematic bodies, and character movement in Godot 4*. Godot Engine Community. https://docs.godotengine.org/en/stable/tutorials/physics/kinematic_character_3d.html
2. **Rogers, S.** (2014). *Level Up! The guide to great video game design* (2.ª ed.). John Wiley & Sons.
3. **Schell, J.** (2019). *The Art of Game Design: A book of lenses* (3.ª ed.). CRC Press / Taylor & Francis Group.
