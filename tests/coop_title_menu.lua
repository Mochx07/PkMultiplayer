-- ONE CO-OP ROW ON THE TITLE SCREEN (nightly.2, expanded).
--
-- CO-OP sits under NEW GAME and opens a dedicated CO-OP submenu with header
-- "CO-OP" and B returning to the title menu:
--   * with a save: CONTINUE CO-OP, NEW CO-OP GAME, VISIT, REPLAYS, VERSION
--   * without a save: NEW CO-OP GAME, REPLAYS, VERSION
-- Plus CoopNewGame now exposes HOST, HOST ONLINE (when Link Hub is available),
-- JOIN (recent hosts / IP / code), PORT, and STORY SYNC.
package.path = "./?.lua;./?/init.lua;" .. package.path

local T = require("tests.modkit")
local Data = T.fixtures.fresh()
require("src.render.Font").load(Data)
local Strings = require("src.core.Strings")
local GameVersion = require("src.core.GameVersion")
local Hooks = rawget(_G, "__PKMULTIPLAYER").hooks
local CoopNewGame = require("src.coop.CoopNewGame")
local CoopMenu = require("src.coop.CoopMenu")

local function newStack()
  local s = { states = {} }
  function s:push(x) table.insert(self.states, x) end
  function s:pop() return table.remove(self.states) end
  function s:top() return self.states[#self.states] end
  return s
end

local function setup(withSave)
  local game = { data = Data, stack = newStack(), save = {},
                 input = { wasPressed = function() return false end, isDown = function() return false end } }
  local started = {}
  local reopened = 0
  local title = { onContinue = function() started[#started + 1] = "continue" end,
                  onNewGame = function() started[#started + 1] = "new" end,
                  openMenu = function() reopened = reopened + 1 end }
  game.stack:push(title)
  local items = {}
  if withSave then items[#items + 1] = { label = Strings("CONTINUE"), onSelect = function() end } end
  items[#items + 1] = { label = Strings("NEW GAME"), onSelect = function() end }
  items[#items + 1] = { label = Strings("OPTION"), onSelect = function() end }
  items[#items + 1] = { label = Strings("EXIT GAME"), onSelect = function() end }
  return game, title, items, started, function() return reopened end
end

local function labels(items)
  local out = {}
  for i, it in ipairs(items) do out[i] = it.label end
  return table.concat(out, "|")
end

-- the co-op link screen, captured instead of opened
local made = {}
local realNew = CoopNewGame.new
CoopNewGame.new = function(game, cb, mode)
  local s = { coopNewGame = true, mode = mode or "new", cb = cb }
  made[#made + 1] = s
  return s
end

for _, ver in ipairs({ "gold", "red" }) do
  GameVersion.set(ver)
  made = {}
  local game, title, items, started, reopened = setup(true)
  items = Hooks.titleMenuItems(function(_, i) return i end, game, items)
  T.check(labels(items) == table.concat({ Strings("CONTINUE"), Strings("NEW GAME"), "CO-OP",
                                          Strings("OPTION"), Strings("EXIT GAME") }, "|"),
          ver .. ": one CO-OP row, under NEW GAME (" .. labels(items) .. ")")
  local n = 0
  for _, it in ipairs(items) do if tostring(it.label):find("CO%-OP") then n = n + 1 end end
  T.check(n == 1, ver .. ": no CONTINUE CO-OP / NEW CO-OP GAME rows on top title menu")
  items[3].onSelect()
  local sub = game.stack:top()
  T.check(sub and sub.coopTitleChoice and sub.header == "CO-OP", ver .. ": with a save, CO-OP opens submenu with header")
  local subItems = sub and sub.items or {}
  T.check(labels(subItems) == "CONTINUE CO-OP|NEW CO-OP GAME|VISIT|REPLAYS|VERSION",
          ver .. ": submenu lists CONTINUE CO-OP, NEW CO-OP GAME, VISIT, REPLAYS, VERSION (" .. labels(subItems) .. ")")
  sub.onCancel()
  T.check(reopened() == 1, ver .. ": pressing B on CO-OP submenu reopens title menu")
  game.stack:pop()
  subItems[1].onSelect()
  T.check(#made == 1 and made[1].mode == "continue", ver .. ": CONTINUE CO-OP opens link screen to continue")
  made[1].cb()
  T.check(started[1] == "continue", ver .. ": ...and the title screen's own CONTINUE starts the game")
  subItems[2].onSelect()
  T.check(#made == 2 and made[2].mode == "new", ver .. ": NEW CO-OP GAME opens link screen for a new game")
  made[2].cb()
  T.check(started[2] == "new", ver .. ": ...and the title screen's NEW GAME starts it")
  subItems[3].onSelect()
  local visitMenu = game.stack:top()
  T.check(started[3] == "continue" and visitMenu and visitMenu.stage == "joinPick" and visitMenu.visitMode == true,
          ver .. ": VISIT continues save and opens join-as-visitor picker")
  game.stack:pop()
  subItems[4].onSelect()
  local repMenu = game.stack:top()
  T.check(repMenu and repMenu.page == "replays" and repMenu.singleScreen == true,
          ver .. ": REPLAYS opens single-screen replay viewer")
  repMenu:close()
  subItems[5].onSelect()
  local verMenu = game.stack:top()
  T.check(verMenu and verMenu.stage == "diag" and verMenu.singleScreen == true,
          ver .. ": VERSION opens single-screen diagnostics")
  verMenu:close()

  made = {}
  local game2, _, items2 = setup(false)
  items2 = Hooks.titleMenuItems(function(_, i) return i end, game2, items2)
  T.check(labels(items2) == table.concat({ Strings("NEW GAME"), "CO-OP", Strings("OPTION"), Strings("EXIT GAME") }, "|"),
          ver .. ": no save: the row is still under NEW GAME")
  items2[2].onSelect()
  local sub2 = game2.stack:top()
  T.check(sub2 and sub2.coopTitleChoice and labels(sub2.items) == "NEW CO-OP GAME|REPLAYS|VERSION",
          ver .. ": no save: CO-OP still shows NEW CO-OP GAME, REPLAYS, VERSION")
  game2.stack:pop()
  sub2.items[1].onSelect()
  T.check(#made == 1 and made[1].mode == "new", ver .. ": no save: NEW CO-OP GAME launches new co-op lobby")
end

-- a Gen 3 menu is left as it is
GameVersion.set("emerald")
if GameVersion.generation() == 3 then
  local game, _, items = setup(true)
  local before = labels(items)
  items = Hooks.titleMenuItems(function(_, i) return i end, game, items)
  T.check(labels(items) == before, "Gen 3: the title menu is untouched")
end
GameVersion.set("gold")
CoopNewGame.new = realNew

-- CoopNewGame expanded lobby options (roleRows, joinPick, portEntry, hubHost)
do
  local game = { data = Data, stack = newStack(), save = {},
                 input = { wasPressed = function() return false end, isDown = function() return false end } }
  local CoopHub = require("src.coop.CoopHub")
  local realAvail, realHost = CoopHub.available, CoopHub.host
  CoopHub.available = function() return true end
  local hubHosted = 0
  CoopHub.host = function() hubHosted = hubHosted + 1; CoopHub.code = "ABCD-EFGH-JKLM"; return true end

  local lobby = CoopNewGame.new(game, function() end, "continue")
  local rlabels = {}
  for _, r in ipairs(lobby:roleRows()) do rlabels[#rlabels + 1] = r.label end
  local joined = table.concat(rlabels, "|")
  T.check(joined:find("HOST", 1, true) and joined:find("HOST ONLINE", 1, true)
          and joined:find("JOIN", 1, true) and joined:find("PORT 7777", 1, true)
          and joined:find("STORY SYNC", 1, true),
          "CoopNewGame role menu exposes HOST, HOST ONLINE, JOIN, PORT and STORY SYNC (" .. joined .. ")")
  lobby:roleRows()[2].run()
  T.check(hubHosted == 1 and lobby.stage == "hubHost" and lobby.hubHosting == true,
          "HOST ONLINE enters hubHost stage from CoopNewGame")
  lobby:roleRows()[3].run()
  T.check(lobby.stage == "joinPick", "JOIN opens recent-hosts / IP / code picker")
  local jlabels = {}
  for _, r in ipairs(lobby:joinRows()) do jlabels[#jlabels + 1] = r.label end
  local jstr = table.concat(jlabels, "|")
  T.check(jstr:find("TYPE THE IP", 1, true) and jstr:find("TYPE A CODE", 1, true),
          "CoopNewGame joinPick offers TYPE THE IP and TYPE A CODE")
  lobby:roleRows()[4].run()
  T.check(lobby.stage == "portEntry" and #lobby.portEdit == 5, "PORT opens 5-digit port editor")
  lobby:leave()

  CoopHub.available, CoopHub.host = realAvail, realHost
end

T.finish("one CO-OP row on the title screen")
