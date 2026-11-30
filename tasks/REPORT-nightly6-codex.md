# Informe — PkMultiplayer 2.0.0-nightly.6

Estado: **PREPARADA Y VERIFICADA LOCALMENTE; NO PUBLICADA**.
Fecha: 2026-11-29. Worktree: `/home/mochix/Downloads/pkm-nightly6/codex`.
Rama: `v2.0/nightly6-codex`. HEAD de partida: `b59e0d8c3151a92bc1b0e426bc077ab4a5492a8d`.
Commit local: hecho en la rama `v2.0/nightly6-codex` (`git status -sb` limpio).
El hash exacto se entrega en el mensaje final de la sesión y se puede leer con
`git log -1 --format=%H`; no se replica aquí porque cualquier enmienda para
escribirlo lo invalidaría.

Publicación: **no ejecutada**. No se hicieron `push`, `tag`, `gh release create/upload`,
`scp` ni overwrite. Los comandos quedan al final, sin ejecutar, a la espera del OK de Mochi.

## 1. Versión y decisiones

- `manifest.json`: `version = 2.0.0-nightly.6` (antes `2.0.0-nightly.5`).
- `game_version = 0.0.0-dev || 0.7.6 || >=0.8.61 <2.0.0`; se conservan las
  excepciones de desarrollo ya existentes. `MIN_ENGINE = "0.8.61"` en `main.lua`.
- Base de parches: `42aa3b81`, etiquetada `v0.8.61` en `~/Downloads/PkMplayer-merge`.
  No hubo que regenerar los parches: pasan tal cual contra esa base.
- README, CHANGELOG y notas de release (`tasks/release-2.0.0-nightly.6.md`, EN + ES)
  describen lo nuevo de nightly.6 e incluyen lo heredado de nightly.4 y nightly.5.
- El zip se construye desde archivos versionados (`tools/pack.py` usa `git ls-files`);
  las notas, el brief, este informe y toda la evidencia quedan fuera por `.modkitignore`.

Evidencia literal de la versión: `tasks/evidence/nightly6/version-final.log`.

## 2. Verificaciones ejecutadas

Todas las salidas citadas son de comandos ejecutados en esta sesión y están guardadas
en `tasks/evidence/nightly6/`.

| Afirmación | Comando | Resultado literal | Estado |
|---|---|---|---|
| Los 133 parches reconstruyen el motor 0.8.61 byte a byte, incluso con cambios aguas arriba | `python3 tools/check_patches.py /home/mochix/Downloads/PkMplayer-merge 42aa3b81 HEAD` | `133/133 functions rebuilt exactly, 133/133 with upstream changed under them` (exit 0) | OK |
| i18n estricto sin huecos | `python3 tools/i18n_check.py --strict` | `0 untranslated, 0 with other pieces, 641 in the catalog` (exit 0) | OK |
| Suite completa sobre la base limpia | `PKM_BASE=/home/mochix/.cache/pkmultiplayer/base-42aa3b81 bash tools/run_tests.sh` | 63 suites, exit 0; `test_coop: 234 ok, 0 FAIL`; `patch_scope.lua: 295 names in 23 patches checked, 0 failures` | OK |
| Dos copias reales ocultas (Xvfb) enlazadas y jugadas | `bash /home/mochix/Downloads/pkm-120/pair.sh ... coop_smoke.lua 7966 gold PkN6_codex_A PkN6_codex_B .../coop7` | host `done: 0 failures`; guest `done: 0 failures`; exit 0 | OK |
| El zip contiene la versión correcta y solo archivos de mod | `unzip -p ... manifest.json`, `unzip -Z1 ... \| grep -E '^(tests/\|tools/\|tasks/\|\\.git/)'` | `PkMultiplayer 2.0.0-nightly.6 0.0.0-dev \|\| 0.7.6 \|\| >=0.8.61 <2.0.0`; `NONE` | OK |
| Paquete reproducible, sin directorios de desarrollo | `python3 tools/pack.py -o ...`, `ls -l`, `sha256sum`, `unzip -l` | 103 archivos, 498043 bytes, hash abajo, timestamps fijos 1980-01-01 | OK |

### Prueba de dos copias (detalle)

- Sin ventanas visibles: `env -u PKM_VISIBLE`, `xvfb-run` dentro de `pair.sh`;
  nunca se usó `DISPLAY=:1`. Audio desactivado con `ALSOFT_DRIVERS=null`.
- Motor: `PKM_BASE=/home/mochix/.cache/pkmultiplayer/base-42aa3b81` (0.8.61).
- Identidades: `PkN6_codex_A` / `PkN6_codex_B`, con la caché ROM de Gold ya
  importada; puerto TCP/UDP 7966.
- Driver: `tests/drivers/coop_smoke.lua` con `POKEPORT_VERSION=gold`.
- En ambas copias: mod cargado, parches sin drift, enlace HOST/JOIN, avatar de la
  pareja en New Bark Town, chat cruzado, menú START con CO-OP ONLINE, caja de
  chat y picker de emotes; el host además llegó al menú de acciones de un doble
  co-op. Salida literal: `tasks/evidence/nightly6/pair-final.log` y
  `tasks/evidence/nightly6/coop7/{coop_smoke.host.out,coop_smoke.guest.out}`;
  capturas en `tasks/evidence/nightly6/coop7/{host,guest}/`.

Intentos previos fallidos, conservados como evidencia y **ya resueltos**: sin caché
Gold las copias intentaban importar y fallaban con `curl: (22) ... 404`
(`coop/`, `coop2/`, `coop3/`); con Red, `coop_smoke.lua` teleporta a `NEW_BARK_TOWN`,
mapa que no existe en Gen 1 (`unknown map`, `coop4/`); `codex_touch_pair.lua` no
soporta el nuevo flujo del menú CO-OP del título (`FAIL host: touch opens co-op menu
from field`, `coop5/`, `coop6/`). Ninguno afecta al build: la ejecución válida es `coop7`.

## 3. Paquete

- Ruta: `/home/mochix/Downloads/pkm-nightly6/dist/PkMultiplayer-2.0.0-nightly.6.zip`
- Tamaño: 498043 bytes; 103 archivos; `sha256`:
  `9ef63fa472811cfdd7f9f1b0ab9edd4eab1018c107609486e908c76a69599993`
- Sin `tests/`, `tools/`, `tasks/` ni `.git` dentro. Salida literal:
  `tasks/evidence/nightly6/zip-final.log`.

## 4. Commit local

Se hizo `git add -A` + `git commit` en `v2.0/nightly6-codex` sin pushear.
`git_commit_exit=0`, 61 archivos en el árbol final; tras añadir los logs de
evidencia a `.modkitignore` se enmendó el commit para dejar el árbol limpio.
Los comandos y sus salidas literales están en `tasks/evidence/nightly6/commit-final.log`
(los hashes cortos que aparecen ahí corresponden a commit intermedios; el definitivo
se entrega en el mensaje final). `git status -sb` final: `## v2.0/nightly6-codex`
(árbol limpio). Reconstruido el zip tras el commit: los mismos 103 archivos y el
mismo SHA-256 (`tasks/evidence/nightly6/zip-repack.log`).

## 5. Publicación pendiente (NO EJECUTADA)

Solo con el OK explícito de Mochi para cada comando:

```bash
cd /home/mochix/Downloads/pkm-nightly6/codex
git push origin v2.0/nightly6-codex:nightly
git tag v2.0.0-nightly.6 && git push origin v2.0.0-nightly.6
gh release create v2.0.0-nightly.6 \
  --title "PkMultiplayer 2.0.0-nightly.6" \
  --notes-file tasks/release-2.0.0-nightly.6.md \
  --prerelease \
  /home/mochix/Downloads/pkm-nightly6/dist/PkMultiplayer-2.0.0-nightly.6.zip
```

Tras publicar, conviene comprobar `gh release view v2.0.0-nightly.6 --json tagName,assets,url`.
La última release publicada hoy sigue siendo `v2.0.0-nightly.5`; esta no existe aún en GitHub.
