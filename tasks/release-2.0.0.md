# PkMultiplayer 2.0.0

**PkMultiplayer 2.0** is the official release of the 2.0 line. It needs
**Gen2Recomped 0.8.62 or later** (patch base: `5c20a129`, `v0.8.62`) and uses
**link protocol 18**: it does not link with `1.6.x` (protocol 16) or with the
2.0 nightlies (protocol 17), and when two copies disagree each one says which
version the other has.

### English

- **Everything from the 2.0 nightlies:** Gen 1 co-op parity (all gyms, League,
  rivals, legends, Kanto story and Bike Trial), the edition matrix (Red/Blue
  with Yellow, Gold/Silver with Crystal), HOST ONLINE through the game's own
  Link Hub (no VPN, no ports), 2-vs-1 wild co-op with timed joint catching and
  the keeper roulette, voice chat, your partner on the Town Map, touch support
  on phones, the Time Capsule, partner feed, Battle Tower in duo, minigames,
  P1 vs P2 formats with best-of-3 and replays, and Discord join and AFK.
- **Gen2Recomped 0.8.62:** patches regenerated and verified byte for byte
  against the engine. Eggs stay eggs on the engine's new v3 Pokemon wire. The
  engine's own per-cartridge wild flee rule no longer runs in a co-op double,
  so both copies keep rolling on the shared die.
- **Link protocol 18:** a connection on another protocol is turned away by
  name before it can touch a live session; the title screen's boot save can no
  longer take the seat a host keeps for its partner; a hello sent again over a
  flapping link replaces the one still waiting instead of piling up.
- **Reconnects:** a link picked back up says "Reconnected" once instead of
  reading the link notices and rules out again; a version mismatch on the
  title screen's lobby shows the real reason; HOST ONLINE uses the PORT you set.
- **Screens:** the lobby's role list and error lines stay inside their boxes,
  touch screens show lobby errors above the buttons, the partner feed and
  contest card follow the real screen width.

### Espanol

**PkMultiplayer 2.0** es la version oficial de la linea 2.0. Necesita
**Gen2Recomped 0.8.62 o posterior** (base de parches: `5c20a129`, `v0.8.62`) y
usa el **protocolo 18**: no enlaza con `1.6.x` (protocolo 16) ni con las
nightly de la 2.0 (protocolo 17), y cuando dos copias no coinciden cada una
dice que version tiene la otra.

- **Todo lo de las nightly de la 2.0:** paridad de Gen 1 (gimnasios, Liga,
  rivales, legendarios, historia de Kanto y Contrarreloj en bici), la matriz de
  ediciones, HOST ONLINE por el Link Hub del propio juego (sin VPN ni puertos),
  salvajes 2 contra 1 con captura conjunta cronometrada y ruleta de quien se lo
  queda, chat de voz, tu companero en el Mapa, tactil en el movil, Capsula del
  Tiempo, actividad del companero, Torre de Combate en duo, minijuegos, modos
  P1 vs P2 con mejor de 3 y repeticiones, y Discord (unirse y ausente).
- **Gen2Recomped 0.8.62:** parches regenerados y verificados byte a byte contra
  el motor. Los huevos siguen siendo huevos en el nuevo cable v3 de Pokemon. La
  regla de huida salvaje por cartucho del motor ya no corre en un doble co-op,
  asi que las dos copias siguen tirando el mismo dado.
- **Protocolo 18:** una conexion con otro protocolo se rechaza por su nombre
  antes de tocar una sesion viva; la partida de arranque del titulo ya no puede
  ocupar el sitio que el anfitrion guarda para su companero; un saludo reenviado
  por un enlace inestable sustituye al que esperaba en vez de acumularse.
- **Reconexiones:** un enlace recuperado dice "Reconectado" una vez en vez de
  repetir avisos y reglas; un desajuste de version en la sala del titulo muestra
  el motivo real; HOST ONLINE usa el PUERTO que elegiste.
- **Pantallas:** la lista de roles y los errores de la sala quedan dentro de sus
  cajas, el tactil muestra los errores de la sala sobre los botones, y la
  actividad del companero sigue el ancho real de la pantalla.
