# Void Survivor

> **FPS Arena Survival / Roguelite 3D** desarrollado en **Godot Engine 4.7** (Forward Plus).

Enfrenta oleadas crecientes de enemigos en arenas monolíticas suspendidas sobre el vacío. Combina movilidad cinética (*sprint*, *slide*, *rocket jump*), un arsenal progresivo, caja misteriosa y mejoras *roguelite* entre oleadas para sobrevivir el mayor tiempo posible.

---

## Características Principales

- **Combate FPS cinético:** Movimiento fluido con caminata, esprint, agachado, deslizamiento (*slide*), apuntado (*ADS*), cámara en primera/tercera persona, *screen shake* y regeneración de salud tras 4 s fuera de combate.
- **Arsenal progresivo:**
  - **M1911 Blaster** — Pistola semiautomática de alta precisión (`35 DMG` · `0.17 s`).
  - **Fusil Táctico** — Rifle automático de alta cadencia (`24 DMG` · `0.085 s`).
  - **Escopeta de Trinchera** — Ráfaga de 7 perdigones (`7 × 30 DMG` · `0.60 s`).
- **Habilidades especiales:**
  - **Rocket Jump** — Propulsión vertical para reposicionamiento aéreo (`3.5 s` de enfriamiento).
  - **Onda de Choque (`Q`)** — Detonación radial para repeler enemigos cercanos (`5.0 s` de enfriamiento).
- **Sistema de oleadas y enemigos:** Escalado dinámico de dificultad (`WaveManager.gd`) con 5 variantes activas en oleadas: Estándar, Corredor (*Runner*), Bruto (*Brute*), Tóxico (*Toxic*, desde oleada 3) y Gélido (*Frost*, desde oleada 4).
- **Progresión Roguelite & Caja Misteriosa:** Selector táctico de cartas de mejora al completar cada oleada (`ModalMejoras.gd`) y caja misteriosa interactiva en el mapa (`MysteryBox.gd`).
- **Audio procedural y persistencia:** Efectos de sonido sintetizados por código (`SoundFX.gd`) y guardado de récords locales (`Records.gd`).
- **Menú principal y panel de depuración:** Interfaz completa (`MenuPrincipal.gd`) y utilidades de pruebas (`DebugPanel.gd`).

---

## Arquitectura del Proyecto

```text
VoidSurvivor/
├── assets/                 # Modelos 3D (.glb/.fbx), texturas, fuentes, retículas e iconos
├── scenes/
│   ├── MenuPrincipal.tscn  # Escena de inicio (main_scene)
│   ├── Main.tscn           # Arena principal de combate
│   ├── MapaZombies.tscn    # Escenario alternativo
│   ├── Player.tscn         # Controlador FPS, cámara, armas y audio
│   ├── Projectile.tscn     # Proyectiles
│   ├── Enemy*.tscn         # Variantes de enemigos (Normal, Runner, Brute, Toxic, Frost)
│   ├── CajaMisteriosa.tscn # Caja misteriosa de armas/habilidades
│   └── ...                 # Props y entornos auxiliares (Cofre, PilarTorre, mundos)
├── scripts/
│   ├── Player.gd           # Movimiento, combate, armas, habilidades y mejoras
│   ├── Enemy.gd            # IA de persecución, ataque y colisiones
│   ├── WaveManager.gd      # Control de oleadas y spawn progresivo
│   ├── MysteryBox.gd       # Lógica de la caja misteriosa
│   ├── ModalMejoras.gd     # Menú modal de perks roguelite
│   ├── MenuPrincipal.gd    # Menú principal y pantalla de controles
│   ├── SoundFX.gd          # Síntesis procedural de audio
│   ├── Records.gd          # Persistencia de puntuación máxima
│   └── DebugPanel.gd       # Herramientas de depuración en tiempo real
├── project.godot           # Configuración del proyecto (Godot 4.7, Forward Plus)
└── export_presets.cfg      # Presets de exportación
```

---

## Requisitos y Ejecución

### Requisitos
- **Godot Engine 4.7+** (Standard / Forward Plus, compatible con Vulkan 1.2)
- GPU compatible con Vulkan 1.2 / OpenGL ES 3.0

### Abrir en el editor
1. Clona el repositorio:
   ```bash
   git clone git@github.com:Paulob0t/voidSurvivor.git
   cd voidSurvivor
   ```
2. Abre **Godot Engine 4.7+** e importa el archivo `project.godot`.
3. Ejecuta el proyecto con **F5** (la escena inicial es `res://scenes/MenuPrincipal.tscn`).

---

## Documentación Adicional

- [Portafolio de Evidencias (Markdown)](PORTAFOLIO_EVIDENCIAS_PARCIAL2.md)
- [Portafolio de Evidencias (HTML)](PORTAFOLIO_EVIDENCIAS_PARCIAL2.html)
