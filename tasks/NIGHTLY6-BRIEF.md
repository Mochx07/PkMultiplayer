# PkMultiplayer — preparar 2.0.0-nightly.6 (agente Codex)

Trabaja SOLO en este worktree: `/home/mochix/Downloads/pkm-nightly6/codex`, rama `v2.0/nightly6-codex`, creada desde `b59e0d8` (feat: menú CO-OP ampliado, RPC visitante, animaciones de burbujas, rebalanceo de follower finds, parches sync a Gen2Recomped 0.8.61). No toques otros worktrees ni el árbol principal `~/Downloads/PkMultiplayer`.

## Objetivo

Preparar (NO publicar) la release `PkMultiplayer 2.0.0-nightly.6`, continuación de la `v2.0.0-nightly.5` que ya está publicada en GitHub. La última publicada es nightly.5, con parches para Gen2Recomped 0.8.60 (`886aea62`); este worktree ya trae los parches contra 0.8.61 (`42aa3b81`) y funciones nuevas que aún no tienen release.

## Reglas duras

1. **NO** hacer `git push`, `git tag`, `gh release create/upload`, `scp`, ni sobrescribir ninguna release existente. Deja los comandos de publicación escritos en el informe, sin ejecutarlos.
2. **NUNCA** abrir ventanas de juego visibles en la pantalla real de Mochi. `tools/pair.sh` ya las oculta con `xvfb-run` por defecto; NO usar `PKM_VISIBLE=1`, NO usar `DISPLAY=:1`. Usa identidades y puertos nuevos (por ejemplo `PkN6_codex_A` / `PkN6_codex_B`, puerto 7961) para no chocar con las sesiones de los otros agentes.
3. La versión se lee del proyecto y se deriva del número real; no inventes nombres de archivo. Si dos fuentes no coinciden, para y reporta.
4. Todo lo que afirmes debe tener salida literal de un comando ejecutado en esta sesión. Si algo no se puede probar, márcalo NO COMPROBADO.
5. No mezclar cambios ajenos: el árbol de partida está limpio salvo lo que tú cambies. Haz `git status` antes de empezar y al final.

## Trabajo a hacer

1. Verifica el estado real: `git status -sb`, `git log -1`, versión en `manifest.json`, `MIN_ENGINE` en `main.lua`, `base` en `lib/patches/index.lua`. Confirma que `42aa3b81` es `v0.8.61` en `~/Downloads/PkMplayer-merge`.
2. Bump de versión a `2.0.0-nightly.6` allí donde el proyecto lo exige: `manifest.json` (`version` y `game_version` con mínimo `0.8.61`), `main.lua` (`MIN_ENGINE = "0.8.61"`), `README.md`, `CHANGELOG.md` (sección nueva arriba, inglés + español, heredando todo lo de nightly.4 y nightly.5), `tasks/release-2.0.0-nightly.6.md` (notas en inglés y español) y `.modkitignore` (añade el archivo de notas para que no entre en el zip).
3. Comprueba los parches contra la base real: `python3 tools/check_patches.py /home/mochix/Downloads/PkMplayer-merge 42aa3b81 HEAD`. Si falla, repara la causa (regenera con `tools/gen_patches.py` si hace falta) y repite. Registra la salida literal.
4. Ejecuta la suite completa sobre la base limpia: `bash tools/run_tests.sh` (debe usar `base-42aa3b81`) y `python3 tools/i18n_check.py --strict`. Registra el resultado literal y cuenta las suites.
5. Ejecuta al menos una prueba real de dos copias ocultas con `~/Downloads/pkm-120/pair.sh` y un driver existente adecuado a lo nuevo (por ejemplo `tests/drivers/coop_smoke.lua`, `tests/drivers/visit_smoke.lua` o `tests/drivers/six_anim_double.lua`), con `PKM_BASE=$HOME/.cache/pkmultiplayer/base-42aa3b81`, identidades `PkN6_codex_A`/`PkN6_codex_B`, puerto 7961 y salida en `tasks/evidence/nightly6/` (dentro del worktree). Sin `PKM_VISIBLE`.
6. Empaqueta en una carpeta de salida limpia, p. ej. `/home/mochix/Downloads/pkm-nightly6/dist`: `python3 tools/pack.py -o /home/mochix/Downloads/pkm-nightly6/dist/PkMultiplayer-2.0.0-nightly.6.zip`. Verifica `unzip -l`, `ls -l`, `sha256sum`, `unzip -p ... manifest.json` y que no se filtren `tests/`, `tools/`, `tasks/` ni `.git`.
7. Escribe `tasks/REPORT-nightly6-codex.md` con: versión, tabla afirmación | comando | resultado | estado, hash del zip, qué queda pendiente del OK de Mochi y los comandos exactos de publicación SIN EJECUTAR (`git push origin v2.0/nightly6-codex:nightly`, `git tag v2.0.0-nightly.6 && git push origin v2.0.0-nightly.6`, `gh release create ...`). Guarda los logs literales en `tasks/evidence/nightly6/`.
8. Confirma con `git status` y haz `git add` + `git commit` de los cambios en tu rama (incluido el informe y la evidencia; el zip queda fuera del repo). NO pushear.

Si algo falla o no puedes verificarlo, no lo disfraces: detente y reporta el error literal y el estado de cada comprobación.
