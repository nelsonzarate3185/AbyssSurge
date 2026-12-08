# Branding

Emblema oficial de Abyss Surge: un anillo violeta roto por una grieta
cian→violeta→dorado, con el núcleo dorado-blanco en el punto de quiebre.
Reutiliza la paleta de marca de `src/client/UIKit.lua` (violeta `#A046FF`,
cian `#00DCFF`, dorado `#FFCD46`).

- `abyss-surge-icon.png` — 512×512, para el ícono de la experiencia en el
  Creator Dashboard de Roblox (Experience Settings → Basic Info → Icon) o en
  Studio (Game Settings → Basic Info).
- `abyss-surge-banner.png` — 1920×1080, con el wordmark "ABYSS SURGE", para
  usar como thumbnail/miniatura de la experiencia.
- `generate_emblem.py` — script Python (PIL/Pillow) que genera ambas
  imágenes de forma reproducible: `python generate_emblem.py <carpeta_salida>`.

Roblox no permite subir el ícono/miniatura por API sin credenciales; hay que
subirlos manualmente desde el Creator Dashboard o Studio.

## Badges/emblemas de logros

`Badges/` tiene los 10 emblemas de logros como PNG 512×512 reales, generados
con `generate_badges.py` (mismo flujo: `python generate_badges.py <carpeta>`).
Comparten el mismo anillo con marcas de progreso (tick marks) que el emblema
principal, pero cada uno con su símbolo y color de acento:

| Archivo | Logro | Condición | Color |
|---|---|---|---|
| `badge-despertar.png` | Despertar | Entrar al juego por primera vez | `#8F86B8` |
| `badge-primera-mazmorra.png` | Primera Mazmorra | Completar tu primera mazmorra | `#E0612B` |
| `badge-rango-c.png` | Rango C | Alcanzar el rango C | `#9D4EDD` |
| `badge-rango-b.png` | Rango B | Alcanzar el rango B | `#B75CFF` |
| `badge-rango-a.png` | Rango A | Alcanzar el rango A | `#CF5CFF` |
| `badge-rango-s.png` | Rango S | Alcanzar el rango S | `#E85AD9` |
| `badge-monarca.png` | Monarca | Derrotar a Vor, el jefe final | `#FFCD46` |
| `badge-gremio.png` | Gremio | Unirte a un clan (*futuro*: aún no existe el sistema de clanes) | `#00B8C9` |
| `badge-explorador-abisal.png` | Explorador Abisal | Limpiar las 5 mazmorras al menos una vez | `#2FB88A` |
| `badge-el-ultimo-capitulo.png` | El Último Capítulo | Elegir uno de los tres finales | `#F2E2B6` |

El otorgamiento ya está conectado en el código (`src/server/Badges.lua` +
`src/shared/BadgesConfig.lua`), disparado desde `Main.server.lua` (Despertar,
El Último Capítulo) y `DungeonService.lua` (Primera Mazmorra, Rango C/B/A/S,
Monarca, Explorador Abisal). Falta un solo paso manual por cada badge: crearlo
en el Creator Dashboard de la experiencia (Create → Badges → subís el PNG
correspondiente) y copiar el `BadgeId` que te da a la entrada correspondiente
en `BadgesConfig.List`. Mientras `BadgeId` sea `nil` para una entrada, el
otorgamiento de ese badge simplemente no hace nada (no falla). `Gremio` queda
con el símbolo listo pero sin forma de otorgarse hasta que exista el sistema
de clanes.
