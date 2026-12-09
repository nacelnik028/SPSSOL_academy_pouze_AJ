# Publikace teorie v Notionu

Zdroj teorie je v repozitáři (`obsah/04-konverzace/teorie/temata.txt` → `python -X utf8 tools/build_conversations.py`
→ `docs/konverzace/teorie/*.md`). Notion je její publikovaná kopie.

Hlavní stránka: [Angličtina](https://app.notion.com/p/423bceb1e41380b18998eb199afea557)
(ID `423bceb1e41380b18998eb199afea557`). Generovaná část začíná nadpisem „Generováno ze hry, verze obsahu X, datum“
a končí řádkem „Konec generované části“; vše mimo ni patří uživateli nebo učiteli a při aktualizaci se nemění.

| Podstránka | Zdroj v repozitáři | Notion |
|---|---|---|
| A2 — gramatika | `teorie/A2-gramatika.md` | https://app.notion.com/p/424bceb1e41381589c75e95df06f98e7 |
| B1 — gramatika | `teorie/B1-gramatika.md` | https://app.notion.com/p/424bceb1e4138101be5cf0b81e108429 |
| B2 — gramatika | `teorie/B2-gramatika.md` | https://app.notion.com/p/424bceb1e4138118a5ebd7019f4f6ee8 |
| B2+ — pokročilá gramatika (od verze obsahu 2) | `teorie/B2plus-gramatika.md` | https://app.notion.com/p/424bceb1e4138169a924df067ed36dde |
| Komunikační funkce a zdvořilost | `teorie/komunikacni-funkce.md` | https://app.notion.com/p/424bceb1e413812f9e1ed97adb6b8933 |
| Slovní zásoba: Hotel, Letiště, Restaurace | `teorie/slovni-zasoba.md` | https://app.notion.com/p/424bceb1e41381369063ce4ec0431c2d |
| Jak vznikají chybné odpovědi | `teorie/chybne-odpovedi.md` | https://app.notion.com/p/424bceb1e41381a9a3a8c5226e1923ed |
| Hodnocení vlastních odpovědí | `teorie/hodnoceni-vlastnich-odpovedi.md` | https://app.notion.com/p/424bceb1e41381669b02fb81b17881bd |
| Verze obsahu | `teorie/verze-obsahu.md` | https://app.notion.com/p/424bceb1e41381828e7ad85d340867b2 |

**Postup při změně obsahu:** zvýšit `CONTENT_VERSION` a doplnit řádek do `CHANGES` v generátoru, vygenerovat,
v Notionu nejdřív stránku načíst, pak nahradit jen generovanou část hlavní stránky (úvod a tabulku z `teorie/README.md`)
a obsah podstránek (soubory bez prvního nadpisu), nakonec stránku znovu načíst a ověřit verzi a všechna ID témat.

**Historie publikace:** verze obsahu 1 (A2/B1/B2, 8 podstránek) 26. 11. 2026 ráno; verze obsahu 2 (úrovně B1+ a B2+, nová podstránka B2+, všechny podstránky přepsané, hlavní stránka znovu načtená a ověřená) 26. 11. 2026 odpoledne.


26. 11. 2026 byla publikována verze obsahu 3. Hlavní stránka zachovala všech 18 řádků a 9
podstránek. Na každé podstránce se změnilo označení verze, na přehledu verzí přibyl řádek 3.
Ověřeno novým načtením všech deseti stránek.
