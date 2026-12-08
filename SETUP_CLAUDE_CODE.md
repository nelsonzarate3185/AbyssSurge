# Trabajar en AbyssSurge con Claude Code

## Estructura mental del repo

Dos dominios que casi no se tocan entre sí:

1. **`src/`** — Luau, todo el juego (Rojo). No depende de nada externo.
2. **`Docs/` + `*.md` raíz** — la fuente de verdad narrativa y de mecánicas.

Si un cambio de balance o de diseño toca ambos, empezá por `GAME_MECHANICS.md`
y después reflejalo en `src/shared/Config.lua`.

## Comandos frecuentes

```bash
rojo serve                      # sirve src/ en vivo para el plugin de Rojo en Studio
python tools/build_rbxlx.py     # regenera AbyssSurge.rbxlx desde src/ sin Rojo
```

## Convenciones que conviene respetar

### Luau (`src/`)
- `src/shared/` → `ReplicatedStorage.AbyssShared` (balance y narrativa, sin lógica de servidor/cliente)
- `src/server/` → `ServerScriptService` (toda la autoridad: combate, mazmorras, datos, compras)
- `src/client/` → `StarterPlayer.StarterPlayerScripts` (HUD, input, cámara, efectos)
- `src/character/` → `StarterCharacterScripts`
- Los números de balance van **siempre** en `Config.lua`, nunca hardcodeados en los servicios
- `PascalCase` para módulos y funciones públicas, `camelCase` para variables locales

## Reglas de oro

- **El cliente nunca decide recompensas.** Todo lo que acredita oro, esencia,
  EXP o rango pasa por `src/server/DungeonService.lua` y similares — el
  cliente solo muestra feedback.
- **Los assets binarios grandes no van al repo.** `.psd`, `.wav`, `.fbx`,
  `.blend` están en `.gitignore`. El mundo se genera por código: no hace
  falta importar modelos para jugar.
- **Los `.md` de diseño son la fuente de verdad.** Si el código contradice a
  `GAME_MECHANICS.md`, uno de los dos está mal — decidí cuál antes de seguir.

## Al pedirle cambios a Claude

Contexto útil para incluir en el prompt:

- Qué capa tocás (`src/shared/`, `src/server/`, `src/client/`)
- Si el cambio afecta el balance (clases, poderes, mazmorras, rangos, tienda)
- Números de balance: marcalos `[TUNE]` si son provisorios

Ejemplos que funcionan bien:

> "En `src/server/DungeonService.lua`, agregá una recompensa extra de esencia
> si se limpia la mazmorra en modo Imposible sin perder HP."

> "Actualizá `Config.lua` con la fórmula de ascenso de rango de
> `GAME_MECHANICS.md` sección 4."

## Setup inicial de máquina

```bash
# Roblox Studio ya instalado localmente
aftman add rojo-rbx/rojo         # o instalá el plugin "Rojo" en Studio
rojo serve                       # en la raíz del repo
```

En Studio: abrí `AbyssSurge.rbxlx`, instalá el plugin de Rojo y conectá con
**Connect**. Lo que edites en `src/` se sincroniza en vivo.
