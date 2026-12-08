<a id="english"></a>

<h1 align="center">PkMultiplayer 2.0</h1>

<p align="center"><b>Two-player online co-op for Gen2Recomped: play through Pokémon Gold, Silver,<br>
Crystal and Red, Blue, Yellow with a friend, in the same world.</b></p>

<p align="center">
  <a href="https://github.com/Mochx07/PkMultiplayer/releases/latest"><img alt="Latest release" src="https://img.shields.io/github/v/release/Mochx07/PkMultiplayer?label=release&color=39ff88"></a>
  <a href="https://github.com/Mochx07/PkMultiplayer/releases"><img alt="Downloads" src="https://img.shields.io/github/downloads/Mochx07/PkMultiplayer/total"></a>
  <a href="https://github.com/UNDERdecoded/Gen2Recomped"><img alt="Gen2Recomped 0.8.62+" src="https://img.shields.io/badge/Gen2Recomped-0.8.62%2B-blue"></a>
  <img alt="Protocol 18" src="https://img.shields.io/badge/protocol-18-2f8f3f">
  <img alt="2 players" src="https://img.shields.io/badge/players-2%20(%2B4%20visitors)-orange">
  <img alt="English and Spanish" src="https://img.shields.io/badge/language-EN%20%7C%20ES-lightgrey">
  <a href="LICENSE"><img alt="MIT license" src="https://img.shields.io/badge/license-MIT-green"></a>
</p>

<p align="center">English · <a href="#espanol">Español</a> · <a href="https://mochx07.github.io/PkMultiplayer/">Website</a> · <a href="https://mochx07.github.io/PkMultiplayer/showcase.html">2.0 Interactive Tour</a></p>

Two players, one Johto — or one Kanto. You see each other walk with your lead Pokémon following
behind you, chat (**T**), talk over voice (**V** / **R**) and emote (**Y**), live the story's
events together, catch wild Pokémon together, trade through the Cable Club and fight trainers
as a **2-vs-2 double battle** in lockstep, with HeartGold/SoulSilver's doubles rules.

**Not an MMO:** it's your own playthrough, with a friend in it. Host directly from inside the
game over the official Link Hub (no VPN needed), over LAN, or over a VPN.

It is a **mod** for the official [Gen2Recomped](https://github.com/UNDERdecoded/Gen2Recomped):
no fork of the game to download, just this zip.

<p align="center">
  <img src="docs/img/coop.gif" alt="MOCHI and DUKEY walk through New Bark Town with followers and emotes, chat live, throw Poké Balls together with the roulette, and fight a 2-vs-2 double battle" width="512">
</p>

| 2-vs-2 double battles | Followers, emotes and partner tag |
|---|---|
| <img src="docs/img/dobles.png" alt="Co-op 2-vs-2 double battle with P1 Cyndaquil, P2 Totodile and DUKEY's move plan" width="360"> | <img src="docs/img/emotes.png" alt="MOCHI and DUKEY in New Bark Town with Totodile and Cyndaquil following and emote bubbles" width="360"> |
| **2-vs-1 wild timed joint catch** | **Synchronized catch roulette** |
| <img src="docs/img/catch-2v1.png" alt="2-vs-1 wild co-op battle with closing aim ring for a joint Poké Ball throw" width="360"> | <img src="docs/img/roulette.png" alt="Synchronized roulette between MOCHI and DUKEY deciding who keeps the caught Pokémon" width="360"> |
| **Co-op menu** | **Live chat** |
| <img src="docs/img/coop-menu-en.png" alt="Co-op menu linked with DUKEY showing ping, chat, emote, ready, warp, partner, Pokédex and rules" width="360"> | <img src="docs/img/chat.png" alt="Live chat box with messages between MOCHI and DUKEY" width="360"> |

### What's new in 2.0

**PkMultiplayer 2.0.0** is the official stable release for **Gen2Recomped 0.8.62+** and introduces
**protocol 18** (both players must be on 2.0.0+; not wire-compatible with 1.6.x protocol 16 or
the 2.0 nightly protocol 17 builds).

- **Protocol 18 and rock-solid reconnections:** mismatched clients receive an immediate clear
  rejection reason without disturbing an active session; transient drops resume cleanly with a
  single `Reconnected with <partner>!` notice instead of repeating banners; title-screen seat
  guards stop strangers from hijacking a paused partner slot; custom **PORT** settings now apply
  to `HOST ONLINE` as well as LAN/VPN; wild co-op RNG stays deterministic on Gen2Recomped 0.8.62.
- **Gen 1 co-op parity (Red, Blue and Yellow):** all 8 Kanto gyms, the Pokémon League and Hall
  of Fame, rival 2-vs-2 battles, catchable legendary bosses (Articuno, Zapdos, Moltres, Mewtwo),
  shared Kanto storyline (S.S. Anne, Pokémon Tower, Rocket Hideout, Silph Co., Safari Zone,
  Snorlax), Kanto's Bike Trial, direct Cable Club linking with your partner, walking followers in
  Red/Blue, and separated 2-vs-2 back sprites.
- **Edition matrix:** Red/Blue with Yellow and Gold/Silver with Crystal share one story through a
  unified receiver filter while keeping edition-exclusive events safely in their own save.
- **Official Link Hub (no VPN needed):** `HOST ONLINE` and `JOIN` by code (up to 24 characters,
  `Ctrl+V` or touch keyboard) connect directly through Gen2Recomped's connection ladder and
  official Link Hub.
- **2-vs-1 wild co-op and timed joint catching:** wild co-op battles face a single wild Pokémon
  at full 1-vs-1 sprite scale; both players throwing a Ball on the same turn triggers a
  shrinking-ring timing bonus (up to x3 catch rate), followed by **WHO KEEPS IT?** and a
  synchronized **ROULETTE!** whenever both players claim the catch.
- **Partner on the Town Map:** your partner's avatar head shows directly on the Gen 1 and Gen 2
  Town Map, even across different editions.
- **Mobile touch and UI polish:** full touch support across menus, invites, VS screens, emotes
  and code entry; on-screen/gamepad **R** push-to-talk; fixed 5-row title lobby spacing, clean
  error footers, responsive partner feed cards, and properly aligned `RECONNECTING...` battle
  overlay.
- **Voice chat:** push-to-talk (**V** / **R**) or open mic, louder the closer you stand on the map.
- **Time Capsule:** Red/Blue/Yellow and Gold/Silver/Crystal can link to chat, emote and trade.
- **More 2.0 features:** partner activity feed (catches, evolutions, eggs), in-battle level-up
  cards, Battle Tower in duo (Crystal), live Bug-Catching Contest and Magikarp Contest, VS
  Best-of-3 / ELO / Replays, Tailscale / Radmin VPN / Hamachi / WireGuard alongside ZeroTier,
  Discord "Ask to Join", visitor presence and **AFK** status, plus solo emotes.

### What makes it different

- **The story, together**: events, world items and badges happen in both saves at once.
- **2-vs-2 doubles against the game's own trainers and leaders**, in lockstep, with
  HeartGold/SoulSilver's doubles rules and your partner's planned move shown on screen.
- **Soul Link** (the two-player Nuzlocke), a **linked Day-Care** and the **Battle Tower in duo** (Crystal).
- **Your lead Pokémon follows you**, HGSS-style, and your partner sees it.
- **Timed joint catching, synchronized roulette and voice chat** built right into the game.
- **English and Spanish**, switchable in the mod's options.

## Installation

1. Install the official [Gen2Recomped](https://github.com/UNDERdecoded/Gen2Recomped) **0.8.62 or later**
   and import your Gold/Silver/Crystal or Red/Blue/Yellow ROM.
2. Download `PkMultiplayer-2.0.0.zip` from
   [Releases](https://github.com/Mochx07/PkMultiplayer/releases/latest).
3. In the launcher, open the **MODS** tab and press **Import mod .zip**, or drop the zip onto the
   window. Make sure the mod is enabled.
4. Start the game. **Both players** need PkMultiplayer **2.0.0** (protocol 18).

The launcher tells you when a new version is out (the mod checks its GitHub releases).

## Connecting

- **Online without VPN (Official Link Hub):** press START -> **CO-OP ONLINE** -> **HOST ONLINE**
  (or use the **CO-OP** row on the title screen) to get a shareable room code. Your partner picks
  **JOIN** -> **TYPE A CODE** and types or pastes it (`Ctrl+V` or mobile keyboard).
- **Same network (LAN):** one player picks **HOST** to get a short code (for example `30AG-0B4`)
  and their LAN IP. The other picks **JOIN** -> **TYPE A CODE** or **TYPE THE IP**.
- **Over a VPN:** both join the same free VPN network — [ZeroTier](https://www.zerotier.com/),
  [Tailscale](https://tailscale.com/), [Radmin VPN](https://www.radmin-vpn.com/), Hamachi or
  WireGuard. The host screen lists every IPv4 address it detects with the VPN's name (**SELECT**
  switches between them) and updates the code to match. The default UDP port is **7777**; change
  it on the **PORT** row (for example, when running two copies on one PC).
- **JOIN** remembers the last three hosts you joined: pick one and you're back in.
- If a connection fails, the lobby shows the full reason and how to fix it (firewall port, mod
  version mismatch, etc.).
- From the title screen, the single **CO-OP** row asks your trainer name first and lets you start
  a **NEW GAME** or **CONTINUE** a co-op save together.

## On a phone (iOS / Android)

| | |
|---|---|
| Touch menus | Menus, title lobby, invites, VS screens, emotes and code entry work directly by touch with no desktop keyboard hints. |
| Chat | START -> CO-OP ONLINE -> **CHAT**; in a double battle, **SELECT**. The phone's keyboard opens, return sends, and **A** reopens the keyboard if dismissed. |
| Emotes & Voice | START -> CO-OP ONLINE -> **EMOTE**; hold **R** for push-to-talk (**PUSH R**) or switch Voice Chat to **OPEN MIC**. |
| VPN IP | Detected automatically when your VPN app is connected. |

## Language

The mod speaks English and Spanish: MODS -> PkMultiplayer -> OPTIONS -> **LANGUAGE / IDIOMA**
(**AUTO** follows the language you translate the game to in the launcher; **ESPANOL** pins Spanish).

## Original emotes (optional)

Out of the box the emotes are bubbles drawn by the mod. For **the cartridge's own**: launcher ->
**MODS** -> on PkMultiplayer press **IMPORT** and pick your Gold, Silver or Crystal ROM. The mod
extracts the 8 bubbles once on your device (restoring the trainers' original "!" too). The mod
ships no ROM data.

## What's included

| | |
|---|---|
| Shared world | your partner walks on your map with their name tag and signal bar above them |
| Walking Pokémon | your first non-fainted Pokémon walks behind you, HGSS-style, in Gold/Silver/Crystal and Red/Blue (Yellow keeps its Pikachu); talk to it with **A**, shiny sparkles, friendship item finds with a **!** bubble. Toggle under OPTIONS -> POKEMON FOLLOWS YOU |
| Chat | **T** key (also in double battles); shows "typing..." only once you type a letter, and moves messages into a clean top-left strip during battle |
| Voice chat | MODS -> PkMultiplayer -> OPTIONS -> **VOICE CHAT**: off, **PUSH V** (hold V, or R on a gamepad/touch) or **OPEN MIC**; **VOICE BY DISTANCE** scales volume by distance on the map (silent on another map, full in a shared battle) |
| Emotes | **Y** key (works solo too) |
| Double battles | 2-vs-2 against trainers and gym leaders in lockstep, with HGSS doubles rules, a doubles-aware foe AI and your partner's selected move shown in the corner |
| Shared story | events, badges, TMs, Mt. Moon fossils and world items sync across saves in both Johto and Kanto; walking into a big event together lets the host lead the scene; **G/S+C STORY** bridges Gold/Silver with Crystal |
| Ready / Not ready | **R** key (or **READY** in the menu): your partner sees **OK** next to your name before a big battle |
| Co-op result & feed | post-battle knockout/EXP summary, corner level-up cards during battle, and live corner cards for your partner's catches, evolutions and hatched eggs |
| Where they are | edge arrow in your partner's version color (pulsing on another map), area name at the top, and your partner's head on the Gen 1 and Gen 2 Town Map |
| Wild 2-vs-1 & joint catch | **TEAM UP WILD**: nearby partner joins against a full-size wild Pokémon; throwing Balls together triggers a timed closing ring (up to x3 rate), then **WHO KEEPS IT?** and a synchronized **ROULETTE!** on ties |
| Watch their battle | **WATCH**: picture-in-picture view of your partner's live battle |
| Visitors | up to 4 extra players join the host's world with **VISIT** (port + 1) to walk, chat and emote while playing their own save |
| Soul Link | **SOUL LINK**: two-player Nuzlocke binding each route's first catch across both saves; **SOUL LINKS** lists every pair |
| Linked Day-Care | **LINK DAYCARE**: your partner's Day-Care Pokémon acts as the second parent in yours; each player receives their own egg |
| Battle Tower | (Crystal) join once and run all seven battles as a co-op duo under the level cap |
| Time Capsule | Red/Blue/Yellow linked with Gold/Silver/Crystal for chat, emotes and Cable Club trades |
| Extras & VS | Cable Club trades, P1 vs P2 with Best-of-3 / ELO / Replays, items for your partner's Pokémon, Bug-Catching Contest, Magikarp Contest, Bike Trial, Mystery Gift, shared Pokédex (**SHARE DEX**), Pokégear calls, shared clock, and Warp to visited towns (10 min cooldown) |
| Discord | "Ask to Join" while hosting, "Co-op with ..." and visitor count in Rich Presence, and **AFK** status after 3 minutes (with Zzz over the avatar) |
| Reconnecting | **AUTO RECONNECT** and the **RECONNECT** menu row restore dropped sessions automatically, replay in-flight messages once, keep battles waiting safely and lock each seat to its own save |

The co-op menu (START -> CO-OP ONLINE while linked), nine rows without scrolling: CHAT, EMOTE,
READY, WARP TO PARTNER, **PARTNER >** (ITEM FOR PARTNER, WATCH, TRADE, BATTLE P1 VS P2, MYSTERY
GIFT), POKéDEX, **RULES >** (STORY SYNC, TEAM UP WILD, SHARE DEX, LINK DAYCARE, PARTNER HEAL,
SOUL LINK, SOUL LINKS, G/S+C STORY), VERSION and DISCONNECT. **VERSION** displays ping, packet
loss, resent messages, reconnections, corrected battle desyncs and both players' versions.

**Move animations** land on the Pokémon actually on screen, in single battles too: instead of the
cartridge aiming at the center of the 56x56 box (leaving hits in mid-air against small Pokémon
like Pidgey or Natu), hits track the sprite's real bounds.

## Known limitations

- Works in **Gen 1 and Gen 2** games. In other games the mod loads but stays idle.
- Without your ROM imported for the mod, emotes use the mod's drawn bubbles (see "Original emotes").
- PkMultiplayer has no 3D of its own. With **DramaticShapes** enabled, co-op works in its 3D
  overworld, while co-op doubles play on the classic 2D battle screen.
- Visitors do not share story progress, battles or items — only the overworld, chat and emotes.
- Voice chat requires a microphone that LÖVE can open (push-to-talk is **V** on keyboard or **R**
  on gamepad/touch; use open mic if no button is handy). Direct LAN/VPN hosting uses IPv4 because
  LÖVE 11.5 bundles ENet 1.3.13 (all listed VPNs provide IPv4, and `HOST ONLINE` works via the
  Link Hub).
- The walking Pokémon uses the cartridge's two-frame party icon and hides while biking or surfing.
- If a future Gen2Recomped update heavily alters a patched function, PkMultiplayer detects the
  mismatch, skips that module safely and reports it in `log.txt`.

## Logs

`coop.log` and `log.txt` live in the game's save folder (Linux: `~/.local/share/Gen2Recomp/`,
Windows: `%APPDATA%\Gen2Recomp\`). If something fails, open an
[issue](https://github.com/Mochx07/PkMultiplayer/issues/new/choose) and attach both players'
`coop.log`.

---

<a id="espanol"></a>

# PkMultiplayer 2.0 en español

<p align="center"><a href="#english">English</a> · Español · <a href="https://mochx07.github.io/PkMultiplayer/#espanol">Web</a> · <a href="https://mochx07.github.io/PkMultiplayer/showcase.html">Presentación 2.0</a></p>

Juega **Pokémon Oro, Plata o Cristal** — y **Rojo, Azul o Amarillo** — con un amigo en el mismo
mundo: se ven caminar con su Pokémon acompañante, chatean (**T**), hablan por voz (**V** / **R**),
mandan emotes (**Y**), viven la historia juntos, capturan en equipo y pelean contra los
entrenadores en **combates dobles 2 contra 2** con reglas de HeartGold/SoulSilver.

**No es un MMO:** es tu partida de siempre, con un amigo dentro. Aloja la sesión desde el propio
juego con el Link Hub oficial (sin VPN), en red local o con VPN.

Es un **mod** para el [Gen2Recomped](https://github.com/UNDERdecoded/Gen2Recomped) oficial. No
hace falta descargar ningún fork del juego, solo este zip.

### Novedades de la 2.0

**PkMultiplayer 2.0.0** es la versión estable oficial para **Gen2Recomped 0.8.62+** y estrena el
**protocolo 18** (los dos jugadores deben usar 2.0.0+; no es compatible con la 1.6.x protocolo 16
ni con las nightlies 2.0 protocolo 17).

- **Protocolo 18 y reconexiones blindadas:** si entra un cliente con otra versión recibe el motivo
  al instante sin tumbar ni ensuciar una sesión activa; al recuperar un microcorte sale un único
  aviso `¡Reconectado con <compañero>!` sin repetir todos los carteles; la pantalla de título
  impide que un tercero ocupe el sitio de tu compañero; el puerto personalizado (**PORT**) se
  respeta también en `HOST ONLINE`; el RNG de salvajes en pareja es 100% determinista en 0.8.62.
- **Paridad de Gen 1 (Rojo, Azul y Amarillo):** los 8 gimnasios de Kanto, la Liga Pokémon y el
  Salón de la Fama en 2 contra 2, rival en 2 contra 2, legendarios capturables como jefes
  (Articuno, Zapdos, Moltres, Mewtwo), historia co-op de Kanto (S.S. Anne, Torre Pokémon, Guarida
  Rocket, Silph S.A., Zona Safari, Snorlax), Contrarreloj en bici, enlace directo en el Club de
  Cable, Pokémon acompañante en Rojo/Azul y espaldas separadas en los dobles.
- **Matriz de ediciones:** Rojo/Azul con Amarillo y Oro/Plata con Cristal comparten historia con
  un filtro unificado al recibir, manteniendo a salvo los eventos exclusivos de cada edición.
- **Link Hub oficial sin VPN:** `HOST ONLINE` y `JOIN` por código (hasta 24 caracteres, `Ctrl+V`
  o teclado táctil) conectan directo por la escalera de red y el Link Hub oficial del juego.
- **Salvajes 2 contra 1 y captura conjunta sincronizada:** los salvajes en pareja son un solo
  Pokémon a escala completa de 1 contra 1; si ambos lanzan Ball en el mismo turno sale un aro de
  puntería (hasta x3 de captura), seguido de **¿QUIÉN SE LO QUEDA?** y una **¡RULETA!**
  sincronizada cuando ambos reclaman la captura.
- **Compañero en el Mapa:** la cabeza de tu compañero aparece en el Mapa de Gen 1 y Gen 2,
  incluso entre ediciones distintas.
- **Soporte táctil en móvil y pulido visual:** toque nativo en menús, invitaciones, pantallas VS,
  emotes y códigos; botón **R** para hablar; corregidos el espaciado de 5 filas en la sala del
  título, los mensajes de error sin pisar bordes, el ancho de tarjetas de actividad y el cuadro
  `RECONECTANDO...` en combate.
- **Chat de voz:** pulsar **V** / **R** o micro abierto, más fuerte cuanto más cerca estén en el mapa.
- **Cápsula del Tiempo:** Rojo/Azul/Amarillo con Oro/Plata/Cristal para chatear, mandar emotes e intercambiar.
- **Más funciones de la 2.0:** actividad del compañero, subidas de nivel en esquina, Torre de
  Batalla en dúo (Cristal), Concurso de bichos y de Magikarp, combates VS al mejor de 3 / ELO /
  repeticiones, Tailscale / Radmin VPN / Hamachi / WireGuard además de ZeroTier, Discord («Pedir
  unirse», visitantes y estado **AFK**) y emotes también en solitario.

### Lo que lo hace distinto

- **La historia, juntos**: eventos, objetos del mundo y medallas ocurren a la vez en ambas partidas.
- **Dobles 2 contra 2 contra los entrenadores y líderes del juego**, sincronizados, con reglas de
  HeartGold/SoulSilver y el movimiento elegido por tu compañero visible en pantalla.
- **Soul Link** (el Nuzlocke de dos), **guardería compartida** y **Torre de Combate en dúo** (Cristal).
- **Tu Pokémon te sigue** como en HGSS, y tu compañero lo ve.
- **Captura en equipo con ruleta sincronizada y chat de voz** integrados.
- **Español e inglés**, a elegir en las opciones del mod.

## Instalación

1. Ten instalado el [Gen2Recomped](https://github.com/UNDERdecoded/Gen2Recomped) oficial
   **0.8.62 o posterior**, con tu ROM de Oro/Plata/Cristal o Rojo/Azul/Amarillo importada.
2. Descarga `PkMultiplayer-2.0.0.zip` desde
   [Releases](https://github.com/Mochx07/PkMultiplayer/releases/latest).
3. En el launcher, abre la pestaña **MODS** y pulsa **Import mod .zip**, o arrastra el zip a la
   ventana. Comprueba que el mod está activado.
4. Abre el juego. Los **dos jugadores** necesitan PkMultiplayer **2.0.0** (protocolo 18).

El launcher te avisa cuando sale una versión nueva (el mod comprueba sus releases de GitHub).

## Cómo conectarse

- **Por internet sin VPN (Link Hub oficial):** pulsa START -> **CO-OP ONLINE** -> **HOST ONLINE**
  (o usa la fila **CO-OP** en el título) para obtener un código de sala. Tu compañero entra en
  **JOIN** -> **TYPE A CODE** y lo escribe o pega (`Ctrl+V` o teclado táctil).
- **Misma red (LAN):** uno elige **HOST** para obtener un código corto (como `30AG-0B4`) y su IP
  local. El otro entra en **JOIN** -> **TYPE A CODE** o **TYPE THE IP**.
- **Con VPN:** únanse a la misma red gratuita en [ZeroTier](https://www.zerotier.com/),
  [Tailscale](https://tailscale.com/), [Radmin VPN](https://www.radmin-vpn.com/), Hamachi o
  WireGuard. La pantalla de anfitrión lista cada IPv4 con el nombre de su VPN (**SELECT** alterna)
  y actualiza el código. El puerto UDP por defecto es **7777** y se cambia en la fila **PORT**.
- **JOIN** recuerda los tres últimos anfitriones a los que te uniste: elige uno y entra directo.
- Si algo falla, la sala explica el motivo completo y cómo resolverlo (puerto UDP en el firewall,
  versión del mod distinta, etc.).
- Desde el título, la fila **CO-OP** pide primero tu nombre y permite iniciar una **NUEVA PARTIDA**
  o **CONTINUAR** juntos.

## En el móvil (iOS / Android)

| | |
|---|---|
| Menús táctiles | Menús, sala del título, invitaciones, pantallas VS, emotes y entrada de códigos funcionan al toque y sin pistas de teclado de PC. |
| Chat | START -> CO-OP ONLINE -> **CHAT**; en combate doble, **SELECT**. El teclado del teléfono se abre solo, retorno envía y **A** lo vuelve a abrir si lo cerraste. |
| Emotes y voz | START -> CO-OP ONLINE -> **EMOTE**; mantén **R** para hablar (**PUSH R**) o activa **OPEN MIC**. |
| IP de VPN | Se detecta sola cuando la app de tu VPN está conectada. |

## Idioma

El mod habla español: MODS -> PkMultiplayer -> OPTIONS -> **LANGUAGE / IDIOMA** (**AUTO** sigue
el idioma del juego en el launcher; **ESPANOL** lo fija). Para ver tildes y ñ en píxeles, instala
también un mod de glifos españoles; sin él, el texto sale sin tildes.

<p align="center"><img src="docs/img/menu-coop.png" alt="Menú co-op en español enlazado con DUKEY" width="360"></p>

## Emotes originales (opcional)

Por defecto los emotes son globos dibujados por el mod. Para usar **los del cartucho**: launcher
-> **MODS** -> en PkMultiplayer pulsa **IMPORT** y elige tu ROM de Oro, Plata o Cristal. El mod
recorta los 8 globos una vez en tu dispositivo (y restaura el "!" original de entrenadores). El
mod no incluye ningún dato del ROM.

## Qué incluye

| | |
|---|---|
| Mundo compartido | ves a tu compañero en tu mapa, con su nombre y barras de señal encima |
| Pokémon que te sigue | tu primer Pokémon no debilitado camina detrás de ti al estilo HGSS en Oro/Plata/Cristal y Rojo/Azul (Amarillo conserva su Pikachu); háblale con **A**, destellos shiny y hallazgos de objetos con **!**. Desactivable en OPTIONS -> POKEMON FOLLOWS YOU |
| Chat | tecla **T** (también durante combates dobles); muestra «escribiendo...» solo al escribir letras y coloca los mensajes en una franja limpia arriba a la izquierda durante combate |
| Chat de voz | MODS -> PkMultiplayer -> OPTIONS -> **VOICE CHAT**: apagado, **PUSH V** (mantener V o R en mando/táctil) u **OPEN MIC**; **VOICE BY DISTANCE** regula el volumen según la distancia en el mapa |
| Emotes | tecla **Y** (también en solitario) |
| Combates dobles | 2 contra 2 contra entrenadores y líderes en lockstep, con reglas HGSS, IA rival de dobles y el ataque elegido por tu compañero visible en esquina |
| Historia compartida | eventos, medallas, MT, fósiles de Mt. Moon y objetos del mundo sincronizados en Johto y Kanto; si entran juntos a una escena, el anfitrión la dirige; **HISTORIA O/P+C** traduce Oro/Plata con Cristal |
| Listo / No listo | tecla **R** (o **READY** en el menú): tu compañero ve **OK** junto a tu nombre antes de un combate grande |
| Resultado y actividad | resumen de K.O. y EXP al terminar cada doble, tarjetas de subida de nivel en combate y avisos en esquina de capturas, evoluciones y huevos de tu compañero |
| Dónde está | flecha en el borde con el color de su versión (latiendo si está en otro mapa), nombre del lugar arriba y cabeza de tu compañero en el Mapa de Gen 1 y Gen 2 |
| Salvajes 2v1 y captura conjunta | **TEAM UP WILD**: tu compañero cercano se une contra un salvaje a tamaño completo; lanzar Balls a la vez abre el aro de puntería (hasta x3), **¿QUIÉN SE LO QUEDA?** y **¡RULETA!** sincronizada en empate |
| Ver su combate | **WATCH**: pantallita en vivo del combate de tu compañero |
| Visitantes | hasta 4 jugadores extra entran con **VISIT** (puerto + 1) para caminar, chatear y mandar emotes jugando su propia partida |
| Soul Link | **SOUL LINK**: Nuzlocke de dos jugadores que enlaza la primera captura de cada ruta entre ambas partidas; **SOUL LINKS** muestra las parejas |
| Guardería unida | **LINK DAYCARE**: el Pokémon en la guardería de tu compañero actúa como segundo padre en la tuya; cada uno recibe su huevo |
| Torre de Combate | (Cristal) únete una vez y completa los siete combates en dúo bajo el límite de nivel |
| Cápsula del Tiempo | Rojo/Azul/Amarillo con Oro/Plata/Cristal para chatear, mandar emotes e intercambiar en el Club de Cable |
| Extras y VS | intercambios, P1 vs P2 con Bo3 / ELO / repeticiones, objetos para Pokémon del compañero, Concurso de Bichos y de Magikarp, Contrarreloj en bici, Regalo Misterioso, Pokédex compartida (**SHARE DEX**), llamadas por Pokégear, reloj compartido y Warp a pueblos visitados (10 min de recarga) |
| Discord | «Pedir unirse» al hospedar, «Co-op con ...» y contador de visitantes en Rich Presence, y estado **AFK** a los 3 minutos (con Zzz sobre el avatar) |
| Reconexión | **AUTO RECONNECT** y la fila **RECONNECT** recuperan cortes automáticamente, entregan mensajes pendientes una sola vez, esperan en combate sin rendirse y bloquean el asiento a la partida original |

Menú co-op (START -> CO-OP ONLINE estando conectado), nueve filas sin scroll: CHAT, EMOTE, READY,
WARP TO PARTNER, **PARTNER >** (ITEM FOR PARTNER, WATCH, TRADE, BATTLE P1 VS P2, MYSTERY GIFT),
POKéDEX, **RULES >** (STORY SYNC, TEAM UP WILD, SHARE DEX, LINK DAYCARE, PARTNER HEAL, SOUL LINK,
SOUL LINKS, G/S+C STORY), VERSION y DISCONNECT. **VERSION** muestra ping, pérdida, reenvíos,
reconexiones, desfases de combate corregidos y las versiones de ambos.

Los **ataques** caen sobre el Pokémon real en pantalla, también en combates individuales, ajustando
el objetivo a los límites del sprite en lugar del centro fijo de la caja de 56x56.

## Limitaciones conocidas

- Solo funciona en juegos de **Gen 1 y Gen 2**. En el resto el mod carga pero no interviene.
- Sin tu ROM importada en el mod, los emotes usan los globos dibujados por el mod (ver «Emotes originales»).
- PkMultiplayer no tiene 3D propio. Con **DramaticShapes** activado, el co-op funciona en su mundo
  3D y los dobles co-op pasan a la pantalla clásica 2D.
- Los visitantes no comparten historia, combates ni objetos: solo mundo, chat y emotes.
- El chat de voz necesita un micrófono que LÖVE pueda abrir (**V** en teclado o **R** en mando/táctil;
  usa micro abierto si no tienes botón). El hospedaje directo LAN/VPN usa IPv4 por ENet 1.3.13 en
  LÖVE 11.5 (todas las VPN listadas dan IPv4 y `HOST ONLINE` usa el Link Hub).
- El Pokémon acompañante usa el icono de dos frames del menú de equipo y se oculta en bici y surfeando.
- Si una futura actualización de Gen2Recomped cambia mucho una función parcheada, el mod lo detecta,
  deja ese módulo sin parchear y avisa en `log.txt`.

## Registro (logs)

`coop.log` y `log.txt` están en la carpeta de guardado del juego (Linux:
`~/.local/share/Gen2Recomp/`, Windows: `%APPDATA%\Gen2Recomp\`). Si algo falla, abre un
[issue](https://github.com/Mochx07/PkMultiplayer/issues/new/choose) y adjunta el `coop.log` de los
dos jugadores.

---

## How it works (for developers)

The co-op needs changes in the middle of over a hundred engine functions. The mod carries **none of
the engine's code**:

- `src/` holds the co-op modules, served to `require` under the names the engine asks for.
- `lib/Hooks.lua` wraps the engine functions that only need co-op code before or after them.
- `lib/patches/*.lua` are **edits**: where each one goes (line number plus FNV-1a hashes of the
  surrounding lines), how many lines it removes, and the co-op's own new lines.
- `lib/Transplant.lua` reads each engine function's source from the player's own copy of the game,
  applies the edits, and compiles the result in an environment resolving locals through upvalues.
  Wrappers from other mods (such as the bundled voxel mod) stay intact.

### Tests

From a Gen2Recomped checkout:

```sh
luajit <mod>/tests/run.lua <mod>/tests/coop_lockstep.lua       # each suite
luajit <mod>/tests/run.lua <mod>/tests/patch_scope.lua         # every name resolves
PKM_EAGER=1 PKM_PRE=<mod>/tests/foreign_wrapper_pre.lua \
  luajit <mod>/tests/run.lua <mod>/tests/foreign_wrapper.lua   # foreign wrappers survive
```

`tools/run_tests.sh` runs all 63 unit suites; `tools/i18n_check.py --strict` verifies complete
Spanish coverage. Headless two-instance integration drivers under `tests/drivers/` (`coop_smoke.lua`,
`net_reconnect_ow.lua`, `codex_touch_pair.lua`, `showcase_200.lua`, and more) exercise full linked
gameplay over 127.0.0.1.

### Regenerating the patches

`tools/gen_patches.py <checkout> <upstream ref> <co-op ref>` rebuilds `lib/patches/` from a tree
with the co-op changes merged into upstream. `tools/check_patches.py` verifies byte-for-byte
reconstruction on both upstream and modified targets.

### gen1recomp

A separate build for the official [gen1recomp](https://github.com/bryanthaboi/gen1recomp) is in
progress, in its own repository and built only on gen1recomp's own mod API.

## License

PkMultiplayer's own files are MIT (see `LICENSE`). Gen2Recomped belongs to its authors and is under
its own license; this mod ships none of its code. No ROM data is included.

The screenshots and the GIF in `docs/img` show Pokémon art, which belongs to Nintendo, Creatures
Inc. and GAME FREAK Inc.: they are not covered by the MIT license. Pokémon is a trademark of
Nintendo, Creatures Inc. and GAME FREAK Inc.

PkMultiplayer is a free, non-commercial fan project. It is not affiliated with or endorsed by
Nintendo, The Pokémon Company, GAME FREAK, Creatures Inc. or the author of Gen2Recomped.
