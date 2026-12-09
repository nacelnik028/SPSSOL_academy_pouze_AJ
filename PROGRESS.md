# Stav projektu SPŠSOL Academy – Angličtina

## Aktuální stav (9. 12. 2026)

- **Verze 1.0.0.** Samostatná hra jen s učebnou 04 / Konverzace v angličtině, vytvořená z plné SPŠSOL Academy
  2.4.10 (commit `49f8331` repozitáře `nacelnik028/IT_support`). Nový repozitář
  `nacelnik028/SPSSOL_academy_pouze_AJ` s jedním výchozím commitem.
- Edice: běžná (`cz.academy.anglictina`, `SPSSOL-Academy-Anglictina.exe`, bez sítě) a AI
  (`cz.academy.anglictina.ai`, `SPSSOL-Academy-Anglictina-AI.exe` + 5 DLL, školní AI server). Obě mají vlastní
  uložení `SPSSOL Academy Anglictina` a nepřepíšou plnou hru.
- Výsledky sestavení, testů a vydání jsou v [docs/DISTRIBUTION.md](docs/DISTRIBUTION.md).

## Otevřené body

- **Ruční průchod v brýlích PICO 4 Ultra** s ovladači: chůze ke stěnám joystickem, stránky Ovládání a Studijní
  materiály, odpovědi kartami se třemi možnostmi a nová ikona v knihovně aplikací (adb knihovnu neotevře).
  Audity a snímky z brýlí 9. 12. pokryly zbytek (viz níže).
  Instalace jen `adb install -r`; hra má nové ID, takže se nainstaluje vedle plné hry a postup plné hry nepřevezme.
- **Skutečný školní AI server** s klíčem Claude (mikrofon, první placený tah) zůstává neověřený stejně jako
  v plné hře. Wi‑Fi, certifikát v PICO a obsah ze serveru jsou ověřené s falešným poskytovatelem.
- Ruční zkouška webového editoru obsahu v Edge (výběr složky a zápis z `file://`); úpravu a uložení v Edge bez
  okna ověřil 9. 12. audit v brýlích.

## Vznik verze 1.0.0 (8.–9. 12. 2026)

Zadání uživatele: EXE a APK jen s učebnou angličtiny, funkční editor obsahu a volný rozhovor s AI, blbuvzdorné
(žádný teleport ani cesta do jiné místnosti), velké hlavní menu hned po spuštění (i ve VR) jen s angličtinou,
tlačítko Ovládání, v pauze bez „Kam jít“, bez praktického úvodu, Studijní materiály jen z Notionu Angličtina,
podpis „Vytvořil Vít Kellner“. Rozhodnutí: ostatní učebny úplně odstranit z kódu i balíčků (data, modely,
přepečené světlo), nová historie Gitu s jedním commitem, název „SPŠSOL Academy – Angličtina“, verze 1.0.0.

- **Odstraněno:** učebny 01/02 (serverovna, IT trénink), 03 (programování), 05 (počítačové sítě), chodba,
  rozcestník, mise, dílna, praktický úvod, Londýn, Moje znalosti a profil dovedností, jejich testy, data,
  modely, textury, zvuky a nástroje. `GameManager` drží jen větev `conversation` (save
  `{"edition":"anglictina",…}`, schéma 2), `GameModeManager` jen `MAIN` a `ENGLISH`.
- **Učebna uzavřená:** plné stěny místo průchodů (z = 7 a 19, x = −1 a 21), teleport a chůze jen uvnitř,
  start ve vstupu předsíně. `ExportSmoke` hlásí `sealed=true`; nový `tests/room_surfaces_04.gd`
  (otisk kolizí `b34bb4ee…`).
- **Menu:** hlavní menu hned po startu i ve VR, jen angličtina (Vstoupit do učebny / Pokračovat v rozhovoru,
  Vybrat prostředí, Tvoje výsledky, Spustit ve VR, Studijní materiály, Ovládání, Nastavení, Ukončit hru,
  Vytvořil Vít Kellner). Nová stránka **Ovládání** (`ControlsPresentation.gd`: klávesnice a myš, PICO, rozhovor).
  Pauza bez „Kam jít“; `save_and_menu()` vrací výsledek uložení.
- **Oprava VR:** rozbalovací seznamy (`OptionButton`) v nastavení, materiálech a VR nastavení mají
  `ACTION_MODE_BUTTON_RELEASE`, tažení paprskem po panelu tak posouvá stránku a neotevře nabídku.
- **Ikona hry (9. 12., přání uživatele):** dvě bubliny rozhovoru, vepředu „EN“ (tyrkys hry), vzadu „CZ“ (korálová
  učebny 04), místo serverového stojanu plné hry. Všechny soubory kreslí Godot z jednoho zdroje
  `tools/build_app_icon.gd` (`<console exe> --headless --path . --script tools/build_app_icon.gd`): ikona projektu
  `assets/icons/anglictina.svg` (okno a lišta Windows) a ve složce `assets/icons/launcher/` (mimo herní balíčky)
  vrstvy adaptivní ikony Androidu/PICO včetně pozadí a monochromatické vrstvy (dřív výchozí modrá a logo Godotu)
  a `anglictina.ico` (16–256 px, do 24 px jen bublina EN). Soubor EXE měl dosud ikonu Godotu: běžné EXE ji dostane
  přes `tools/windows_identity.py` do kopie šablony (skupina `GODOT_ICON`), EXE edice AI přes `modify_resources`
  Godotu (s ní i název a verzi v Podrobnostech). Obě sestavení ikonu v hotovém EXE kontrolují (`icon_sizes`).
- **Světlo** přepečené jen pro učebnu (`tools/bake_lightmaps.ps1`, 131 kontrol `baked_lighting`). Zvuky
  zredukované na 15 klipů. Exportní předvolby s novými ID, verze 1.0.0, versionCode 1.
- **Nástroje:** názvy balíčků `SPSSOL-Academy-Anglictina-*`, `tools/make_release.py` skládá osm příloh
  GitHub Release, `docs/NAVOD-SKOLNI-AI-SERVER.md` je šablona návodu k serveru.
- **Testy:** Test-All má 32 sad (konverzace, AI klient a synchronizace obsahu, řeč, XR, VR, uložení, povrchy,
  světlo, textury). Upravené pro jedinou učebnu: `xr_modes`, `vr_keyboard`, `vr_menu_overlay`, `vr_teleport`,
  `vr_scroll`, `vr_comfort`, `pico_controllers`, `save_safety`, `save_background`, `display_settings`,
  `atmosphere`, `service_audio`, `feedback_audio`, `package_content`, `render_quality`, `baked_lighting`,
  `pico_vr`, `room_polish`. Školní server `tools/test_school_ai.py` (falešný poskytovatel).
- **Ověření vydání (9. 12.):** výsledky v [docs/DISTRIBUTION.md](docs/DISTRIBUTION.md#vydání-100). Opravy testů
  během ověření: `package_content` běží jen nad hotovými balíčky (`test_pico.py`, `test_windows.py`), ne v Test-All;
  `ai_performance` bez korpusu `test-output/speech-eval` skončí chybou místo zamrznutí; `conversation_world`
  a `xr_modes` čekají na konec skutečného zatmění (0,35 s), když běží s oknem; `test_windows.py` pouští
  `conversation_world` bez okna jako `test_pico.py`. Druhý commit nese jen tyto opravy, dokumentaci a manifesty
  sestavení; balíčky jsou z commitu `ed45b79` a `make_release.py` hlídá, že se v nich nic nezměnilo.
- **Ověření v brýlích PICO 4 Ultra (9. 12.):** obě APK z vydání, řídicí skript
  `test-output/release-1.0.0/pico-audit/run_pico_audit.py` (kroky `backup`, `editor`, `upload`, `content-regular`,
  `content-ai`, `ai-dialogue`, `ai-content`, `vr-walk`, `cleanup`). Editor z balíčku upraví repliku v Edge bez okna,
  `Nahrát do brýlí PICO.bat` ji nahraje do obou edic, audity ověří repliku, hlas za běhu, tři volné rozhovory
  s AI přes Wi‑Fi (falešný poskytovatel), výpadek serveru a obsah ze serveru. Snímky obrazovky brýlí (`adb exec-out
  screencap`, obě oči) dokládají hlavní menu a pauzu ve VR; pauzu otevře `adb shell input keyevent KEYCODE_ESCAPE`.
  Vše bez selhání, uložení všech her v brýlích beze změny. Poznámka: běžné spuštění zapíše uložení hned v menu,
  protože hráč stojí v předsíni 04 (`reconcile_room()` → `enter_english()`); data jsou stejná, mění se `saved_at`.
  Po výměně ikony (`fa726df`) znovu celé sestavení, Test-All 32 z 32, testy balíčků 4 z 4, grafické sady 6 z 6
  a celý audit v brýlích s novými APK (`run_pico_audit.py all`, včetně `vr-walk`), vše bez selhání.
