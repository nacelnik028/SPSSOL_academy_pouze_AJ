# SPŠSOL Academy – Angličtina · místní sestavení

`tools/build_windows.py` zapíše běžnou edici do `build/SPSSOL-Academy-Anglictina.exe` (vedle ní
`libgodotopenxrvendors.dll`), `tools/build_platforms.py --pico-only` APK do `build/pico4/`.
Edice AI vzniká v `test-output/ai-exports/` (`tools/build_ai_exports.py`). EXE a APK Git nesleduje,
v Gitu jsou jen manifesty `BUILD_INFO.json`, `pico4/BUILD_INFO.json`, `VERIFICATION.json` a `SHA256SUMS`.

[Distribuce a vydání](../docs/DISTRIBUTION.md) · [AI rozhovor](../docs/AI_ROZHOVOR.md)
