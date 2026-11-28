-- THE LEAD POKEMON WALKS BEHIND YOU, the way HeartGold / SoulSilver's does,
-- in Gold, Silver and Crystal.
--
-- WHO: the first party Pokemon that is neither fainted nor an egg (HGSS's
-- GetFirstAliveMonInParty); nobody when every one has fainted.
--
-- WHAT IT LOOKS LIKE: its party menu icon, the same SPRITE_MON_### sheet the
-- cartridge puts on its overworld Pokemon (the Lake of Rage Gyarados):
-- two frames that bob on their own clock, a little faster while it walks,
-- mirrored when it heads right. The sheets come from the player's own ROM
-- import; the mod draws nothing of its own.
--
-- HOW IT MOVES: Yellow's Pikachu's trail (src/world/PikachuFollower.lua),
-- which the engine already calls on every map load, every frame and every
-- seam crossing -- lib/Hooks.lua wraps those calls, so the engine's own
-- integration (carrying it over a connection, rebasing it) works for this
-- follower too. It is sent to the cell the player is vacating the frame the
-- step is committed, walks at the player's step length (half when it fell
-- two cells behind), never blocks the player, and snaps back when it ends up
-- more than six cells away. Hidden on the bike and while surfing.
--
-- A SHINY ONE SPARKLES every few seconds (the partner sees it too).
--
-- IT FINDS THINGS, the way HGSS's does: a friendly one (happiness 100+)
-- sometimes picks something up as you walk -- a "!" over it says so -- and
-- hands it over when you talk to it.  What it finds grows with your badges.
-- The find waits in the save (save.pkmFollowerFind) until you take it.
--
-- IN CO-OP: coop_pos carries `fol` (sheet + pixel position), and the
-- partner's copy draws it behind the partner's avatar (FollowMon.updateRemote).
--
-- Gold / Silver / Crystal by species; Red / Blue by body shape (gen1Sheet);
-- Yellow already has its own Pikachu.

local FollowMon = {}

local INDEX = 987            -- synthetic object index (the partner is 988)
local REMOTE_INDEX = 986
local FAR = 6

-- the MODS panel's switch (main.lua defines the row)
FollowMon.enabled = function() return true end

local function isEgg(mon) return mon.isEgg or mon.egg end

function FollowMon.lead(save)
  for i, mon in ipairs((save and save.party) or {}) do
    if not isEgg(mon) and (tonumber(mon.hp) or 0) > 0 then return mon, i end
  end
  return nil
end

-- RED AND BLUE (nightly.2): Gen 1 has no per-species overworld icons, but
-- its party menu has a two-frame icon per body shape (a bird, a bug, a
-- plant...: data.icons, by dex number, the cartridge's own MonPartySprites
-- art from the import).  That icon becomes an overworld sheet of its own,
-- SPRITE_PKM_ICON_<shape>, registered the first time it is needed -- on the
-- partner's copy too, from the name in coop_pos.  Yellow keeps its own
-- Pikachu and has no other follower.
local ICON_PREFIX = "SPRITE_PKM_ICON_"
local function gen1Sheet(game, name)
  local data = game and game.data
  local sprites = data and data.sprites
  local icons = data and data.icons
  if not (sprites and icons and type(name) == "string") then return nil end
  local key = ICON_PREFIX .. name
  if sprites[key] then return key end
  local path = icons.icons and icons.icons[name]
  if type(path) ~= "string" then return nil end
  sprites[key] = { id = key, image = path, frames = 2, walker = false, monIcon = true,
                   source = "PkMultiplayer (party icon)" }
  return key
end
FollowMon.gen1Sheet = gen1Sheet

local function gen1IconName(game, mon)
  local data = game.data
  local icons = data.icons or {}
  local entry = icons.bySpecies and icons.bySpecies[mon.species]
  if type(entry) == "string" then return entry end
  local def = data.pokemon and data.pokemon[mon.species]
  return def and def.dex and icons.byDex and icons.byDex[def.dex] or nil
end

-- SPRITE_MON_158 for SPECIES_158, if this cartridge has that sheet
local function spriteFor(game, mon)
  local dex = mon and tonumber(tostring(mon.species):match("^SPECIES_(%d+)$"))
  if not dex then
    local GV = package.loaded["src.core.GameVersion"]
    if mon and GV and GV.isGen1 and GV.isGen1() and GV.get() ~= "yellow" then
      return gen1Sheet(game, gen1IconName(game, mon))
    end
    return nil
  end
  local key = ("SPRITE_MON_%03d"):format(dex)
  local sprites = game and game.data and game.data.sprites
  if sprites and sprites[key] then return key end
  return nil
end
FollowMon.spriteFor = spriteFor

local function shouldShow(game, ow)
  if not FollowMon.enabled() then return nil end
  local save = game and game.save
  if not (save and ow and ow.player and ow.map) then return nil end
  if save.onBike or ow.player.surfing then return nil end
  local mon = FollowMon.lead(save)
  return mon and spriteFor(game, mon), mon
end

local function find(ow)
  for i, npc in ipairs((ow and ow.npcs) or {}) do
    if npc.pkmFollower then return npc, i end
  end
  return nil
end
FollowMon.current = function(ow) return (find(ow)) end

local function unlist(ow, flag)
  for _, name in ipairs({ "npcs", "entities" }) do
    local list = ow and ow[name]
    if list then
      for i = #list, 1, -1 do
        if type(list[i]) == "table" and list[i][flag] then table.remove(list, i) end
      end
    end
  end
end

-- SHINY SPARKLE: a four-point star at two corners in turn, for a fifth of a
-- second every SPARKLE_EVERY seconds
FollowMon.SPARKLE_EVERY = 2.5
local SPARKLE_CORNERS = { { 1, 1 }, { 13, 3 }, { 3, 12 }, { 12, 13 } }
local function drawSparkle(x, y, t)
  local phase = t % FollowMon.SPARKLE_EVERY
  if phase > 0.4 then return end
  local c = SPARKLE_CORNERS[(math.floor(t / FollowMon.SPARKLE_EVERY) * 2 + (phase > 0.2 and 1 or 0)) % 4 + 1]
  local sx, sy = x + c[1], y + c[2]
  local g = love.graphics
  g.setColor(1, 1, 0.55, 1)
  g.rectangle("fill", sx, sy - 2, 1, 5)
  g.rectangle("fill", sx - 2, sy, 5, 1)
  g.setColor(1, 1, 1, 1)
  g.rectangle("fill", sx, sy - 1, 1, 3)
  g.rectangle("fill", sx - 1, sy, 3, 1)
end

-- the icon's two frames, mirrored for a right turn: an icon has no facings
local function drawIcon(self, camX, camY)
  local sprite, px, py = self:pose()
  if not sprite then return end
  local t = love.timer and love.timer.getTime() or 0
  local frame = math.floor(t * (self.moving and 8 or 4)) % 2
  sprite:drawFixedFrame(px, py, camX, camY, frame, self.facing == "right")
  local x = math.floor(px - camX)
  local y = math.floor(py - camY) - 4
  if self.pkmShiny then drawSparkle(x, y, t) end
  if self.pkmFound then
    -- the field's own "!" (CoopEmotes: the cartridge's bubble, or the drawn
    -- one when no ROM was imported), hung where the field hangs a trainer's
    local age = t - (self.pkmFoundSince or t)
    pcall(require("src.coop.CoopEmotes").draw, self.pkmGame, "exclaim", x + 8, y + 16, age)
  end
end

local function makeNpc(game, ow, spriteId, x, y, facing, index, name)
  local NPC = require("src.world.NPC")
  local ok, npc = pcall(NPC.new, game.data, ow.map.id, {
    index = index, name = name, sprite = spriteId,
    movement = "STAY", range = "NONE", x = x, y = y,
  })
  if not ok or not npc then return nil end
  npc.passable = true -- never blocks a step (Collision.occupied)
  npc.facing = facing or "down"
  npc.spriteName = spriteId
  npc.draw = drawIcon
  return npc
end

local function list(ow, npc)
  ow.npcs = ow.npcs or {}
  ow.entities = ow.entities or {}
  table.insert(ow.npcs, npc)
  table.insert(ow.entities, npc)
end

-- behind the player when that cell is walkable, else the player's own cell
-- (it trails out on the next step)
local function spawnCell(ow)
  local p = ow.player
  local dx = p.facing == "left" and 1 or p.facing == "right" and -1 or 0
  local dy = p.facing == "up" and 1 or p.facing == "down" and -1 or 0
  local bx, by = p.cellX + dx, p.cellY + dy
  if ow.map:inBounds(bx, by) and ow.map:isWalkableCell(bx, by) then
    return bx, by
  end
  return p.cellX, p.cellY
end

local function spawn(game, ow, spriteId)
  local x, y = spawnCell(ow)
  local npc = makeNpc(game, ow, spriteId, x, y, ow.player.facing, INDEX, "PKM_FOLLOWER")
  if not npc then return nil end
  npc.pkmFollower = true
  list(ow, npc)
  ow.pkmFollowTrail = { x = ow.player.cellX, y = ow.player.cellY }
  return npc
end

-- after PikachuFollower.onMapEntered: a connection crossing hands the live
-- follower back (opts.keepPikachu, via the wrapped `current`); a warp
-- respawns it behind the player
function FollowMon.onMapEntered(game, ow, opts)
  unlist(ow, "pkmFollower")
  local spriteId = shouldShow(game, ow)
  if not spriteId then return end
  local keep = opts and opts.keepPikachu
  if type(keep) == "table" and keep.pkmFollower then
    list(ow, keep)
    return
  end
  spawn(game, ow, spriteId)
end

-- the seam translation crossConnection gave the player
function FollowMon.rebase(ow, dx, dy)
  local npc = find(ow)
  if npc then
    npc.cellX, npc.cellY = npc.cellX + dx, npc.cellY + dy
    npc.px, npc.py = npc.px + dx * 16, npc.py + dy * 16
    if npc.targetX then npc.targetX = npc.targetX + dx end
    if npc.targetY then npc.targetY = npc.targetY + dy end
    if npc.goalX then npc.goalX = npc.goalX + dx end
    if npc.goalY then npc.goalY = npc.goalY + dy end
  end
  local trail = ow.pkmFollowTrail
  if trail then trail.x, trail.y = trail.x + dx, trail.y + dy end
end

-- once a frame, after the engine's npc loop (PikachuFollower.update)
function FollowMon.update(game, ow)
  if not (ow and ow.player and ow.map) then return end
  local spriteId = shouldShow(game, ow)
  local npc = find(ow)
  if not spriteId then
    if npc then unlist(ow, "pkmFollower") end
    return
  end
  if npc and npc.spriteName ~= spriteId then
    -- the lead changed (a swap in the party menu, a faint): new sheet, same spot
    npc.def.sprite = spriteId
    npc.spriteName = spriteId
    pcall(npc.refreshSprite, npc, game.data)
  end
  if not npc then
    npc = spawn(game, ow, spriteId)
    if not npc then return end
  end
  local lead = FollowMon.lead(game.save)
  npc.pkmShiny = FollowMon.isShiny(lead)
  local found = game.save.pkmFollowerFind ~= nil
  if found and not npc.pkmFound then npc.pkmFoundSince = love.timer and love.timer.getTime() or 0 end
  npc.pkmFound, npc.pkmGame = found, game
  local p = ow.player
  local trail = ow.pkmFollowTrail
  if not trail then
    trail = { x = p.cellX, y = p.cellY }
    ow.pkmFollowTrail = trail
  end
  -- queued the frame the player COMMITS a step, so it walks into the cell
  -- being vacated and rests one cell behind (PikachuFollower, #410)
  local destX = p.targetX or p.cellX
  local destY = p.targetY or p.cellY
  if destX ~= trail.x or destY ~= trail.y then
    npc.goalX, npc.goalY = trail.x, trail.y
    trail.x, trail.y = destX, destY
    FollowMon.onStep(game, lead)
  end
  if npc.moving or not npc.goalX then return end
  local gx, gy = npc.goalX, npc.goalY
  if npc.cellX == gx and npc.cellY == gy then
    npc.goalX, npc.goalY = nil, nil
    return
  end
  local far = math.abs(npc.cellX - gx) + math.abs(npc.cellY - gy)
  -- someone standing on the next cell (a townsperson, the player dropped
  -- next to one by a warp or a scene): wait rather than walk into them --
  -- two pictures on one cell take turns on top.  A long wait snaps below.
  if far <= FAR then
    local okC, Collision = pcall(require, "src.world.Collision")
    local nx = npc.cellX + (npc.cellX < gx and 1 or npc.cellX > gx and -1 or 0)
    local ny = npc.cellY + ((npc.cellX == gx) and (npc.cellY < gy and 1 or npc.cellY > gy and -1 or 0) or 0)
    local hit = okC and Collision.occupied and Collision.occupied(ow.entities or {}, nx, ny, npc)
    if hit and hit ~= p and not hit.pkmFollowerRemote and not hit.coopVisitor then return end
  end
  if far > FAR then
    -- a warp, a forced slide, a ledge chain: snap rather than walk through walls
    npc.cellX, npc.cellY = gx, gy
    npc.px, npc.py = gx * 16, gy * 16
    npc.goalX, npc.goalY = nil, nil
    return
  end
  local dir
  if npc.cellX < gx then dir = "right"
  elseif npc.cellX > gx then dir = "left"
  elseif npc.cellY < gy then dir = "down"
  else dir = "up" end
  npc.facing = dir
  npc.targetX = npc.cellX + (dir == "right" and 1 or dir == "left" and -1 or 0)
  npc.targetY = npc.cellY + (dir == "down" and 1 or dir == "up" and -1 or 0)
  local stepLen = p.stepFramesCur or p.stepFrames or 16
  if far > 1 then stepLen = math.max(1, math.floor(stepLen / 2)) end
  npc.stepFrames = stepLen
  npc.moving = true
  npc.progress = 0
  -- this frame's npc loop already ran: burn the step's first frame now, or it
  -- trails a pixel further every tile
  npc:update(ow.map, ow.entities)
end

function FollowMon.isShiny(mon)
  if not mon then return false end
  local ok, Pokemon = pcall(require, "src.pokemon.Pokemon")
  if not (ok and Pokemon.isShiny) then return mon.shiny == true end
  local okS, shiny = pcall(Pokemon.isShiny, mon)
  return okS and shiny == true
end

-- ------------------------------------------------------------ finding

-- Balanced HGSS-inspired follower finds:
--   * probability scales with friendship (1/640 at 100..149, 1/512 at
--     150..199, 1/384 at 200+);
--   * minimum step cooldown after claiming a find (FIND_COOLDOWN_STEPS) so
--     back-to-back finds never happen;
--   * daily cap (FIND_DAILY_MAX per real calendar day) so pacing in town
--     cannot farm infinite money/items;
--   * loot tiers unlock sensibly with badges (no Nuggets at 0 badges).
FollowMon.FIND_ONE_IN = 512
FollowMon.FIND_HAPPINESS = 100
FollowMon.FIND_COOLDOWN_STEPS = 250
FollowMon.FIND_DAILY_MAX = 4

function FollowMon.findOdds(happiness)
  local h = tonumber(happiness) or 70
  if h < FollowMon.FIND_HAPPINESS then return nil end
  if h >= 200 then return math.max(1, math.floor(FollowMon.FIND_ONE_IN * 0.75)) end
  if h >= 150 then return FollowMon.FIND_ONE_IN end
  return math.max(1, math.floor(FollowMon.FIND_ONE_IN * 1.25))
end

local function todayKey()
  local okCM, CM = pcall(require, "src.coop.CoopManager")
  local dateFn = (okCM and CM and CM.realDate) or os.date
  local ok, day = pcall(dateFn, "%Y-%m-%d")
  return (ok and type(day) == "string") and day or "0000-00-00"
end
FollowMon.todayKey = todayKey

function FollowMon.findsToday(save)
  local rec = type(save) == "table" and save.pkmFollowerDay
  if type(rec) == "table" and rec.date == todayKey() then
    return tonumber(rec.count) or 0
  end
  return 0
end

local function noteFindClaimed(save)
  if type(save) ~= "table" then return end
  local today = todayKey()
  local rec = type(save.pkmFollowerDay) == "table" and save.pkmFollowerDay or {}
  if rec.date ~= today then
    rec = { date = today, count = 0 }
  end
  rec.count = (tonumber(rec.count) or 0) + 1
  save.pkmFollowerDay = rec
  save.pkmFollowerCooldown = FollowMon.FIND_COOLDOWN_STEPS
end

-- { item key, weight, badges needed }
FollowMon.FINDS = {
  -- 0 badges: berries and basic early-game supplies (no high-value treasures)
  { "BERRY", 22, 0 }, { "POTION", 16, 0 }, { "PSNCUREBERRY", 9, 0 },
  { "PRZCUREBERRY", 9, 0 }, { "POKE_BALL", 8, 0 }, { "ANTIDOTE", 7, 0 },
  { "PARLYZ_HEAL", 6, 0 }, { "AWAKENING", 6, 0 }, { "REPEL", 5, 0 },
  { "TINYMUSHROOM", 2, 0 },
  -- 3 badges: mid-game upgrades, specialty berries, rare small sellables
  { "SUPER_POTION", 10, 3 }, { "GREAT_BALL", 7, 3 }, { "MINT_BERRY", 6, 3 },
  { "SUPER_REPEL", 4, 3 }, { "ESCAPE_ROPE", 4, 3 }, { "ICE_BERRY", 4, 3 },
  { "BURNT_BERRY", 4, 3 }, { "BITTER_BERRY", 4, 3 }, { "PEARL", 1, 3 },
  { "STARDUST", 1, 3 },
  -- 6 badges: late Johto consumables and rare recovery items
  { "HYPER_POTION", 6, 6 }, { "ULTRA_BALL", 4, 6 }, { "FULL_HEAL", 4, 6 },
  { "GOLD_BERRY", 4, 6 }, { "MAX_REPEL", 2, 6 }, { "ETHER", 1, 6 },
  { "REVIVE", 1, 6 }, { "BIG_MUSHROOM", 1, 6 },
  -- 8+ badges: post-Johto / Kanto rare treasures
  { "MIRACLEBERRY", 2, 8 }, { "NUGGET", 1, 8 }, { "BIG_PEARL", 1, 8 },
  { "STAR_PIECE", 1, 8 },
}

-- item key -> this cartridge's item id (ITEM_018 for POTION in Gold)
local function itemByKey(data, key)
  for id, def in pairs((data and data.items) or {}) do
    if type(def) == "table" and def.key == key then return id end
  end
  return nil
end
FollowMon.itemByKey = itemByKey

local function badgeCount(game)
  local ok, n = pcall(function()
    return require("src.inventory.Badges").count(game.data, game.save)
  end)
  return ok and tonumber(n) or 0
end

function FollowMon.rollFind(game, rand)
  rand = rand or math.random
  local badges = badgeCount(game)
  local pool, total = {}, 0
  for _, f in ipairs(FollowMon.FINDS) do
    if badges >= f[3] and itemByKey(game.data, f[1]) then
      pool[#pool + 1] = f
      total = total + f[2]
    end
  end
  if total <= 0 then return nil end
  local r = rand() * total
  for _, f in ipairs(pool) do
    r = r - f[2]
    if r <= 0 then return f[1] end
  end
  return pool[#pool][1]
end

function FollowMon.onStep(game, lead, rand)
  local save = game and game.save
  if not (save and lead) or save.pkmFollowerFind then return end
  local cd = tonumber(save.pkmFollowerCooldown) or 0
  if cd > 0 then
    save.pkmFollowerCooldown = cd - 1
    return
  end
  if FollowMon.findsToday(save) >= FollowMon.FIND_DAILY_MAX then return end
  local odds = FollowMon.findOdds(lead.happiness)
  if not odds then return end
  rand = rand or math.random
  if rand(odds) ~= 1 then return end
  local key = FollowMon.rollFind(game, rand)
  if key then save.pkmFollowerFind = { key = key } end
end

-- A on it with a find waiting: it hands it over
local function giveFind(game, name)
  local save = game.save
  local find = save.pkmFollowerFind
  local id = find and itemByKey(game.data, find.key)
  if not id then
    save.pkmFollowerFind = nil
    return nil
  end
  local def = game.data.items[id]
  local itemName = (def and def.name) or find.key
  local Strings = require("src.core.Strings")
  local ok, added = pcall(function()
    return require("src.inventory.Bag").add(save, id, 1, game.data)
  end)
  if ok and added ~= false then
    save.pkmFollowerFind = nil
    noteFindClaimed(save)
    pcall(function() require("src.core.Sound").play(game.data, "Item") end)
    return Strings("%s found\n%s!"):format(name, itemName)
  end
  return Strings("%s found\n%s...\fBut the BAG\nis full."):format(name, itemName)
end

-- A on it: it turns to you, cries, and says how it feels (Gen 2 friendship)
function FollowMon.talk(game, ow, npc)
  local mon = FollowMon.lead(game.save)
  if not mon then return false end
  npc:facePlayer(ow.player)
  local def = game.data.pokemon and game.data.pokemon[mon.species]
  local name = mon.nickname or (def and def.name) or "It"
  pcall(function() require("src.core.Sound").playCry(game.data, mon.species) end)
  if game.save.pkmFollowerFind then
    local found = giveFind(game, name)
    if found then
      local TextBox = require("src.coop.CoopI18n").textBox()
      game.stack:push(TextBox.new(game, found))
      return true
    end
  end
  local h = tonumber(mon.happiness) or 70
  local Strings = require("src.core.Strings")
  -- a Gen 2 line is 18 characters and a name up to 10, so the name and at
  -- most seven more share the first line
  local line
  if h >= 200 then line = Strings("%s loves\nbeing with you!")
  elseif h >= 150 then line = Strings("%s is very\nhappy with you!")
  elseif h >= 100 then line = Strings("%s is\nhappily following.")
  elseif h >= 50 then line = Strings("%s is\nfollowing you.")
  else line = Strings("%s keeps\nits distance...") end
  local TextBox = require("src.coop.CoopI18n").textBox()
  game.stack:push(TextBox.new(game, line:format(name)))
  return true
end

-- --------------------------------------------------------------- co-op

-- what coop_pos carries about our follower: nil when there is none to see
function FollowMon.snapshot(ow)
  local npc = find(ow)
  if not npc or npc.hidden then return nil end
  return { s = npc.spriteName, px = npc.px, py = npc.py, f = npc.facing,
           m = npc.moving and true or nil, sh = npc.pkmShiny or nil }
end

FollowMon.remote = nil -- { x, y, mapId } smoothed draw position

function FollowMon.removeRemote(ow)
  unlist(ow, "pkmFollowerRemote")
  FollowMon.remote = nil
end

-- The partner's follower, drawn behind the partner's avatar. `info` is the
-- latest coop_pos `fol`; ox, oy the partner's map offset from ours (nil when
-- they are nowhere we can see). Smoothed toward each snapshot at walking
-- speed, like the avatar (CoopManager.updatePartnerRender).
function FollowMon.updateRemote(game, ow, dt, info, ox, oy)
  local npc
  for _, n in ipairs((ow and ow.npcs) or {}) do
    if n.pkmFollowerRemote then npc = n break end
  end
  -- a Red / Blue partner's shape icon: registered here as well
  if type(info) == "table" and type(info.s) == "string" and info.s:sub(1, #ICON_PREFIX) == ICON_PREFIX then
    gen1Sheet(game, info.s:sub(#ICON_PREFIX + 1))
  end
  if not (ox and type(info) == "table" and type(info.s) == "string"
          and game.data.sprites and game.data.sprites[info.s]) then
    if npc then FollowMon.removeRemote(ow) end
    return
  end
  local tx, ty = (tonumber(info.px) or 0) + ox, (tonumber(info.py) or 0) + oy
  local r = FollowMon.remote
  if not r or r.mapId ~= ow.map.id then r = { x = tx, y = ty } end
  r.mapId = ow.map.id
  local dx, dy = tx - r.x, ty - r.y
  local dist = math.sqrt(dx * dx + dy * dy)
  local moved = 0
  if dist > 48 then
    r.x, r.y = tx, ty
  elseif dist > 0.01 then
    local step = math.min(dist, math.max(60, dist * 9) * (dt or 0.016))
    r.x, r.y = r.x + dx / dist * step, r.y + dy / dist * step
    moved = step
  end
  FollowMon.remote = r
  if npc and npc.mapId ~= ow.map.id then FollowMon.removeRemote(ow); npc = nil end
  if not npc then
    npc = makeNpc(game, ow, info.s, 0, 0, info.f, REMOTE_INDEX, "PKM_FOLLOWER_P2")
    if not npc then return end
    npc.pkmFollowerRemote = true
    npc.coopPartner = true -- CoopManager.removePartnerNpc takes it with the avatar
    npc.mapId = ow.map.id
    -- position is driven only from here
    npc.update = function() end
    list(ow, npc)
    FollowMon.remote = r
  elseif npc.spriteName ~= info.s then
    npc.def.sprite = info.s
    npc.spriteName = info.s
    pcall(npc.refreshSprite, npc, game.data)
  end
  local rx, ry = math.floor(r.x + 0.5), math.floor(r.y + 0.5)
  npc.px, npc.py = rx, ry
  npc.cellX, npc.cellY = math.floor((rx + 8) / 16), math.floor((ry + 8) / 16)
  npc.facing = info.f or "down"
  npc.moving = moved > 0 or info.m == true
  npc.pkmShiny = info.sh == true
end

return FollowMon
