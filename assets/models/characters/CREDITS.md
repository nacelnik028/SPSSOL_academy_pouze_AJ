# Postavy učebny 04 / Konverzace v angličtině

Modely `emma`, `oliver`, `sophie`, `grace`, `daniel`, `noah`, `james`, `lucy`
(`<id>.gltf`, `.bin`, `<id>_albedo.png`, `<id>_normal.png`, `<id>_orm.png`) sestavuje
`tools/blender/characters.py` v Blenderu 5.1 s rozšířením MPFB 2 (MakeHuman Plugin
for Blender, GPL; kód rozšíření se do hry nedostává, jen jím vytvořená data).

Zdrojové díly: **MakeHuman system assets** (balík `makehuman_system_assets_cc0.zip`
z <http://www.makehumancommunity.org>), licence **CC0 1.0** (uvolněno jako CC0 v září
2020; držitelé práv v té době Data Collection AB, Joel Palmius, Jonas Hauquier):

- základní síť a výchozí kostra MakeHuman (`default` rig, zredukovaný na 34 kostí),
- kůže `young_caucasian_female`, `middleage_caucasian_male`, `young_asian_female`,
  `young_african_female`, `young_african_male`, `young_caucasian_male2`,
  `young_asian_male`, `middleage_caucasian_female`,
- oči `high-poly` (duhovky `brownlight`, `blue`, `brown`, `grey`, `green`),
  obočí `eyebrow001`, `003`, `004`, `006`, `007`, `008`, `011`, `012`,
  řasy `eyelashes01`, `02`, `03`, zuby `teeth_base`, jazyk `tongue01`,
- vlasy `ponytail01`, `short02`, `braid01`, `afro01`, `short04`, `short01`,
- oblečení `female_elegantsuit01`, `male_elegantsuit01`, `male_casualsuit05`,
  `male_casualsuit01`, obuv `shoes03`, `shoes04`.

Úpravy: póza paží, smazané skryté části těla, zjednodušení sítí, barvy uniforem
podle rolí, nové rozložení UV do jednoho atlasu a zapečení textur (barva s okluzí,
normály, okluze/drsnost). Bez log a značek výrobců. Přesný seznam dílů každé postavy
je v `test-output/characters_bake/report.json` (vzniká při sestavení) a v `CHARACTERS`
skriptu.
