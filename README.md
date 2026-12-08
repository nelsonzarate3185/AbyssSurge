# Abyss Surge — Roblox

RPG de acción en **Roblox**: Cazadores Despiertos en el mundo de Aetheron, mazmorras de 3 pisos + jefe,
rangos E → SSS, evolución de poderes y la historia de Lyra, Kael, Vex y Vor.

Todo el mundo (aldea, portales, arenas, enemigos, UI) se genera **por código** al darle Play: no hace
falta importar modelos ni assets.

> ### Estado del repo
>
> La fuente de verdad del diseño es
> [Docs/Abyss_Surge_Trama_y_Personajes.pdf](Docs/Abyss_Surge_Trama_y_Personajes.pdf).
>
> [STORY.md](STORY.md), [GAME_MECHANICS.md](GAME_MECHANICS.md) y
> [CHARACTER_DESIGN.md](CHARACTER_DESIGN.md) están reescritos desde ese PDF y
> son válidos para la versión Roblox.
>
> El juego vive en [`src/`](src/) (proyecto Rojo) y corre completo: aldea,
> clases, poderes, mazmorras, rangos, historia y monetización con Developer
> Products. Ver "Qué incluye" abajo.
>
> [Design/](Design/) tiene specs de arte de una versión anterior del juego
> (buceo/descenso) que no se actualizaron todavía a los Cazadores — hoy el
> cliente no necesita sprites porque genera todo por código.

## Abrir y jugar (2 minutos)

1. Doble click en **`AbyssSurge.rbxlx`** (o en Roblox Studio: *File → Open from File*).
2. Apretá **Play** (F5). La aldea se construye sola al iniciar el servidor.
3. Para que se guarde el progreso en Studio: *Home → Game Settings → Security →* activá
   **Enable Studio Access to API Services** (primero tenés que publicar el lugar con *File → Publish to Roblox*).

> En modo edición el Workspace se ve vacío: es normal, el mapa aparece al darle Play.

## Controles

| PC | Acción |
|---|---|
| WASD | Moverse |
| Click | Ataque básico (apunta al mouse) |
| Q / E / R / F | Poderes de clase |
| Shift o C | Esquivar (invulnerable ~0,45 s) |
| T | Interactuar (portales, NPCs, altar, tienda) |
| Rueda | Zoom de cámara isométrica |

En móvil: joystick + botones en pantalla; los ataques apuntan solos al enemigo más cercano.

## Qué incluye

- **4 clases** con los stats del documento de diseño: Dark Slayer, Phantom Guard, Abyss Mage, Beast Hunter.
  Cada una con 4 poderes (Q/E/R/F): cortes, áreas, proyectiles, dashes, escudos, curación, buffs e invocaciones.
- **Evolución de poderes** en el Altar (4 niveles por poder, requiere oro + esencia + rango).
  Ej.: Golpe Sombra → Cortadura Abismo → Tornado Oscuro (área) → Invocación Espectros (área + espectros).
- **Rangos E, D, C, B, A, S, SS, SSS**: suben HP/ATK/DEF y el aura del personaje crece y se oscurece.
- **5 mazmorras** (Actos I–V): Grieta de los Goblins, Bosque Marchito, Cripta Hueca, Profundidades del Abismo
  y la Ciudadela de Vor. 3 pisos + jefe, dificultad Normal / Hard / Imposible, costo 10 de energía.
- **Jefes con ataque telegrafiado** (círculo rojo): se esquivan con Shift.
- **Historia**: intro de Vex y Lyra, diálogos de Lyra y Kael según tu rango, susurros de Vex al subir de rango,
  Vor como jefe final y **elección de final** (Unión / Sacrificio / Nuevo Líder).
- **Energía** que se regenera (1 cada 30 s, también offline), **cristales** sin pay-to-win (energía y revivir).
- **Monetización real**: 5 Game Passes y 9 Developer Products de la experiencia publicada
  (`src/shared/MonetizationConfig.lua`), con entrega e idempotencia del lado del servidor
  (`src/server/Monetization.lua`). Doble XP y Cazador Rango S ya multiplican XP/botín en las
  mazmorras; Recolector Automático, Cazador Rango C y Monarca de Sombras son cosméticos sin
  sistema todavía (no hay inventario ni loadout de equipo que extender).
- **Guardado** con DataStore (autoguardado cada 2 min y al salir).
- **Cámara isométrica** estilo Clash of Clans (botón para cambiar a cámara libre).

## Estructura del workspace

| Carpeta | Qué contiene |
|---|---|
| [Docs/Abyss_Surge_Trama_y_Personajes.pdf](Docs/Abyss_Surge_Trama_y_Personajes.pdf) | **Fuente de verdad** del diseño |
| [STORY.md](STORY.md) | Trama, mundo de Aetheron, 6 actos |
| [GAME_MECHANICS.md](GAME_MECHANICS.md) | Combate, mazmorras, energía, rangos, economía |
| [CHARACTER_DESIGN.md](CHARACTER_DESIGN.md) | 4 clases jugables, 4 NPCs, rangos, poderes |
| [SETUP_CLAUDE_CODE.md](SETUP_CLAUDE_CODE.md) | Cómo trabajar en este repo con Claude Code |
| [src/](src/) | Todo el juego (proyecto Rojo) — ver detalle abajo |
| [Design/](Design/) | Especificaciones de arte (desactualizadas, ver nota arriba) |
| [Docs/](Docs/) | Índice de documentación |

```
AbyssSurge_rblx/
├── AbyssSurge.rbxlx           ← abrir en Roblox Studio
├── default.project.json       ← proyecto Rojo (para editar en VS Code)
├── tools/build_rbxlx.py       ← regenera el .rbxlx desde src/ sin Rojo
└── src/
    ├── shared/   → ReplicatedStorage.AbyssShared
    │   ├── Config.lua             (balance: clases, poderes, enemigos, mazmorras, rangos, tienda)
    │   ├── MonetizationConfig.lua (IDs de Game Passes y Developer Products reales)
    │   └── Story.lua              (diálogos y narrativa)
    ├── server/   → ServerScriptService
    │   ├── Main.server.lua    (entrada, red, prompts, compras)
    │   ├── DataService.lua    (DataStore, stats, energía, cristales)
    │   ├── Monetization.lua   (entrega de Game Passes/Developer Products, multiplicadores de XP/botín)
    │   ├── WorldBuilder.lua   (aldea, portales, arenas, iluminación)
    │   ├── CombatService.lua  (ataques y poderes validados en servidor)
    │   ├── DungeonService.lua (pisos, jefes, IA, recompensas, revivir)
    │   └── EnemyFactory.lua   (enemigos/jefes hechos de partes)
    ├── client/   → StarterPlayer.StarterPlayerScripts
    │   ├── ClientMain.client.lua (HUD, menús, controles, cámara)
    │   ├── UIKit.lua          (helpers de UI)
    │   └── Effects.lua        (efectos visuales y números de daño)
    └── character/ → StarterCharacterScripts
        └── Health.server.lua  (regenera vida solo en la aldea)
```

## Editar en VS Code con Rojo (recomendado)

1. Instalá Rojo (`aftman add rojo-rbx/rojo` o la extensión *Rojo* de VS Code) y el plugin de Rojo en Studio.
2. En esta carpeta: `rojo serve`.
3. En Studio, plugin Rojo → **Connect**. Lo que edites en `src/` se sincroniza en vivo.

Sin Rojo: editá `src/` y corré `python tools/build_rbxlx.py` para regenerar el `.rbxlx`.

## Monetización

Los IDs reales de Game Passes y Developer Products viven en
[`src/shared/MonetizationConfig.lua`](src/shared/MonetizationConfig.lua) (Creator Dashboard → tu
experiencia → Monetization). La entrega, el dedupe de recibos (`ProcessReceipt`) y los beneficios
en jugabilidad están en [`src/server/Monetization.lua`](src/server/Monetization.lua), inicializado
desde `Main.server.lua`. Para agregar un producto o pase nuevo: sumalo en `MonetizationConfig.lua`
(con su `Grant`) y, si otorga un beneficio de gameplay, consultalo desde `DungeonService.lua` u
otro servicio con `Monetization.HasPass(player, id)`.

## Requisitos

- **Roblox Studio** (instalado localmente)
- **Rojo** (opcional, para editar en VS Code con sync en vivo)
- **Python 3** (opcional, solo si regenerás el `.rbxlx` sin Rojo)

## Convenciones

- Luau: `PascalCase` para módulos y funciones públicas, `camelCase` para variables locales
- Los números de balance van siempre en `Config.lua`, nunca hardcodeados en los servicios
- Los assets binarios grandes (`.psd`, `.wav`, `.fbx`) no van al repo — ver [.gitignore](.gitignore)

## Próximos pasos sugeridos

- Clanes (máx 50, roles, Ciudadela, Clan Wars cada 3 días) con `MemoryStoreService` + DataStore.
- Grupos para entrar a mazmorras con amigos.
- Modelos/animaciones propios (reemplazar `EnemyFactory` y agregar animaciones de ataque).
- Sistema de inventario/loadout para que los pases Cazador Rango C y Monarca de Sombras tengan efecto real.
- Skins cosméticas y mascota sombra (Monarca de Sombras) con modelos propios.
