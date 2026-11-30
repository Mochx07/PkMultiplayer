Tested on Gen2Recomped 0.8.62. If you're on an older version of the game, update it first.
Compatible with 1.6.0–1.6.17 (same protocol 16). No features from the 2.0 nightly are included.

### Changed
• **Ready for Gen2Recomped 0.8.62.** The co-op changes now apply on top of the new version of the game, so its fixes are kept.

### Fixed
• **Eggs stay eggs on the new wire.** With the game's v3 packet format, an egg leading the party could arrive as a normal Pokémon and be sent into a co-op battle. The egg flag now crosses the link as it did in 1.6.17.

### Technical
• Patches regenerated against 0.8.62 (`5c20a129`): 123/123 functions rebuilt exactly, also with upstream changes underneath.
• Every suite passes on 0.8.62, including the Cable Club egg regression and the test where another mod wraps an engine function before co-op does.
• Two real copies of Gold were checked in a hidden co-op smoke test.

--------
## Español

Probado con Gen2Recomped 0.8.62. Si usan una versión anterior del juego, actualícenla primero.
Compatible con 1.6.0–1.6.17 (mismo protocolo 16). No incluye nada de la 2.0 nightly.

### Cambiado
• **Listo para Gen2Recomped 0.8.62.** Los cambios del co-op se aplican ahora sobre la versión nueva del juego, así que se conservan sus arreglos.

### Arreglado
• **Los huevos siguen siendo huevos en el cable nuevo.** Con el formato v3 del juego, un Huevo que abría la salida podía llegar como Pokémon normal y salir a combatir. Ahora la marca cruza el enlace igual que en 1.6.17.

### Técnico
• Parches regenerados contra 0.8.62 (`5c20a129`): 123/123 funciones reconstruidas exactas, también con cambios de upstream debajo.
• Todas las suites pasan sobre 0.8.62, incluidas la de huevos del Cable Club y la de un mod ajeno que envuelve funciones del juego antes que el co-op.
• Dos copias reales de Oro se comprobaron con una prueba de humo co-op oculta.
