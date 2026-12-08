-- Automated two-copy headless capture for PkMultiplayer 2.0.0 showcase assets.
-- Host: MOCHI (Cyndaquil), Guest: DUKEY (Totodile).
-- Captures crisp 480x432 (3x 160x144) screenshots and animation frames for:
--   1. Overworld walk + followers + emotes in New Bark Town (emotes.png + gif_s1_*)
--   2. Live chat box between MOCHI and DUKEY (chat.png + gif_s2_*)
--   3. Linked co-op menu in EN and ES (coop-menu-en.png, menu-coop.png)
--   4. 2-vs-1 wild encounter + shrinking ring + synchronized ROULETTE! (catch-2v1.png, roulette.png + gif_s3_*)
--   5. 2-vs-2 co-op double battle with partner plan + attacks (dobles.png + gif_s4_*)
return function(game)
  local U = dofile("tests/drivers/util.lua")
  local role = os.getenv("PKM_ROLE") or "host"
  local port = tonumber(os.getenv("PKM_PORT") or "7981")
  local DIR = (os.getenv("SHOT_DIR") or "/tmp/pkm-showcase") .. "/" .. role
  local fails = 0
  local function check(ok, msg)
    U.log((ok and "ok   " or "FAIL ") .. role .. ": " .. msg)
    if not ok then fails = fails + 1 end
  end

  -- Exact 3x Game Boy resolution (160x144 * 3 = 480x432), zero letterboxing
  love.window.setMode(480, 432)
  do
    local okP, Pipelines = pcall(require, "src.render.Pipelines")
    if okP then for _, id in ipairs({ "voxel", "tiltshift" }) do pcall(Pipelines.setLevel, id, 0) end end
  end
  -- Vibrant daytime palette regardless of wall-clock hour (GSC DAY = 10..17)
  local realDate = os.date
  os.date = function(fmt, t)
    local r = realDate(fmt, t)
    if fmt == "*t" and type(r) == "table" then r.hour = 12 end
    if fmt == "%H" then return "12" end
    return r
  end
  local OW = require("src.world.OverworldController")
  OW.clockTimeOfDay = function() return "DAY" end

  local Pokemon = require("src.pokemon.Pokemon")
  local CoopManager = require("src.coop.CoopManager")
  local CoopCatch = require("src.coop.CoopCatch")
  local CoopI18n = require("src.coop.CoopI18n")
  CoopI18n.forced = "en"

  local save = U.freshSave(game)
  save.player.name = role == "host" and "MOCHI" or "DUKEY"
  local function species(n)
    local id = ("SPECIES_%03d"):format(n)
    return game.data.pokemon[id] and id or next(game.data.pokemon)
  end
  local team = role == "host" and { 155, 16, 19 } or { 158, 161, 163 }
  for _, n in ipairs(team) do
    table.insert(save.party, Pokemon.new(game.data, species(n), 14))
  end
  local masterId = require("src.follow.FollowMon").itemByKey(game.data, "MASTER_BALL") or "MASTER_BALL"
  local pokeId = require("src.follow.FollowMon").itemByKey(game.data, "POKE_BALL") or "POKE_BALL"
  save.inventory = save.inventory or {}
  save.inventory[masterId] = 5
  save.inventory[pokeId] = 5

  -- Scene 1: New Bark Town daylight walk + followers + emotes in front of Elm's Lab
  U.teleport(game, "NEW_BARK_TOWN", role == "host" and 8 or 5, 6, "down")
  U.wait(10)
  if role == "host" then
    check(CoopManager.host(port), "hosting on " .. port)
  else
    U.wait(45)
    check(CoopManager.join("127.0.0.1", port), "dialling 127.0.0.1:" .. port)
  end

  local linked = false
  for _ = 1, 60 * 30 do
    if CoopManager.isConnected() and CoopManager.partner and CoopManager.partner.name then
      linked = true
      break
    end
    U.wait(1)
  end
  check(linked, "linked with " .. tostring(CoopManager.partner and CoopManager.partner.name))
  if not linked then love.event.quit(1) return end

  -- Wait for partner NPC to appear on screen and status banner to clear
  for _ = 1, 60 * 6 do
    local seen = false
    for _, npc in ipairs(game.overworld.npcs or {}) do
      if npc.coopPartner then seen = true break end
    end
    if seen and not (CoopManager.statusMessage and CoopManager.statusTimer > 0) then break end
    U.wait(1)
  end
  CoopManager.statusMessage, CoopManager.statusTimer = nil, 0
  CoopManager.pendingNotices = {}

  -- Walk horizontally toward each other so followers trail beside each player (never hidden behind emote bubbles!)
  if role == "host" then
    U.hold(game, "left", 16)
    U.shot(game, DIR .. "/gif_s1_01.png")
    U.hold(game, "down", 2)
    U.shot(game, DIR .. "/gif_s1_02.png")
  else
    U.hold(game, "right", 16)
    U.hold(game, "down", 2)
  end
  U.wait(16)

  -- Trade emotes: MOCHI happy, DUKEY heart
  CoopManager.sendEmote(role == "host" and "happy" or "heart")
  U.wait(14)
  if role == "host" then
    CoopManager.statusMessage, CoopManager.statusTimer = nil, 0
    U.shot(game, DIR .. "/emotes.png")
    for k = 3, 6 do
      U.wait(6)
      U.shot(game, DIR .. ("/gif_s1_%02d.png"):format(k))
    end
  else
    U.wait(30)
  end

  -- Scene 2: Live chat between MOCHI and DUKEY (wait until both lines arrive)
  CoopManager.chatLog = {}
  if role == "host" then
    CoopManager.sendChat("HI DUKEY!")
    for _ = 1, 60 * 6 do
      local gotReply = false
      for _, l in ipairs(CoopManager.chatLog or {}) do
        if l.text == "HEY MOCHI!" then gotReply = true break end
      end
      if gotReply then break end
      U.wait(1)
    end
  else
    for _ = 1, 60 * 6 do
      local gotHi = false
      for _, l in ipairs(CoopManager.chatLog or {}) do
        if l.text == "HI DUKEY!" then gotHi = true break end
      end
      if gotHi then break end
      U.wait(1)
    end
    CoopManager.sendChat("HEY MOCHI!")
    U.wait(20)
  end
  if role == "host" then
    CoopManager.showStatus("Linked with DUKEY!", 5)
    CoopManager.openChat(game, game.overworld)
    U.wait(8)
    local top = game.stack:top()
    if top and top.isChatBox then
      CoopManager.partnerTyping = { text = "", at = love.timer.getTime() }
      U.wait(4)
      U.shot(game, DIR .. "/chat.png")
      U.shot(game, DIR .. "/gif_s2_01.png")
      top:onTextInput("READY FOR 2.0?")
      U.wait(6)
      U.shot(game, DIR .. "/gif_s2_02.png")
      CoopManager.partnerTyping = nil
      top:cancel()
    end
    U.wait(8)
    -- Scene 2b: Co-op Menu EN and ES
    CoopManager.statusMessage, CoopManager.statusTimer = nil, 0
    CoopI18n.forced = "en"
    game.stack:push(require("src.coop.CoopMenu").new(game))
    U.wait(10)
    U.shot(game, DIR .. "/coop-menu-en.png")
    CoopI18n.forced = "es"
    U.wait(6)
    U.shot(game, DIR .. "/menu-coop.png")
    CoopI18n.forced = "en"
    U.tap(game, "b")
    U.wait(10)
  else
    U.wait(80)
  end

  -- Sync checkpoint before Scene 3 (2v1 wild catch ring + roulette)
  CoopManager.sendChat("SYNC_S3")
  for _ = 1, 60 * 15 do
    local ok = false
    for _, l in ipairs(CoopManager.chatLog or {}) do
      if l.text == "SYNC_S3" and l.sender ~= save.player.name then ok = true break end
    end
    if ok then break end
    U.wait(1)
  end
  CoopManager.activeChatMessage = nil
  CoopManager.statusMessage, CoopManager.statusTimer = nil, 0

  -- Scene 3: 2-vs-1 Wild battle + shrinking aiming ring + synchronized ROULETTE!
  if role == "host" then
    CoopManager.setRule("wildTogether", true)
    U.wait(25)
    local BattleState = require("src.battle.BattleState")
    local ow = game.overworld
    local battle = BattleState.newWild(game, "SPECIES_016", 4)
    battle.onFinish = function(r) ow:afterBattle(r, battle) end
    ow.pkmRandomEncounter = true
    ow:pushBattle(battle)
    ow.pkmRandomEncounter = nil
  end
  local wildBattle
  for i = 1, 60 * 25 do
    local tp = game.stack:top()
    if tp and tp.coopWild and tp.phase then wildBattle = tp break end
    if role == "guest" and tp and tp.isCoopInvite and i % 20 == 0 then U.tap(game, "a") end
    if tp and tp.isCoopBattleSelect and i % 15 == 0 then U.tap(game, "start") end
    U.wait(1)
  end
  check(wildBattle ~= nil, "wild 2v1 battle started")
  if wildBattle then
    for _ = 1, 200 do
      if wildBattle.phase == "menu" then break end
      U.tap(game, "a") U.wait(4)
    end
    wildBattle:chooseAction({ special = "playerItem", id = masterId, messages = {}, coopBall = "MASTER_BALL" })
    local ring
    for _ = 1, 60 * 20 do
      local tp = game.stack:top()
      if tp and tp.isCoopAim then ring = tp break end
      U.wait(1)
    end
    check(ring ~= nil, "aim ring appeared")
    if ring then
      local rIdx = 0
      while ring.aim.t < CoopCatch.AIM_TIME - 0.03 do
        if role == "host" and rIdx < 6 and ring.aim.t >= (rIdx * 0.19) then
          rIdx = rIdx + 1
          U.shot(game, DIR .. ("/gif_s3_ring_%02d.png"):format(rIdx))
          if rIdx == 3 then U.shot(game, DIR .. "/catch-2v1.png") end
        end
        U.wait(1)
      end
      U.tap(game, "a")
    end
    -- Advance until WHO KEEPS IT? menu appears, then both pick I KEEP IT to trigger ROULETTE!
    local pickedKeep = false
    local rouletteShot = 0
    local capturedWin = false
    for _ = 1, 60 * 35 do
      local tp = game.stack:top()
      if tp and tp.coopKeepMenu and not pickedKeep then
        pickedKeep = true
        U.wait(8)
        if role == "host" then U.shot(game, DIR .. "/gif_s3_keep.png") end
        U.tap(game, "a") -- both pick "I KEEP IT" -> BOTH WANT IT! -> ROULETTE!
      elseif tp and tp.isCoopRoulette then
        if role == "host" and tp.landed and not capturedWin then
          capturedWin = true
          U.shot(game, DIR .. "/gif_s3_roulette_win.png")
          U.shot(game, DIR .. "/roulette.png")
        elseif role == "host" and not tp.landed and rouletteShot < 8 then
          rouletteShot = rouletteShot + 1
          U.shot(game, DIR .. ("/gif_s3_roulette_%02d.png"):format(rouletteShot))
        end
        U.wait(4)
      elseif tp == game.overworld then
        break
      else
        if wildBattle.phase ~= "menu" and wildBattle.phase ~= "waitPartner" then
          U.tap(game, "a")
        end
        U.wait(4)
      end
    end
    check(rouletteShot > 0 or role == "guest", "roulette captured (" .. rouletteShot .. " frames)")
  end

  -- Scene 4: 2-vs-2 Co-op Trainer Double Battle (MOCHI + DUKEY vs Falkner Pidgey & Pidgeotto)
  if role == "host" then
    while game.stack:top() ~= game.overworld do game.stack:pop() end
    U.wait(10)
    local BattleState = require("src.battle.BattleState")
    local CoopBattle = require("src.coop.CoopBattle")
    local battle = BattleState.newTrainer(game, "OPP_LEADER", 1)
    local partnerMons = {}
    for _, n in ipairs({ 158, 161, 163 }) do
      partnerMons[#partnerMons + 1] = Pokemon.new(game.data, species(n), 14)
    end
    local mine = { save.party[1], save.party[2], save.party[3] }
    CoopBattle.initBattle(battle, mine, partnerMons, { name = "DUKEY" }, 4242, nil)
    -- Pre-populate DUKEY's chosen action for Turn 1 so the bottom-left box shows DUKEY's plan!
    battle.coop.partnerActions[1] = { kind = "move", id = "WATER_GUN", slot = 1, target = 1 }
    battle.onFinish = function() end
    game.overworld:pushBattle(battle)
    U.wait(25)
    for _ = 1, 180 do
      if battle.phase == "menu" then break end
      U.tap(game, "a") U.wait(4)
    end
    U.wait(10)
    check(battle.phase == "menu", "2v2 double battle menu ready")
    U.shot(game, DIR .. "/dobles.png")
    U.shot(game, DIR .. "/gif_s4_01.png")
    battle.coop.partnerLost = true
    -- Pick move 1 (TACKLE / EMBER) on left foe
    U.tap(game, "a") U.wait(10)
    U.shot(game, DIR .. "/gif_s4_02.png")
    U.tap(game, "a") U.wait(6)
    U.tap(game, "a")
    for k = 3, 14 do
      U.wait(14)
      U.shot(game, DIR .. ("/gif_s4_%02d.png"):format(k))
      if battle.phase == "messages" then U.tap(game, "a") end
    end
  else
    U.wait(180)
  end

  U.log(("%s done: %d failures"):format(role, fails))
  io.stdout:flush()
  os.exit(fails == 0 and 0 or 1)
end
