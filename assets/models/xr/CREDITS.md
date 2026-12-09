# Ovladače PICO 4 Ultra

Oba modely, jejich geometrické popisky, materiály a náhledy vznikly pro SPŠSOL Academy. Fotografie a kresby sloužily jako předloha tvaru a rozmístění. Ve hře jsou vlastní sítě, materiály a jejich snímky.

- PICO ukazuje bílý plášť bez prstence, zalomení úchopu a vnitřní bok obou ovladačů. Poznámka 16 udává přibližně 60 mm výšky a nespecifikuje osu měření. [PICO 4 Ultra](https://www.picoxr.com/global/products/pico4-ultra) · [Bok 1](https://lf16-statics.picovr.com/obj/pico-fe-sg/official-website/static/image/device_4.e17fba5cac.png) · [Bok 2](https://lf16-statics.picovr.com/obj/pico-fe-sg/official-website/static/image/device_5.ba28ba6eec.png)
- Strana 9 příručky ukazuje spoušť, úchop, nabíhající rukojeť, kontrolku, dělení bateriového krytu a poutko. Pozice X/Y, A/B, Menu a Snímek i odlišení barev Domů jsou vidět na fotografii distribuční edice Enterprise. [Příručka PICO](https://p16-platform-static-va.ibyteimg.com/tos-maliva-i-jo6vmmv194-us/pico4-ultra-user-guide-eu.pdf) · [Fotografie ovladačů](https://www.ask-corp.jp/products/images/pico/pico-4-ultra-enterprise_05.jpg)
- Vazby a neutrální souřadnice vycházejí z nativního OpenXR profilu a definice `grip`. [Profil PICO 4 Ultra](https://github.com/Pico-Developer/PICO-Unity-SDK/blob/main/XR/Runtime/Scripts/OpenXRFeatures/Interactions/PICO4UltraControllerProfile.cs) · [Specifikace OpenXR](https://registry.khronos.org/OpenXR/specs/1.1-khr/html/xrspec.html#semantic-path-standard-pose-identifiers)

V neutrálu má každý GLB přibližně **61,2 mm × 56,3 mm × 128,0 mm** v osách X, Y, Z v Godotu. X jde doprava, Y k ploše pod palcem a −Z z dlaně k palci. Šířka, úhel obou ploch a délka v ose úchopu jsou odhady z více pohledů. Výškových 56,3 mm zahrnuje joystick i spoušť a přibližuje se údaji PICO. Přesná orientace výrobcovy měřicí osy a rozměry fyzických ovladačů čekají na přímé přeměření.

Editovatelným zdrojem modelů je [skript Blenderu](../../../tools/build_pico_ultra_controllers.py). Sítě se sestavují v metrech. Levá a pravá varianta mají vlastní vrcholy a popisky. Uzly joysticku, spouště, úchopu a dvou akčních tlačítek mají vlastní pivot. Plášť a pevné části sdílejí jednu síť s povrchem pro každý materiál. Popisky jsou z geometrie.

```powershell
& 'C:/Program Files/Blender Foundation/Blender 5.1/blender.exe' --background --threads 2 --python tools/build_pico_ultra_controllers.py
& $academyGodot --headless --path . --editor --import
& $academyGodot --path . --rendering-method gl_compatibility --script tests/pico_controllers.gd -- --guide-art=res://assets/models/xr
```
