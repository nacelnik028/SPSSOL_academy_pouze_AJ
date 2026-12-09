# SPŠSOL Academy – Angličtina

Samostatná hra s jedinou učebnou: **Konverzace v angličtině** (učebna 04 ze SPŠSOL Academy). Hráč prochází
anglické rozhovory v hotelu, na letišti a v restauraci na PC nebo v brýlích PICO 4 / PICO 4 Ultra. Hra vznikla
z plné SPŠSOL Academy 2.4.10 (soukromý repozitář `nacelnik028/IT_support`). Ostatní učebny, chodba, rozcestník,
mise, data a modely jsou z kódu i z balíčků odstraněné.

Verze **1.0.0** · Godot 4.7.2 · Windows x64 a Android (PICO, OpenXR) · autor Vít Kellner.

## Co hra umí

- **Hlavní menu hned po spuštění** (i ve VR): Vstoupit do učebny, Spustit ve VR, Studijní materiály, Ovládání,
  Nastavení, Ukončit hru a podpis „Vytvořil Vít Kellner“.
- **Jedna uzavřená učebna.** Hráč se nemůže teleportovat ani dojít jinam: učebna má plné stěny, teleport a chůze
  končí uvnitř, v pauze není „Kam jít“ ani praktický úvod.
- **21 rozhovorů** (7 na prostředí, obtížnost B1+ a B2+ po tazích), režimy **Učím se** (přepis a překlad replik)
  a **Zkouška**. Odpovědi: tři možnosti nebo Vlastní slova; vlastní odpověď hodnotí offline
  `OpenAnswerMatcher.gd`.
- **Volný rozhovor s AI** v edici AI přes školní AI server (`server/ai_conversation`, Claude API jen na serveru).
  Řeč studenta se rozpoznává v zařízení a nikam se neposílá.
- **Obsah pro učitele** ve složce `obsah/04-konverzace/` vedle EXE: textové soubory, offline `Editor obsahu.html`
  a `Nahrát do brýlí PICO.bat`. Edice AI v PICO si upravený obsah stáhne i ze školního serveru přes Wi‑Fi.
- **Studijní materiály**: zápisy z angličtiny ze stránky Notionu Angličtina (`data/knowledge/english_notion.json`).
- **Ovládání** v hlavním menu i v pauze: klávesnice a myš, ovladače PICO, ovládání v rozhovoru.

## Edice a balíčky

| Edice | Windows | PICO | Síť |
|---|---|---|---|
| Běžná | `SPSSOL-Academy-Anglictina.exe` | `cz.academy.anglictina` | bez sítě, bez mikrofonu |
| AI | `SPSSOL-Academy-Anglictina-AI.exe` + 5 DLL | `cz.academy.anglictina.ai` | HTTPS na školní server, mikrofon |

Obě edice mají vlastní ID a vlastní uložení (`%APPDATA%\Godot\app_userdata\SPSSOL Academy Anglictina`),
takže s plnou SPŠSOL Academy se nepřepíšou. GitHub Release obsahuje jen edici AI, server a balíček Obsah učitele
(viz [docs/DISTRIBUTION.md](docs/DISTRIBUTION.md)).

## Struktura

| Složka | Obsah |
|---|---|
| `scenes/` | `main_menu/Main.tscn` (start), `world/` (hra, učebna, hráč), `xr/` (PICO) |
| `scripts/core/` | `GameManager.gd` (jen větev `conversation`), nastavení obrazu, `TestWorld.gd` |
| `scripts/progression/` | `SaveManager.gd`, `SaveValidator.gd` (uložení edice `anglictina`, schéma 2) |
| `scripts/ui/` | `UIController.gd` + `*Presentation.gd` (menu, pauza, ovládání, materiály, nastavení) |
| `scripts/world/` | `GameShell.gd` (režimy a vstup), `Datacenter3D.gd` (svět jen s učebnou), povrchy, světlo, zvuk |
| `scripts/english/conversation/` | učebna, rozhovory, panel, postavy, hodnocení odpovědí, čtečka složky učitele |
| `scripts/english/conversation/ai/` | klient školního serveru, řeč v zařízení, synchronizace obsahu |
| `scripts/xr/` | OpenXR, pohyb, VR monitor, klávesnice, výkon PICO |
| `obsah/04-konverzace/` | zdroj rozhovorů pro učitele (jediné místo, kde se obsah píše) |
| `data/english/` | generovaný katalog, manifest hlasů a licence |
| `server/ai_conversation/` | školní AI server (FastAPI, SQLite, Claude API) |
| `tools/` | sestavení, generátory, testy balíčků, vydání |
| `tests/` | testy GDScriptu (`Test-All.ps1`) |

## Vývoj

Godot 4.7.2 je v `C:\Users\vit\Documents\škola\2026-2027\WVA\Godot_v4.7.2-stable_win64.exe\`
(pro testy `Godot_v4.7.2-stable_win64_console.exe`).

```powershell
$godot = 'C:\Users\vit\Documents\škola\2026-2027\WVA\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe'
.\tools\Test-All.ps1 -GodotPath $godot -Quick          # rychlé sady
.\tools\Invoke-HiddenDesktop.ps1 -Command "& .\tools\Test-All.ps1 -GodotPath '$godot'"   # všech 32 sad
python -X utf8 tools/build_conversations.py --check    # obsah učebny
python tools/test_school_ai.py --godot $godot --openssl <openssl.exe z Gitu>   # školní server s hrou a falešným poskytovatelem
```

Obsah rozhovorů se upravuje jen ve složce `obsah/04-konverzace/` (návod `JAK-UPRAVOVAT.txt`) a generuje
příkazem `python -X utf8 tools/build_conversations.py`. Podrobnosti v [docs/KONVERZACE.md](docs/KONVERZACE.md),
AI rozhovor v [docs/AI_ROZHOVOR.md](docs/AI_ROZHOVOR.md), zvuky v [docs/ZVUKY.md](docs/ZVUKY.md).

## Sestavení a vydání

```powershell
python tools/build_windows.py --godot $godot                     # build/SPSSOL-Academy-Anglictina.exe
python tools/build_platforms.py --godot $godot --pico-only       # build/pico4/SPSSOL-Academy-Anglictina-PICO4.apk
python tools/build_ai_exports.py --godot $godot --target both    # test-output/ai-exports (edice AI)
python -X utf8 tools/teacher_package.py --json <záznam>          # balíček Obsah učitele
python -X utf8 tools/make_release.py --teacher-json <záznam> --test-all-log <log>   # releases/1.0.0
```

APK se podepisuje Godot debug klíčem (`%APPDATA%\Godot\keystores\debug.keystore`, certifikát `3449ce02…`).
Klíč do Gitu nepatří. Instalace do PICO jen přes `adb install -r` (odinstalace smaže postup), návod
v [NAVOD_PICO4.md](NAVOD_PICO4.md). Spuštění na Windows v [SPUSTENI-WINDOWS.txt](SPUSTENI-WINDOWS.txt),
školní server v [docs/SKOLNI_AI_SPRAVCE.md](docs/SKOLNI_AI_SPRAVCE.md).

## Licence obsahu

Godot (MIT) v `GODOT-LICENSE.txt`. Hlasy replik (Piper) `data/english/AUDIO_LICENSE.txt`, řeč v zařízení
`data/english/SPEECH_LICENSE.txt` a `ai_runtime/notices/`. Textury CC0 `assets/textures/pbr/CREDITS.md`,
postavy (MakeHuman CC0) `assets/models/characters/CREDITS.md`, nábytek `assets/models/conversation/CREDITS.md`,
ovladače PICO `assets/models/xr/CREDITS.md`.
