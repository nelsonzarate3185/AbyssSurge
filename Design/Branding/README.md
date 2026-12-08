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
