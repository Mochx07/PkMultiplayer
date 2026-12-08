-- The co-op build's engine changes that only run BEFORE or AFTER an engine
-- function, as wrappers rather than copies -- so the engine's own body (and
-- whatever upstream changes in it later) stays the engine's.
--
-- Each entry is applied once, when its engine module is first available
-- (lib/Install.lua).  The comments name the co-op build's own lines they
-- stand for.

local Hooks = {}

local function coopManager()
  local ok, CM = pcall(require, "src.coop.CoopManager")
  if ok then return CM end
  return nil
end

local function ctrlDown(withGui)
  local k = love and love.keyboard
  if not (k and k.isDown) then return false end
  if k.isDown("lctrl") or k.isDown("rctrl") then return true end
  return withGui and (k.isDown("lgui") or k.isDown("rgui")) or false
end

-- the partner is told we are gone (coop_bye), so their copy drops our avatar
-- now instead of after the link times out
local function sayGoodbye()
  local CM = package.loaded["src.coop.CoopManager"]
  if CM and CM.disconnect then
    pcall(function()
      if CM.connected or (CM.isConnected and CM.isConnected()) then CM.disconnect() end
    end)
  end
end
Hooks.sayGoodbye = sayGoodbye

-- engine functions a wrapper below expected and did not find
Hooks.missing = {}

-- t[name] = make(original), if t[name] is a function at all.
--
-- Written down the way lib/Transplant.lua writes its changes down: an undo
-- for the next load (Hooks.record, set by main.lua), and the wrapped function
-- in package.__pkmultiplayer_orig -- so a wrapper an earlier load left here is
-- seen through, and the engine's function is wrapped once, not twice.
local function wrap(t, label, name, make)
  local current = type(t) == "table" and t[name]
  if type(current) ~= "function" then
    Hooks.missing[#Hooks.missing + 1] = label .. "." .. name
    return
  end
  local ORIG = rawget(package, "__pkmultiplayer_orig")
  local BORN = rawget(package, "__pkmultiplayer_born")
  local now = rawget(package, "__pkmultiplayer_load")
  local original = current
  if ORIG and BORN then
    -- only an earlier load's leftovers; this load's co-op copy is wrapped
    for _ = 1, 32 do
      local o = ORIG[original]
      if o == nil or BORN[original] == now then break end
      original = o
    end
  end
  local wrapper = make(original)
  t[name] = wrapper
  if ORIG and BORN then ORIG[wrapper], BORN[wrapper] = original, now end
  if Hooks.record then
    Hooks.record(function()
      if rawget(t, name) == wrapper then rawset(t, name, current) end
    end)
  end
end

-- Strips malformed or truncated UTF-8 sequences so LOVE2D graphics operations
-- never crash on "UTF-8 decoding error: Not enough space" or "Invalid UTF-8".
local function cleanUTF8(str)
  if type(str) ~= "string" or str == "" then return str or "" end
  if not str:find("[\128-\255]") then return str end

  local len = #str
  local i = 1
  local needsClean = false

  while i <= len do
    local b1 = str:byte(i)
    if b1 < 0x80 then
      i = i + 1
    elseif b1 >= 0xC2 and b1 <= 0xDF then
      if i + 1 <= len then
        local b2 = str:byte(i + 1)
        if b2 >= 0x80 and b2 <= 0xBF then
          i = i + 2
        else
          needsClean = true; break
        end
      else
        needsClean = true; break
      end
    elseif b1 >= 0xE0 and b1 <= 0xEF then
      if i + 2 <= len then
        local b2, b3 = str:byte(i + 1), str:byte(i + 2)
        local valid = (b2 >= 0x80 and b2 <= 0xBF) and (b3 >= 0x80 and b3 <= 0xBF)
        if b1 == 0xE0 and b2 < 0xA0 then valid = false end
        if b1 == 0xED and b2 > 0x9F then valid = false end
        if valid then
          i = i + 3
        else
          needsClean = true; break
        end
      else
        needsClean = true; break
      end
    elseif b1 >= 0xF0 and b1 <= 0xF4 then
      if i + 3 <= len then
        local b2, b3, b4 = str:byte(i + 1), str:byte(i + 2), str:byte(i + 3)
        local valid = (b2 >= 0x80 and b2 <= 0xBF) and (b3 >= 0x80 and b3 <= 0xBF) and (b4 >= 0x80 and b4 <= 0xBF)
        if b1 == 0xF0 and b2 < 0x90 then valid = false end
        if b1 == 0xF4 and b2 > 0x8F then valid = false end
        if valid then
          i = i + 4
        else
          needsClean = true; break
        end
      else
        needsClean = true; break
      end
    else
      needsClean = true; break
    end
  end

  if not needsClean then return str end

  local out = {}
  i = 1
  while i <= len do
    local b1 = str:byte(i)
    if b1 < 0x80 then
      out[#out + 1] = str:sub(i, i)
      i = i + 1
    elseif b1 >= 0xC2 and b1 <= 0xDF then
      if i + 1 <= len then
        local b2 = str:byte(i + 1)
        if b2 >= 0x80 and b2 <= 0xBF then
          out[#out + 1] = str:sub(i, i + 1)
          i = i + 2
        else
          i = i + 1
        end
      else
        break
      end
    elseif b1 >= 0xE0 and b1 <= 0xEF then
      if i + 2 <= len then
        local b2, b3 = str:byte(i + 1), str:byte(i + 2)
        local valid = (b2 >= 0x80 and b2 <= 0xBF) and (b3 >= 0x80 and b3 <= 0xBF)
        if b1 == 0xE0 and b2 < 0xA0 then valid = false end
        if b1 == 0xED and b2 > 0x9F then valid = false end
        if valid then
          out[#out + 1] = str:sub(i, i + 2)
          i = i + 3
        else
          i = i + 1
        end
      else
        break
      end
    elseif b1 >= 0xF0 and b1 <= 0xF4 then
      if i + 3 <= len then
        local b2, b3, b4 = str:byte(i + 1), str:byte(i + 2), str:byte(i + 3)
        local valid = (b2 >= 0x80 and b2 <= 0xBF) and (b3 >= 0x80 and b3 <= 0xBF) and (b4 >= 0x80 and b4 <= 0xBF)
        if b1 == 0xF0 and b2 < 0x90 then valid = false end
        if b1 == 0xF4 and b2 > 0x8F then valid = false end
        if valid then
          out[#out + 1] = str:sub(i, i + 3)
          i = i + 4
        else
          i = i + 1
        end
      else
        break
      end
    else
      i = i + 1
    end
  end
  return table.concat(out)
end
Hooks.cleanUTF8 = cleanUTF8

-- module name -> function(module) that installs its wrappers
Hooks.modules = {}

Hooks.modules["src.core.Game"] = function(Game)
  -- LEAVING THE GAME LEAVES THE CO-OP SESSION: QUIT (or a soft reset)
  -- without saving used to keep the link up while you sat on the title
  wrap(Game, "Game", "returnToTitle", function(returnToTitle)
    return function(self, ...)
      sayGoodbye()
      pcall(function() require("src.coop.CoopTouch").exitTouch(self) end)
      return returnToTitle(self, ...)
    end
  end)

  -- the co-op pump: once per frame, under battles and menus too
  wrap(Game, "Game", "update", function(update)
    return function(self, dt, ...)
      local a, b, c = update(self, dt, ...)
      local okCoop, coopErr = pcall(function()
        local CM = require("src.coop.CoopManager")
        if CM and CM.update then CM.update(self.overworld, dt) end
      end)
      if not okCoop and coopErr ~= self._lastCoopErr then
        -- reported once per distinct error: a silent failure here is a
        -- silent desync
        self._lastCoopErr = coopErr
        pcall(function() require("src.coop.CoopLog").error("UPDATE", tostring(coopErr)) end)
      end
      return a, b, c
    end
  end)

  for _, method in ipairs({ "touchpressed", "touchmoved", "touchreleased" }) do
    wrap(Game, "Game", method, function(original)
      return function(self, id, x, y, ...)
        if require("src.coop.CoopTouch").route(self, method, id, x, y) then return end
        return original(self, id, x, y, ...)
      end
    end)
  end

  for _, method in ipairs({ "focus", "visible" }) do
    wrap(Game, "Game", method, function(original)
      return function(self, ...)
        require("src.coop.CoopTouch").reset(self)
        return original(self, ...)
      end
    end)
  end

  -- T: chat (idle overworld, or a co-op double waiting on the partner);
  -- Y: the emote picker (idle overworld).  After the engine's own
  -- delegation to a state that takes keys, as in the co-op build.
  -- a gamepad button counts as being there (AFK, src/coop/CoopDiscord.lua)
  if Game.gamepadpressed then
    wrap(Game, "Game", "gamepadpressed", function(gamepadpressed)
      return function(self, ...)
        pcall(function() require("src.coop.CoopTouch").exitTouch(self) end)
        local CD = package.loaded["src.coop.CoopDiscord"]
        if CD and CD.onInput then pcall(CD.onInput) end
        return gamepadpressed(self, ...)
      end
    end)
  end
  if Game.gamepadaxis then
    wrap(Game, "Game", "gamepadaxis", function(gamepadaxis)
      return function(self, joystick, axis, value, ...)
        if math.abs(tonumber(value) or 0) > 0.5 then
          pcall(function() require("src.coop.CoopTouch").exitTouch(self) end)
        end
        return gamepadaxis(self, joystick, axis, value, ...)
      end
    end)
  end
  wrap(Game, "Game", "keypressed", function(keypressed)
    return function(self, key, ...)
      pcall(function() require("src.coop.CoopTouch").exitTouch(self) end)
      local CD = package.loaded["src.coop.CoopDiscord"]
      if CD and CD.onInput then pcall(CD.onInput) end
      -- the chat open inside a co-op double takes every key but the
      -- engine's own F-keys (src/coop/CoopChatBox.lua)
      local CMo = coopManager()
      local overlay = CMo and CMo.chatOverlay
      if overlay and overlay.game == self and not tostring(key):find("^f%d") then
        overlay:onKeyPressed(key)
        return
      end
      local top = self.stack and self.stack:top()
      local delegated = top and top.onKeyPressed
      if not delegated and key == "t" and not ctrlDown(true) then
        local ow = self.overworld
        local coopBattle = top and top.coopDouble == true and top.chooseAction ~= nil
        if coopBattle or (top == ow and ow and not ow.transitioning
           and not (ow.runner and ow.runner.isRunning and ow.runner:isRunning())
           and not ow.engaging and not ow.inBattle
           and not (ow.scriptMoves and #ow.scriptMoves > 0)) then
          local CM = coopManager()
          if CM and CM.openChat then
            CM.openChat(self, ow)
            return
          end
        end
      end
      -- the number pad's 1-4 during a shared scene: a reaction, the other
      -- screen reads a line too (src/coop/CoopDuo.lua)
      if not delegated then
        local CoopDuo = package.loaded["src.coop.CoopDuo"]
        local okR, reacted = pcall(function() return CoopDuo and CoopDuo.onKey(self, key) end)
        if okR and reacted then return end
      end
      -- the number pad: one emote per key, no picker (src/coop/CoopEmotes.lua)
      if not delegated then
        local okE, CoopEmotes = pcall(require, "src.coop.CoopEmotes")
        local quick = okE and CoopEmotes.quickKey(key)
        local ow = self.overworld
        local CM = quick and coopManager()
        if quick and CM and (CM.connected or CM.chatRoute) and top == ow and ow
           and not ow.transitioning and not ow.engaging and not ow.inBattle
           and not (ow.runner and ow.runner.isRunning and ow.runner:isRunning()) then
          CM.sendEmote(quick)
          return
        end
      end
      if not delegated and key == "y" and not ctrlDown(false) then
        local ow = self.overworld
        if top == ow and ow and not ow.transitioning and not ow.engaging and not ow.inBattle
           and not (ow.runner and ow.runner.isRunning and ow.runner:isRunning()) then
          local okE, CoopEmotes = pcall(require, "src.coop.CoopEmotes")
          if okE and CoopEmotes and CoopEmotes.openPicker(self) then return end
        end
      end
      -- R: READY / NOT READY for the partner to see (idle overworld, linked)
      if not delegated and key == "r" and not ctrlDown(true) then
        local ow = self.overworld
        local CM = coopManager()
        if CM and CM.isConnected and CM.isConnected() and top == ow and ow and not ow.transitioning
           and not ow.engaging and not ow.inBattle
           and not (ow.runner and ow.runner.isRunning and ow.runner:isRunning()) then
          CM.setReady(not CM.localReady)
          return
        end
      end
      return keypressed(self, key, ...)
    end
  end)

  -- ...and the letters typed into it
  wrap(Game, "Game", "textinput", function(textinput)
    return function(self, text, ...)
      pcall(function() require("src.coop.CoopTouch").exitTouch(self) end)
      local CMo = coopManager()
      local overlay = CMo and CMo.chatOverlay
      if overlay and overlay.game == self then
        overlay:onTextInput(text)
        return
      end
      return textinput(self, text, ...)
    end
  end)

  -- co-op: the partner's game saves too (CoopManager.onLocalSaved)
  wrap(Game, "Game", "writeSave", function(writeSave)
    return function(self, ...)
      local result = writeSave(self, ...)
      pcall(function()
        local CM = require("src.coop.CoopManager")
        if CM.onLocalSaved then CM.onLocalSaved(result) end
      end)
      return result
    end
  end)

  -- An early co-op build wrote every hit's remaining HP into mon.stats.hp,
  -- shrinking the maximum for good.  A Gen 1/2 maximum is a pure function of
  -- species, level, DVs and stat exp, so a save carrying a lower one gets it
  -- back.
  wrap(Game, "Game", "restoreSave", function(restoreSave)
    return function(self, loaded, ...)
      local GV = require("src.core.GameVersion")
      if type(loaded) == "table" and (GV.isGen1() or GV.isGen2()) then
        local Stats = require("src.pokemon.Stats")
        for _, mon in ipairs(loaded.party or {}) do
          local def = type(mon) == "table" and mon.species and self.data.pokemon
                      and self.data.pokemon[mon.species]
          if def and mon.stats and mon.level and mon.dvs then
            local ok, calc = pcall(Stats.calc, def, mon.level, mon.dvs, mon.statExp)
            if ok and calc and calc.hp and (mon.stats.hp or 0) < calc.hp then
              mon.stats.hp = calc.hp
            end
          end
        end
      end
      local a, b, c = restoreSave(self, loaded, ...)
      -- the co-op rules this save was last played with
      pcall(function()
        local CM = require("src.coop.CoopManager")
        if CM.loadRules then CM.loadRules(self.save or loaded) end
      end)
      return a, b, c
    end
  end)
end

Hooks.modules["src.core.SaveData"] = function(SaveData)
  -- story state the old co-op sharing left half-copied (src/coop/CoopStory)
  wrap(SaveData, "SaveData", "load", function(load)
    return function(...)
      local data, recovered = load(...)
      if type(data) == "table" then
        pcall(function() require("src.coop.CoopStory").repairSave(data) end)
      end
      return data, recovered
    end
  end)
end

Hooks.modules["src.render.TextBox"] = function(TextBox)
  -- the partner sees a "..." over us while a box is up
  wrap(TextBox, "TextBox", "new", function(new)
    return function(...)
      local self = new(...)
      if type(self) == "table" then
        self.isTextBox = true
        pcall(function()
          local CM = coopManager()
          if CM and CM.setInDialogue then CM.setInDialogue(true) end
        end)
        -- a Red/Blue/Yellow story handler's lines, read along by the partner
        local game, text = ...
        local CoopStory = package.loaded["src.coop.CoopStory"]
        if CoopStory and CoopStory.current and type(text) == "string" then
          pcall(CoopStory.onLuaText, game, text)
        end
      end
      return self
    end
  end)
  -- 1.20 duo: in a shared scene, the page that hands something over names
  -- the one who gets it -- "MOCHI received POTION!", not "MOCHI & DUKEY"
  -- (src/coop/CoopDuo.lua); the partner gets their own box
  wrap(TextBox, "TextBox", "substitute", function(substitute)
    return function(game, text, ...)
      local CoopDuo = package.loaded["src.coop.CoopDuo"]
      if CoopDuo and CoopDuo.substitute then
        local ok, out = pcall(CoopDuo.substitute, substitute, game, text, ...)
        if ok and type(out) == "string" then return out end
      end
      return substitute(game, text, ...)
    end
  end)
end

-- RED / BLUE / YELLOW'S STORY IS LUA: a talk handler is a function, not
-- script rows, so ScriptRunner never told CoopStory about it.  Each one is
-- handed out inside a story context of its own (CoopStory.wrapTalk), and
-- map hooks (Pokemon Tower 6F's Marowak, Silph Co. 11F's Giovanni, Vermilion
-- Dock's S.S. Anne departure) are wrapped the same way.
Hooks.modules["src.script.MapScripts"] = function(MapScripts)
  local liftKeyFixed = setmetatable({}, { __mode = "k" })
  wrap(MapScripts, "MapScripts", "talkScript", function(talkScript)
    return function(mapId, textConst, ...)
      local script = talkScript(mapId, textConst, ...)
      if type(script) ~= "function" then return script end
      -- Yellow's Rocket Hideout B4F grunt drops the Lift Key on defeat; if he
      -- was beaten by trainer sight rather than talk, talking to him afterwards
      -- still reveals the key ball so the elevator is never soft-locked.
      if mapId == "ROCKET_HIDEOUT_B4F" and textConst == "TEXT_ROCKETHIDEOUTB4F_ROCKET" then
        local raw = script
        local fixed = liftKeyFixed[raw]
        if not fixed then
          fixed = function(game, ow, npc, done, ...)
            if ow and ow.trainerDefeated and ow:trainerDefeated(npc)
               and game and game.save and game.save.flags
               and not game.save.flags.EVENT_ROCKET_DROPPED_LIFT_KEY then
              game.save.flags.EVENT_ROCKET_DROPPED_LIFT_KEY = true
              local okC, Commands = pcall(require, "src.script.Commands")
              if okC and Commands and Commands.show_object then
                Commands.show_object({ game = game, save = game.save, overworld = ow },
                  "ROCKET_HIDEOUT_B4F", "ROCKETHIDEOUTB4F_LIFT_KEY")
              end
            end
            return raw(game, ow, npc, done, ...)
          end
          liftKeyFixed[raw] = fixed
        end
        script = fixed
      end
      local ok, CoopStory = pcall(require, "src.coop.CoopStory")
      if not (ok and CoopStory.wrapTalk) then return script end
      return CoopStory.wrapTalk(script)
    end
  end)
  wrap(MapScripts, "MapScripts", "get", function(get)
    return function(mapId, ...)
      local hooks = get(mapId, ...)
      if type(hooks) ~= "table" then return hooks end
      local ok, CoopStory = pcall(require, "src.coop.CoopStory")
      if not (ok and CoopStory.wrapMapHooks) then return hooks end
      return CoopStory.wrapMapHooks(mapId, hooks)
    end
  end)
end

-- Mod screens provide their own targets; the engine pad must not cover them.
Hooks.modules["src.core.TouchControls"] = function(controls)
  wrap(controls, "TouchControls", "draw", function(draw)
    return function(self, ...)
      local game = package.loaded["src.core.Game"]
      local top = game and game.stack and game.stack:top()
      local CM = coopManager()
      if (top and top.touchKind) or (CM and CM.chatOverlay) then return end
      return draw(self, ...)
    end
  end)
end

Hooks.modules["src.ui.Menu"] = function(Menu)
  -- opts.header: a one-line title in its own box over the menu ("VS
  -- FALKNER"); Menu:draw (lib/patches/Menu.lua) draws it
  wrap(Menu, "Menu", "new", function(new)
    return function(game, items, opts, ...)
      if type(items) == "table" then
        for _, it in ipairs(items) do
          if type(it) == "table" and type(it.label) == "string" then
            it.label = cleanUTF8(it.label)
          end
        end
      end
      if type(opts) == "table" and type(opts.header) == "string" then
        opts.header = cleanUTF8(opts.header)
      end
      local self = new(game, items, opts, ...)
      if type(self) == "table" and type(opts) == "table" then self.header = opts.header end
      local top = game and game.stack and game.stack:top()
      if top and top.touchKind == "text" then require("src.coop.CoopTouch").attach(self, "list") end
      for _, item in ipairs(items or {}) do
        if item.coopTouch then require("src.coop.CoopTouch").attach(self, "list") break end
      end
      return self
    end
  end)
end

-- UTF-8 sanitization for font drawing and glyph splitting so orphan lead bytes
-- or malformed sequences never reach the graphics decoder
Hooks.modules["src.render.Font"] = function(Font)
  wrap(Font, "Font", "draw", function(origDraw)
    return function(text, x, y, ...)
      if type(text) == "string" then text = cleanUTF8(text) end
      return origDraw(text, x, y, ...)
    end
  end)
  -- ¿ AND ¡ ARE ? AND ! TURNED OVER.  The Game Boy fonts have neither, so
  -- "¿QUÉ TAL?" lost its first mark and every Spanish line of the mod that
  -- opens with one ("¡%s te espera!") lost it too.  Where the charmap has no
  -- glyph for them they take a code of their own, drawn as the font's own ?
  -- or ! rotated half a turn in the same cell, and measured as that glyph.
  -- Gen 1's font also has no "&" in its charmap (Gen 2's does), so "MOCHI &
  -- DUKEY" drew a blank space; give "&" an 8x8 pixel glyph when missing.
  local INVERTED = { ["\194\161"] = { code = -0x7FA1, mark = "!" },   -- ¡
                     ["\194\191"] = { code = -0x7FBF, mark = "?" } }  -- ¿
  local INVERTED_CODE = {}
  for _, v in pairs(INVERTED) do INVERTED_CODE[v.code] = v.mark end
  local AMP_CODE = -0x7F26
  local AMP_PIXELS = {
    { 2, 0, 2, 1 }, { 1, 1, 1, 2 }, { 4, 1, 1, 2 }, { 2, 3, 2, 1 },
    { 1, 4, 1, 1 }, { 4, 4, 1, 1 }, { 6, 4, 1, 1 },
    { 0, 5, 1, 1 }, { 5, 5, 1, 1 },
    { 1, 6, 4, 1 }, { 6, 6, 1, 1 },
  }
  local plainSplit
  local function markCode(code)
    local mark = INVERTED_CODE[code]
    local spans = mark and plainSplit and plainSplit(mark)
    return spans and spans[1] and spans[1].code or nil
  end
  wrap(Font, "Font", "split", function(origSplit)
    plainSplit = origSplit
    return function(text, ...)
      if type(text) == "string" then text = cleanUTF8(text) end
      local spans = origSplit(text, ...)
      if type(text) == "string" and type(spans) == "table" then
        if text:find("\194[\161\191]") then
          for _, span in ipairs(spans) do
            local inv = span.code == nil and INVERTED[text:sub(span.from, span.to)]
            if inv and markCode(inv.code) then span.code = inv.code end
          end
        end
        if text:find("&", 1, true) then
          for _, span in ipairs(spans) do
            if span.code == nil and text:sub(span.from, span.to) == "&" then
              span.code = AMP_CODE
            end
          end
        end
      end
      return spans
    end
  end)
  wrap(Font, "Font", "drawCode", function(origDrawCode)
    return function(code, x, y, ...)
      if code == AMP_CODE then
        for _, p in ipairs(AMP_PIXELS) do
          love.graphics.rectangle("fill", x + p[1], y + p[2], p[3], p[4])
        end
        return
      end
      local plain = INVERTED_CODE[code] and markCode(code)
      if not plain then return origDrawCode(code, x, y, ...) end
      local w = Font.advanceOf(plain)
      local h = (Font.glyphHeight and Font.glyphHeight()) or 8
      love.graphics.push()
      love.graphics.translate(x + w, y + h)
      love.graphics.scale(-1, -1)
      origDrawCode(plain, 0, 0, ...)
      love.graphics.pop()
    end
  end)
  wrap(Font, "Font", "advanceOf", function(origAdvanceOf)
    return function(code, ...)
      if code == AMP_CODE then return 8 end
      local plain = INVERTED_CODE[code] and markCode(code)
      return origAdvanceOf(plain or code, ...)
    end
  end)
  wrap(Font, "Font", "encode", function(origEncode)
    return function(text, ...)
      if type(text) == "string" then text = cleanUTF8(text) end
      return origEncode(text, ...)
    end
  end)
  wrap(Font, "Font", "width", function(origWidth)
    return function(text, ...)
      if type(text) == "string" then text = cleanUTF8(text) end
      return origWidth(text, ...)
    end
  end)
  wrap(Font, "Font", "fit", function(origFit)
    return function(text, ...)
      if type(text) == "string" then text = cleanUTF8(text) end
      return origFit(text, ...)
    end
  end)
end

-- Fallback protections for UnicodeFont against invalid UTF-8 sequences
Hooks.modules["src.translation.UnicodeFont"] = function(UnicodeFont)
  wrap(UnicodeFont, "UnicodeFont", "draw", function(origDraw)
    return function(code, x, y, height)
      local ok = pcall(origDraw, code, x, y, height)
      if not ok then
        pcall(function()
          local font = UnicodeFont.font and UnicodeFont.font(height)
          if font and love and love.graphics then
            local old = love.graphics.getFont()
            love.graphics.setFont(font)
            love.graphics.print("?", x, y)
            love.graphics.setFont(old)
          end
        end)
      end
    end
  end)
  wrap(UnicodeFont, "UnicodeFont", "width", function(origWidth)
    return function(code, height)
      local ok, res = pcall(origWidth, code, height)
      if ok and res then return res end
      local font = UnicodeFont.font and UnicodeFont.font(height)
      if font then
        local okW, w = pcall(function() return font:getWidth("?") end)
        if okW and w then return math.max(1, w) end
      end
      return height or 8
    end
  end)
  wrap(UnicodeFont, "UnicodeFont", "code", function(origCode)
    return function(char)
      if type(char) == "string" and char ~= "" then
        local cleaned = cleanUTF8(char)
        if cleaned ~= char or cleaned == "" then char = "?" end
      end
      return origCode(char)
    end
  end)
end

-- A SPREAD MOVE IS ONE ANIMATION.  1.6.0 replayed it on every target in a
-- Gen 1/2 co-op double (their animations are drawn for one target), and a
-- SURF or an EARTHQUAKE -- both foes and your own partner -- then played three
-- times for one attack.  The engine's rule stands: it plays once, on the
-- first target, and every other target still blinks and sounds the hit
-- (EffectRegistry's hit row).

Hooks.modules["src.battle.BattleState"] = function(BattleState)
  -- a rod's bite is marked on the battle it makes (opts.hooked is not kept),
  -- so the Magikarp contest knows a fish from any other wild battle
  wrap(BattleState, "BattleState", "newWild", function(newWild)
    return function(game, species, level, opts, ...)
      local battle = newWild(game, species, level, opts, ...)
      if type(battle) == "table" and type(opts) == "table" and opts.hooked then battle.pkmHooked = true end
      return battle
    end
  end)

  -- SELECT opens the chat in a co-op double, on the FIGHT / PKMN / ITEM /
  -- RUN menu or while waiting on the partner: the touch layout has no T key.
  -- (SELECT keeps its own job in the move list, where it reorders moves.)
  wrap(BattleState, "BattleState", "update", function(update)
    return function(self, dt, ...)
      -- THE CHAT OPEN INSIDE THE BATTLE: it reads the real pad (B closes an
      -- empty line), the battle a mute one and keeps running
      local CMo = self.coopDouble and coopManager()
      local overlay = CMo and CMo.chatOverlay
      if overlay and overlay.game == self.game and self.game.input then
        pcall(overlay.update, overlay, dt)
        local real = self.game.input
        self.game.input = require("src.coop.CoopChatBox").mutedInput(real)
        local ok, a, b, c = pcall(update, self, dt, ...)
        self.game.input = real
        if not ok then error(a, 0) end
        return a, b, c
      end
      local input = self.coopDouble and self.game and self.game.input
      if input and input:wasPressed("select") then
        local CB = package.loaded["src.coop.CoopBattle"]
        local waiting = CB and CB.waitingForPartner and CB.currentBattle == self
        if self.phase == "menu" or waiting then
          local CM = coopManager()
          if CM and CM.connected and CM.openChat then
            CM.openChat(self.game)
            return
          end
        end
      end
      return update(self, dt, ...)
    end
  end)

  -- MOVE ANIMATIONS LAND ON THE MONS IN A STAGED (3D) BATTLE.  DramaticShapes
  -- stands the two Pokemon on the map and carries the whole effects layer
  -- along as one rigid piece: moved to the pair's midpoint and scaled to their
  -- spacing.  Once the camera swings the line between the two marks no longer
  -- runs the way the Game Boy's did, so both ends of an animation missed --
  -- the ball and the hit hung in the air beside the mon.  What the rigid move
  -- leaves over at each mark is handed to the animation player as a per-side
  -- nudge (Gen2AnimPlayer:objectOffset below), in the layer's own pixels.
  -- SOUL LINK: the first catch in an area is bound to the partner's
  -- (src/coop/CoopSoulLink.lua)
  wrap(BattleState, "BattleState", "storeCaughtMon", function(storeCaughtMon)
    return function(self, ...)
      local mon = self.enemy and self.enemy.mon
      local a, b, c = storeCaughtMon(self, ...)
      local SL = package.loaded["src.coop.CoopSoulLink"]
      if SL and SL.onCaught and mon then pcall(SL.onCaught, self.game, mon) end
      return a, b, c
    end
  end)

  -- BOSSES AND ROAMING BEASTS IN CO-OP (src/coop/CoopBoss.lua): the foe
  -- stands alone on its side, a boss moves a second time at the end of each
  -- turn, and a cornered beast does not run
  local function boss() return package.loaded["src.coop.CoopBoss"] end
  wrap(BattleState, "BattleState", "sendOutSecondPair", function(sendOutSecondPair)
    return function(self, ...)
      local B = (self.coopBoss or self.coopBeast) and boss()
      if not (B and B.alone) then return sendOutSecondPair(self, ...) end
      return B.alone(self, sendOutSecondPair, ...)
    end
  end)
  wrap(BattleState, "BattleState", "resolveTurn", function(resolveTurn)
    return function(self, ...)
      local B = self.coopBoss and self.coopDouble and boss()
      if not (B and B.secondAction) then return resolveTurn(self, ...) end
      local before = #self.queue
      local a, b, c = resolveTurn(self, ...)
      pcall(B.secondAction, self, before)
      return a, b, c
    end
  end)
  -- CATCHING TOGETHER (src/coop/CoopCatch.lua): a ball rides an item
  -- action and is thrown inside the turn; once it catches, the rest of the
  -- turn -- every other action and the end of turn -- stands down.
  wrap(BattleState, "BattleState", "executeAction", function(executeAction)
    return function(self, user, target, action, ...)
      if self.coopCaught then return end
      if type(action) == "table" and action.coopBall and self.coopWild then
        local CC = package.loaded["src.coop.CoopCatch"]
        if CC and CC.execute then return CC.execute(self, user, action) end
      end
      return executeAction(self, user, target, action, ...)
    end
  end)
  wrap(BattleState, "BattleState", "endOfTurn", function(endOfTurn)
    return function(self, ...)
      if self.coopCaught then return end
      return endOfTurn(self, ...)
    end
  end)

  -- ONE FOE DOWN IS NOT THE WIN.  The engine starts the wild jingle as each
  -- wild mon's faint slide lands (FaintEnemyPokemon .wild_win), which in a
  -- single battle is the end; in a double (a co-op wild pair, Gen 1 and 2)
  -- it played over the rest of the fight while the twin still stood.  Wait
  -- until the whole far side is out; the alarm is left as it was too.
  wrap(BattleState, "BattleState", "playVictoryMusic", function(playVictoryMusic)
    return function(self, ...)
      if self.isDouble and self:isDouble() and self.sideCanContinue
         and not self.victoryMusicPlayed and self:sideCanContinue(false) then
        return
      end
      return playVictoryMusic(self, ...)
    end
  end)

  wrap(BattleState, "BattleState", "roamerFlees", function(roamerFlees)
    return function(self, ...)
      if self.coopBeast and self.coopDouble then return end
      return roamerFlees(self, ...)
    end
  end)

  wrap(BattleState, "BattleState", "drawAnimLayer", function(drawAnimLayer)
    return function(self, ...)
      local ap = self.animPlayer
      if ap then
        ap.stageNudge = Hooks.stageNudge(self)
        ap.pkmBallLift = Hooks.ballLift(self)
      end
      local a, b, c = drawAnimLayer(self, ...)
      -- a co-op catch: the twin goes into a ball of its own (CoopCatch)
      if self.coopTwinCatch then
        local CC = package.loaded["src.coop.CoopCatch"]
        if CC and CC.drawTwin then pcall(CC.drawTwin, self, drawAnimLayer, ...) end
      end
      return a, b, c
    end
  end)

  wrap(BattleState, "BattleState", "performMove", function(performMove)
    return function(self, user, target, moveInst, isCalled, suppressAnimation, ...)
      local existing = {}
      if self.queue then
        for _, it in ipairs(self.queue) do existing[it] = true end
      end
      local res = performMove(self, user, target, moveInst, isCalled, suppressAnimation, ...)
      if self.queue then
        for _, it in ipairs(self.queue) do
          if not existing[it] and (it.anim or it.hitRow) then
            if it.attackerPosition == nil and user and user.position ~= nil then
              it.attackerPosition = user.position
            end
            if it.targetPosition == nil and target and target.position ~= nil then
              it.targetPosition = target.position
            end
          end
        end
      end
      local move = self.moveDef and self:moveDef(moveInst)
      if move and move.id == "FLY" and user and user.charging and user.invulnerable then
        local pf = self.picFxFor and self:picFxFor(user)
        if pf then pf.hidden = true end
      end
      return res
    end
  end)

  wrap(BattleState, "BattleState", "shinyAnim", function(shinyAnim)
    return function(self, battler, isPlayer, ...)
      local ok = shinyAnim(self, battler, isPlayer, ...)
      if ok and battler and battler.position ~= nil then
        local item = self.queue and self.nextInsert and self.queue[self.nextInsert]
        if item and item.anim == "SHINY_ANIM" then
          item.targetPosition = battler.position
          item.attackerPosition = battler.position
        end
      end
      return ok
    end
  end)

  wrap(BattleState, "BattleState", "shinyAnimAppend", function(shinyAnimAppend)
    return function(self, battler, isPlayer, ...)
      local ok = shinyAnimAppend(self, battler, isPlayer, ...)
      if ok and battler and battler.position ~= nil then
        local item = self.queue and self.queue[#self.queue]
        if item and item.anim == "SHINY_ANIM" then
          item.targetPosition = battler.position
          item.attackerPosition = battler.position
        end
      end
      return ok
    end
  end)

  wrap(BattleState, "BattleState", "enter", function(enter)
    return function(self, ...)
      enter(self, ...)
      local playRight = self.battlerAt and self:battlerAt(BattleState.POS.PLAYER_RIGHT)
      if playRight and playRight.mon and require("src.pokemon.Pokemon").isShiny(playRight.mon) then
        local alreadyQueued = false
        for _, it in ipairs(self.queue or {}) do
          if it.anim == "SHINY_ANIM" and it.targetPosition == BattleState.POS.PLAYER_RIGHT then
            alreadyQueued = true
            break
          end
        end
        if not alreadyQueued then
          if self:shinyAnimAppend(playRight, false) then
            local item = self.queue and self.queue[#self.queue]
            if item and item.anim == "SHINY_ANIM" then
              item.targetPosition = BattleState.POS.PLAYER_RIGHT
              item.attackerPosition = BattleState.POS.PLAYER_RIGHT
            end
          end
        end
      end
    end
  end)
end

-- DramaticShapes' arena module, when that mod is running (its loader
-- publishes its namespace for drivers; V.require answers from its cache)
local function stagedArena()
  local V = rawget(_G, "__DRAMATIC_SHAPE_V")
  if type(V) ~= "table" or type(V.require) ~= "function" then return nil end
  local ok, OB = pcall(V.require, "OverworldBattle")
  if ok and type(OB) == "table" and OB.geometry and OB.animScale then return OB end
  return nil
end

-- { player = {dx, dy}, enemy = {dx, dy} } or nil: how far each side's mark
-- is from where the rigid move puts its authored slot, divided back through
-- that move's scale.  The same numbers OverworldBattle's drawAnimLayer uses.
-- A BALL IN A CO-OP DOUBLE SITS A LITTLE HIGHER.  It comes to rest at the
-- foot of the Pokemon it caught; a double's foes stand higher than a
-- single's, so the resting ball (and its shakes) landed on the row of your
-- own HUD's names.  Lifted by a few pixels for the toss chain only.
Hooks.BALL_LIFT = 6
local BALL_ANIMS = { POOF_ANIM = true, HIDEPIC_ANIM = true, SHAKE_ANIM = true, SHOWPIC_ANIM = true }
function Hooks.ballLift(battle)
  if not ((battle.coopDouble or battle.coopWild) and battle.isDouble and battle:isDouble()) then return nil end
  local name = battle.animPlaying and battle.animName or nil
  if (not battle.animPlaying and battle.lockedBall) or (name and (name:find("TOSS_ANIM", 1, true) or BALL_ANIMS[name])) then
    return Hooks.BALL_LIFT
  end
  return nil
end

function Hooks.stageNudge(battle)
  local shot = battle.dramaticShapeShot
  if not (shot and shot.player and shot.enemy) then return nil end
  if battle.gen3Layout and battle:gen3Layout() then return nil end
  local OB = stagedArena()
  if not OB then return nil end
  local okG, geom = pcall(OB.geometry, battle)
  local a = okG and geom and geom.anchor
  if not (a and a.player and a.enemy) then return nil end
  local px, py = shot.player[1], shot.player[2]
  if OB.backPinned and OB.backPinned() then px, py = a.player[1], a.player[2] end
  local ex, ey = shot.enemy[1], shot.enemy[2]
  local okK, k = pcall(OB.animScale, shot, px, py, a)
  if not okK or type(k) ~= "number" or k <= 0 then return nil end
  local cx, cy = (ex + px) / 2, (ey + py) / 2
  local ax, ay = (a.enemy[1] + a.player[1]) / 2, (a.enemy[2] + a.player[2]) / 2
  local function rest(tx, ty, sx, sy)
    -- the slot after the rigid move: c + k * (slot - midpoint)
    local mx, my = cx + k * (sx - ax), cy + k * (sy - ay)
    return { (tx - mx) / k, (ty - my) / k }
  end
  return {
    player = rest(px, py, a.player[1], a.player[2]),
    enemy = rest(ex, ey, a.enemy[1], a.enemy[2]),
  }
end

-- The single layout's two pic centres in OAM space, as the co-op patch of
-- Gen2AnimPlayer has them: an object takes the nudge of the side it is on,
-- blended only across the middle fifth of the way between the two.
local PLAYER_PIC_OAM = { 40, 88 }
local ENEMY_PIC_OAM = { 132, 44 }

-- RED, BLUE AND YELLOW'S ANIMATIONS ON THE POKEMON ACTUALLY FIGHTING.  The
-- battle tells the animation player where each side's Pokemon really stands
-- (`sideOffsets`, BattleState's animPicBox) and Gen2AnimPlayer moves every
-- object there; Gen 1's AnimPlayer never read it, so in a co-op double every
-- Gen 1 animation played at the single battle's two spots -- an EMBER from
-- the partner's Pokemon started from yours and landed between the foes.
-- Each sprite is now moved the same way: by the side whose half of the line
-- between the two single-battle pics it is in, blended across the middle,
-- scaled about the pic's centre.  Co-op doubles only: a Gen 1 single battle
-- draws exactly as before.
local G1_PLAYER_CENTRE = { 36, 68 }  -- the 56x56 back pic at hlcoord 1,5 (screen)
local G1_ENEMY_CENTRE = { 124, 28 }  -- the 56x56 front pic at hlcoord 12,0

local function gen1Side(side, from, sx, sy)
  if not (side and side.to) then return 0, 0 end
  local k = side.k or 1
  local size = side.size or 48
  local cx, cy = side.to[1] + size * k / 2, side.to[2] + size * k / 2
  return cx + (sx - from[1]) * k - sx, cy + (sy - from[2]) * k - sy
end

-- where a side's pic centre moves to (the nudge of the authored centre)
local function pdx0(side, from) local dx = gen1Side(side, from, from[1], from[2]) return dx end
local function pdy0(side, from) local _, dy = gen1Side(side, from, from[1], from[2]) return dy end

function Hooks.gen1Offset(so, x, y)
  -- OAM is the screen + (8, 16)
  local sx, sy = x - 8, y - 16
  local px, py = G1_PLAYER_CENTRE[1], G1_PLAYER_CENTRE[2]
  local vx, vy = G1_ENEMY_CENTRE[1] - px, G1_ENEMY_CENTRE[2] - py
  local t = ((sx - px) * vx + (sy - py) * vy) / (vx * vx + vy * vy)
  local u = (t - 0.4) / 0.2
  if u < 0 then u = 0 elseif u > 1 then u = 1 end
  u = u * u * (3 - 2 * u)
  local pdx, pdy = gen1Side(so.player, G1_PLAYER_CENTRE, sx, sy)
  local edx, edy = gen1Side(so.enemy, G1_ENEMY_CENTRE, sx, sy)
  local dx, dy = pdx + (edx - pdx) * u, pdy + (edy - pdy) * u
  -- IN FLIGHT, ON THE REAL LINE: a beam is a row of 8x8 sprites, and moved
  -- by the two sides' nudges blended across the middle it broke into steps
  -- on a double's steeper, shorter line.  Between the two pics a sprite is
  -- carried by the turn and scale that take the single layout's line onto
  -- the one between the two Pokemon fighting (as Gen2AnimPlayer's flight).
  local w = (math.min(t, 1 - t) - 0.1) / 0.1
  if w > 0 and so.player and so.player.to and so.enemy and so.enemy.to then
    if w > 1 then w = 1 end
    local ax, ay = px + pdx0(so.player, G1_PLAYER_CENTRE), py + pdy0(so.player, G1_PLAYER_CENTRE)
    local bx, by = G1_ENEMY_CENTRE[1] + pdx0(so.enemy, G1_ENEMY_CENTRE), G1_ENEMY_CENTRE[2] + pdy0(so.enemy, G1_ENEMY_CENTRE)
    local wx, wy = bx - ax, by - ay
    local len2 = vx * vx + vy * vy
    -- the similarity taking (vx, vy) onto (wx, wy)
    local c = (vx * wx + vy * wy) / len2
    local sn = (vx * wy - vy * wx) / len2
    local rx, ry = sx - px, sy - py
    local fx = ax + c * rx - sn * ry - sx
    local fy = ay + sn * rx + c * ry - sy
    dx, dy = dx + (fx - dx) * w, dy + (fy - dy) * w
  end
  return math.floor(dx + 0.5), math.floor(dy + 0.5)
end

-- GEN 1'S TWO BACKS SIDE BY SIDE (nightly.3).  The co-op double staggers
-- P1 in front of P2 the way Gold's 48-pixel backs fit; Red/Blue/Yellow's are
-- 32x32 drawn at twice the size, and the two landed on top of each other
-- (two PIKACHU read as one blob).  On Gen 1 the two drawn pics sit next to
-- each other instead: P2 at the left edge, P1 right after it, short of the
-- HUD.  Every caller reads BattleState.doubleBackBase, so the pics, their
-- grow-in and their move animations all move with it.
do
  local installBattleState = Hooks.modules["src.battle.BattleState"]
  Hooks.modules["src.battle.BattleState"] = function(BattleState)
    installBattleState(BattleState)
    wrap(BattleState, "BattleState", "doubleBackBase", function(doubleBackBase)
      return function(pos, img, s, ...)
        local x, y = doubleBackBase(pos, img, s, ...)
        local GV = package.loaded["src.core.GameVersion"]
        if not (GV and GV.isGen1 and GV.isGen1()) or not (img and img.getWidth) then return x, y end
        -- measured on screen (drivers gen1_backs): the staggered pair
        -- overlapped by ~11 px; P2 goes 14 left, P1 6 right
        if pos == BattleState.POS.PLAYER_RIGHT then return x - Hooks.GEN1_BACK_SPREAD[1], y end
        return x + Hooks.GEN1_BACK_SPREAD[2], y
      end
    end)
  end
end
Hooks.GEN1_BACK_SPREAD = { 14, 6 }

-- the partner's head on the TOWN MAP (src/coop/CoopTownMap.lua)
Hooks.modules["src.ui.TownMap"] = function(TownMap)
  wrap(TownMap, "TownMap", "draw", function(draw)
    return function(self, ...)
      local a, b, c = draw(self, ...)
      local okT, CoopTownMap = pcall(require, "src.coop.CoopTownMap")
      if okT then pcall(CoopTownMap.draw, self) end
      return a, b, c
    end
  end)
end

Hooks.modules["src.battle.AnimPlayer"] = function(AnimPlayer)
  wrap(AnimPlayer, "AnimPlayer", "drawSprites", function(drawSprites)
    return function(self, sprites, colorFn, ...)
      local so = self.sideOffsets
      local CB = package.loaded["src.coop.CoopBattle"]
      local battle = CB and CB.currentBattle
      if not (so and type(sprites) == "table" and type(battle) == "table"
              and (battle.coopDouble or battle.coopWild)) then
        return drawSprites(self, sprites, colorFn, ...)
      end
      local moved = {}
      for i, sp in ipairs(sprites) do
        local dx, dy = Hooks.gen1Offset(so, sp.x, sp.y)
        if self.pkmBallLift then dy = dy - self.pkmBallLift end
        local c = {}
        for k, v in pairs(sp) do c[k] = v end
        c.x, c.y = sp.x + dx, sp.y + dy
        moved[i] = c
      end
      return drawSprites(self, moved, colorFn, ...)
    end
  end)
end

-- the Gen 1 Cable Club receptionist links with the co-op partner first
-- (src/coop/CoopCableClub.lua); anything else is the engine's link door
Hooks.modules["src.online.LinkRooms"] = function(LinkRooms)
  wrap(LinkRooms, "LinkRooms", "open", function(open)
    return function(game, room, opts, onDone, ...)
      local okCC, CC = pcall(require, "src.coop.CoopCableClub")
      if okCC and type(CC) == "table" and CC.applies(room, opts) then
        local ok, handled = pcall(CC.open, game, open, room, opts, onDone)
        if ok and handled then return end
      end
      return open(game, room, opts, onDone, ...)
    end
  end)
end

-- a lost tower battle ends a duo challenge (src/coop/CoopTower.lua)
Hooks.modules["src.world.BattleTower"] = function(BattleTower)
  wrap(BattleTower, "BattleTower", "recordLoss", function(recordLoss)
    return function(...)
      local CT = package.loaded["src.coop.CoopTower"]
      if CT and CT.onLost then pcall(CT.onLost) end
      return recordLoss(...)
    end
  end)
end

Hooks.modules["src.battle.Gen2AnimPlayer"] = function(Gen2AnimPlayer)
  wrap(Gen2AnimPlayer, "Gen2AnimPlayer", "objectOffset", function(objectOffset)
    return function(self, x, y, ...)
      local dx, dy = objectOffset(self, x, y, ...)
      if self.pkmBallLift then dy = dy - self.pkmBallLift end
      local n = self.stageNudge
      if not n then return dx, dy end
      local px, py = PLAYER_PIC_OAM[1], PLAYER_PIC_OAM[2]
      local vx, vy = ENEMY_PIC_OAM[1] - px, ENEMY_PIC_OAM[2] - py
      local t = ((x - px) * vx + (y - py) * vy) / (vx * vx + vy * vy)
      local u = (t - 0.4) / 0.2
      if u < 0 then u = 0 elseif u > 1 then u = 1 end
      u = u * u * (3 - 2 * u)
      local p, e = n.player, n.enemy
      return dx + p[1] + (e[1] - p[1]) * u, dy + p[2] + (e[2] - p[2]) * u
    end
  end)
end

-- SHARE DAY CARE (src/coop/CoopDayCare.lua): inside the breeding sums -- and
-- only there -- the empty pen holds a copy of the partner's Pokemon
local function dayCareShare()
  return package.loaded["src.coop.CoopDayCare"]
end

Hooks.modules["src.pokemon.DayCare"] = function(DayCare)
  wrap(DayCare, "DayCare", "mon", function(mon)
    return function(save, which, ...)
      local S = dayCareShare()
      if S and S.scope ~= nil then return S.mon(mon, save, which) end
      return mon(save, which, ...)
    end
  end)
  for _, name in ipairs({ "pair", "parents", "compatibility", "eggSpecies", "inheritMoves", "step" }) do
    wrap(DayCare, "DayCare", name, function(original)
      return function(data, save, ...)
        local S = dayCareShare()
        if not (S and type(save) == "table" and save.coopDayCareMate) then
          return original(data, save, ...)
        end
        return S.within(save, original, data, save, ...)
      end
    end)
  end
end

Hooks.modules["src.pokemon.Gen2Breeding"] = function(Breeding)
  wrap(Breeding, "Gen2Breeding", "inheritDVs", function(inheritDVs)
    return function(data, save, egg, ...)
      local S = dayCareShare()
      if not (S and type(save) == "table" and save.coopDayCareMate) then
        return inheritDVs(data, save, egg, ...)
      end
      return S.within(save, inheritDVs, data, save, egg, ...)
    end
  end)
end

-- WRAP / BIND / FIRE SPIN REMEMBER WHOM THEY HOLD.  The engine's victim is
-- "the other side's lead", which in a co-op double is each copy's own
-- Pokemon -- a foe held on one screen chose a move on the other, and every
-- roll after that differed.  BattleState:trapperOf reads this instead.
Hooks.modules["src.battle.MoveEffects"] = function(MoveEffects)
  local rec = MoveEffects.full and MoveEffects.full.TRAPPING_EFFECT
  wrap(rec, "MoveEffects.full.TRAPPING_EFFECT", "afterDamage", function(afterDamage)
    return function(ctx, ...)
      local was = ctx and ctx.user and ctx.user.trappingTurns
      local a, b, c = afterDamage(ctx, ...)
      if ctx and ctx.user and ctx.user.trappingTurns and not was then
        ctx.user.trapTarget = ctx.target
      end
      return a, b, c
    end
  end)
end

-- HYPER BEAM RECHARGES AFTER A KNOCKOUT IN GEN 2.  The engine's
-- HYPER_BEAM_EFFECT skips the recharge when the target fainted or its
-- substitute broke -- Generation One's rule, on by the gen1_faithful ruleset
-- that Gold, Silver and Crystal fight under too.  From Gen 2 on only a miss
-- spares the turn.  Wrapped around the damaging pipeline rather than the
-- record: the record the battle dispatches on is a copy made at load
-- (MoveEffects.RECORDS).  ctx.hits is set only once the move has landed (a
-- miss, an immunity or PROTECT return before it).  Decided by the cartridge
-- both copies of a co-op double run, so the two agree.
Hooks.modules["src.battle.EffectRegistry"] = function(EffectRegistry)
  wrap(EffectRegistry, "EffectRegistry", "runDamaging", function(runDamaging)
    return function(battle, ctx, record, ...)
      local a, b, c = runDamaging(battle, ctx, record, ...)
      if type(ctx) == "table" and ctx.hits ~= nil and ctx.user
         and type(ctx.move) == "table" and ctx.move.effect == "HYPER_BEAM_EFFECT" then
        local okV, V = pcall(require, "src.core.GameVersion")
        if okV and V.isGen2 and V.isGen2() then ctx.user.mustRecharge = true end
      end
      return a, b, c
    end
  end)
end

-- THE SLEEP CLAUSE OF THE VS FORMATS (1.20, src/coop/CoopSleepClause.lua).
-- A link battle -- the live one and a replay's spectator -- is armed when
-- its net says so (the co-op tunnel of a format battle both copies play
-- under the clause, or a replay that was); a sleep that lands in an armed
-- battle is asked about first.  Any other battle goes straight through.
Hooks.modules["src.link.LinkBattle"] = function(LinkBattle)
  for _, name in ipairs({ "new", "newSpectator" }) do
    wrap(LinkBattle, "LinkBattle", name, function(make)
      return function(game, net, ...)
        local battle, why = make(game, net, ...)
        if battle and type(net) == "table" and net.sleepClause then
          require("src.coop.CoopSleepClause").arm(battle)
        end
        return battle, why
      end
    end)
  end
end

Hooks.modules["src.battle.StatusRegistry"] = function(StatusRegistry)
  wrap(StatusRegistry, "StatusRegistry", "inflict", function(inflict)
    return function(battle, ...)
      if type(battle) == "table" and battle.coopSleepClause then
        return require("src.coop.CoopSleepClause").inflict(inflict, battle, ...)
      end
      return inflict(battle, ...)
    end
  end)
end

-- WILD TOGETHER: four Pokemon out, no BALL can be aimed
Hooks.modules["src.inventory.ItemEffects"] = function(ItemEffects)
  wrap(ItemEffects, "ItemEffects", "use", function(use)
    return function(data, save, id, target, battle, ...)
      -- a POKé DOLL would end the battle on this copy alone
      local key = ItemEffects.alias and ItemEffects.alias(id, data and data.items and data.items[id]) or id
      if key == "POKE_DOLL" and type(battle) == "table" and battle.coopDouble then
        return "failed", { "Not while you\nbattle together!" }
      end
      local result, a, b, c = use(data, save, id, target, battle, ...)
      local CC = package.loaded["src.coop.CoopCatch"]
      if result == "ball" and CC and CC.allowed and CC.allowed(battle) then
        -- catching together (src/coop/CoopCatch.lua): the bag throws it as
        -- the turn's action
        return result, a, b, c
      end
      if result == "ball" and type(battle) == "table" and (battle.coopDouble or battle.coopWild) then
        if battle.kind ~= "wild" then
          local t = data and data.text
          local line1 = t and t._ThrowBallAtTrainerMonText1 or "The trainer\nblocked the BALL!"
          local line2 = t and t._ThrowBallAtTrainerMonText2 or "Don't be a thief!"
          return "failed", { line1, line2 }
        else
          local W = package.loaded["src.coop.CoopWild"]
          return "failed", { (W and W.NO_BALL) or "Not while you\nbattle together!" }
        end
      end
      return result, a, b, c
    end
  end)
end

-- THE PARTNER IN THE POKéGEAR (src/coop/CoopGear.lua): first in the phone
-- book, a call opens the chat, and a blinking mark on the town map
local function gear()
  local ok, G = pcall(require, "src.coop.CoopGear")
  return ok and G or nil
end

Hooks.modules["src.ui.PokegearMenu"] = function(PokegearMenu)
  wrap(PokegearMenu, "PokegearMenu", "contacts", function(contacts)
    return function(self, ...)
      local list = contacts(self, ...)
      local G = gear()
      if not G then return list end
      local ok, out = pcall(G.contacts, list)
      return ok and out or list
    end
  end)
  wrap(PokegearMenu, "PokegearMenu", "startPhoneCall", function(startPhoneCall)
    return function(self, entry, ...)
      local G = gear()
      if G then
        local ok, handled = pcall(G.call, self, entry)
        if ok and handled then return end
      end
      return startPhoneCall(self, entry, ...)
    end
  end)
  wrap(PokegearMenu, "PokegearMenu", "drawMap", function(drawMap)
    return function(self, ...)
      local a, b = drawMap(self, ...)
      local G = gear()
      if G then pcall(G.drawMap, self) end
      return a, b
    end
  end)
end

Hooks.modules["src.battle.TrainerAI"] = function(TrainerAI)
  -- a MEAN LOOK / SPIDER WEB (or a Gen 2 WRAP) holds the foe in as well
  wrap(TrainerAI, "TrainerAI", "switchAction", function(switchAction)
    return function(battle, ...)
      if battle and not battle.arena and battle.canRecall
         and not battle:canRecall(battle.enemy) then
        return nil
      end
      local act = switchAction(battle, ...)
      -- IN A DOUBLE THE OTHER FOE IS OUT TOO.  The bench is read as "every
      -- Pokemon but the one in front of you", which in a double includes the
      -- one fighting in the other slot -- and a JUGGLER switched the left foe
      -- into the Pokemon already standing on the right, two of it on the field
      if act and act.index and battle.isDouble and battle:isDouble() then
        local out = {}
        for p = 0, 3 do
          local b = battle.battlerAt and battle:battlerAt(p)
          if b and b.mon then out[b.mon] = true end
        end
        local party = battle.enemyParty or {}
        if out[party[act.index]] then
          act.index = nil
          for i, mon in ipairs(party) do
            if (mon.hp or 0) > 0 and not out[mon] then act.index = i break end
          end
          if not act.index then return nil end
        end
      end
      return act
    end
  end)
end

-- ONE SCREEN FOR THE SIDE.  Gold, Silver and Crystal keep REFLECT and LIGHT
-- SCREEN on the Pokemon that raised them; in a co-op double that left its
-- partner standing in the open beside it.  As in HeartGold/SoulSilver, a
-- screen in a co-op double covers both Pokemon on its side (the foes' too):
-- the damage of a hit on a Pokemon whose partner has one up is worked out as
-- if it had it.  Same on both copies: it reads only the battlers.
function Hooks.sharedScreens(defender, opts)
  if type(defender) ~= "table" then return opts end
  if type(opts) == "table" and (opts.screens ~= nil or opts.typeless) then return opts end
  local CB = package.loaded["src.coop.CoopBattle"]
  local battle = CB and CB.currentBattle
  if not (type(battle) == "table" and (battle.coopDouble or battle.coopWild) and battle.partnerOf) then
    return opts
  end
  local ok, partner = pcall(battle.partnerOf, battle, defender)
  if not (ok and type(partner) == "table") then return opts end
  local reflect = defender.reflect or partner.reflect
  local light = defender.lightScreen or partner.lightScreen
  if reflect == defender.reflect and light == defender.lightScreen then return opts end
  local out = {}
  for k, v in pairs(type(opts) == "table" and opts or {}) do out[k] = v end
  out.screens = { reflect = reflect, lightScreen = light }
  return out
end

Hooks.modules["src.battle.Damage"] = function(Damage)
  -- A Gen 2 co-op double has no doubles numbers in its ruleset and passes
  -- HeartGold/SoulSilver's on opts (BattleState:computeDamage); the ruleset's
  -- own numbers, where it has them, still win.
  local KEYS = { "spreadNum", "spreadDen", "screenDoublesNum", "screenDoublesDen" }
  wrap(Damage, "Damage", "compute", function(compute)
    return function(ruleset, attacker, defender, move, opts, ...)
      if type(opts) == "table" and type(ruleset) == "table" then
        local fill
        for _, k in ipairs(KEYS) do
          if ruleset[k] == nil and opts[k] ~= nil then
            fill = fill or {}
            fill[k] = opts[k]
          end
        end
        if fill then ruleset = setmetatable(fill, { __index = ruleset }) end
      end
      opts = Hooks.sharedScreens(defender, opts)
      return compute(ruleset, attacker, defender, move, opts, ...)
    end
  end)
end

Hooks.modules["src.script.Gen2Commands"] = function()
  -- a co-op session sharing a clock shares mom's picked weekday too
  local Commands = require("src.script.Commands")
  if not Commands.g2_checkver then
    Commands.g2_checkver = function(ctx)
      local okV, V = pcall(require, "src.core.GameVersion")
      local isSilver = okV and V.isSilver and V.isSilver()
      if Commands.setScriptVar then
        Commands.setScriptVar(ctx, isSilver and 1 or 0)
      elseif ctx and ctx.save then
        ctx.save.g2ScriptVar = isSilver and 1 or 0
        ctx.lastCheck = isSilver and true or false
      end
    end
  end
  local readvar = Commands.g2_readvar
  if type(readvar) ~= "function" then return end
  function Commands.g2_readvar(ctx, var, ...)
    local a, b, c = readvar(ctx, var, ...)
    if var == 11 and ctx and ctx.save then
      local okCM, CM = pcall(require, "src.coop.CoopManager")
      local offset = okCM and CM.dayOffset and CM.dayOffset(ctx.save)
      if offset then
        ctx.g2Var = ((tonumber(os.date("%w")) or 0) + offset) % 7
      end
    end
    return a, b, c
  end
end

Hooks.modules["src.world.OverworldController"] = function(OverworldState)
  -- a wild / trainer battle may become a co-op double (the partner is asked)
  -- A STEP OR SWEET SCENT is a random encounter: WILD TOGETHER only shares
  -- those (a scripted wild battle, a gift, a legendary stays the player's)
  for _, name in ipairs({ "onStepComplete", "gen2SweetScentEncounter" }) do
    wrap(OverworldState, "OverworldState", name, function(original)
      return function(self, ...)
        self.pkmRandomEncounter = true
        local ok, a, b, c = pcall(original, self, ...)
        self.pkmRandomEncounter = nil
        if not ok then error(a, 0) end
        return a, b, c
      end
    end)
  end

  wrap(OverworldState, "OverworldState", "pushBattle", function(pushBattle)
    return function(self, battle, opts, ...)
      -- THE MAGIKARP CONTEST (src/coop/mg/MagikarpContest.lua): a fish hooked
      -- while it is on is measured and let go, no battle
      local Karp = package.loaded["src.coop.mg.MagikarpContest"]
      if Karp and Karp.onHooked and Karp.onHooked(self, battle) then return end
      local CoopStory = package.loaded["src.coop.CoopStory"]
      if CoopStory and CoopStory.onBattle then pcall(CoopStory.onBattle, battle) end
      local CM = coopManager()
      if CM and CM.promptCoopBattle and CM.promptCoopBattle(self, battle, opts) then
        return
      end
      if CM and CM.setInBattle then CM.setInBattle(true) end
      return pushBattle(self, battle, opts, ...)
    end
  end)

  -- ONE WORLD FOR TWO (src/coop/CoopWorld.lua): a field move our party
  -- can't use may be the partner's, when they are close; a boulder we push
  -- is pushed in the partner's copy too
  wrap(OverworldState, "OverworldState", "partyKnows", function(partyKnows)
    return function(self, ...)
      local W = package.loaded["src.coop.CoopWorld"]
      if W and W.partyKnows then return W.partyKnows(partyKnows, self, ...) end
      return partyKnows(self, ...)
    end
  end)
  wrap(OverworldState, "OverworldState", "checkBoulderPush", function(checkBoulderPush)
    return function(self, ...)
      local W = package.loaded["src.coop.CoopWorld"]
      if W and W.checkBoulderPush then return W.checkBoulderPush(checkBoulderPush, self, ...) end
      return checkBoulderPush(self, ...)
    end
  end)

  -- a trainer the partner is already fighting on this map does not spot us
  wrap(OverworldState, "OverworldState", "checkTrainerSight", function(checkTrainerSight)
    return function(self, ...)
      local MG = package.loaded["src.coop.CoopMinigame"]
      if type(MG) == "table" and MG.fieldQuiet and MG.fieldQuiet() then return end
      local CM = coopManager()
      if CM and CM.connected then
        local partnerEngaging = CM.isPartnerEngaging and CM.isPartnerEngaging(self.map and self.map.id)
        if partnerEngaging or CM.pendingBattleInvite or CM.activeInviteModal or CM.incomingInviteBuffer then
          return
        end
      end
      return checkTrainerSight(self, ...)
    end
  end)

  -- a minigame that asked for a quiet field: no wild Pokemon jumps out
  -- (src/coop/CoopMinigame.lua fieldQuiet; nil is the engine's "no encounter")
  wrap(OverworldState, "OverworldState", "rollEncounter", function(rollEncounter)
    return function(self, ...)
      local MG = package.loaded["src.coop.CoopMinigame"]
      if type(MG) == "table" and MG.fieldQuiet and MG.fieldQuiet() then return nil end
      return rollEncounter(self, ...)
    end
  end)

  wrap(OverworldState, "OverworldState", "afterBattle", function(afterBattle)
    return function(self, result, battle, ...)
      local CM = coopManager()
      if CM then
        if CM.setInBattle then CM.setInBattle(false) end
        CM.partnerEngagingTrainer = nil
      end
      local okCB, CoopBattle = pcall(require, "src.coop.CoopBattle")
      if okCB and CoopBattle then
        CoopBattle.active = false
        CoopBattle.waitingForPartner = false
        CoopBattle.currentBattle = nil
      end
      -- back from a battle, every NPC on the player's tile is hushed so the
      -- player is never re-engaged before taking a step
      if self.player then
        local hush = { cellX = self.player.cellX, cellY = self.player.cellY }
        for _, n in ipairs(self.npcs or {}) do hush[n] = true end
        self.spotHush = hush
      end
      self.engaging = false
      self.emote = nil
      -- a co-op double's result, shown once the overworld is back
      local CoopSummary = package.loaded["src.coop.CoopSummary"]
      if CoopSummary and CoopSummary.finish then pcall(CoopSummary.finish, battle, result) end
      local a, b, c = afterBattle(self, result, battle, ...)
      local CoopStory = package.loaded["src.coop.CoopStory"]
      if CoopStory and CoopStory.onAfterBattle then pcall(CoopStory.onAfterBattle) end
      return a, b, c
    end
  end)

  -- syncObjectVisibility REMOVES every npc that is not one of this map's own
  -- objects, so the walking Pokemon (no map object at all, and carrying the
  -- previous map's id across a seam) is set aside and put back
  wrap(OverworldState, "OverworldState", "syncObjectVisibility", function(syncObjectVisibility)
    return function(self, ...)
      local held
      for _, name in ipairs({ "npcs", "entities" }) do
        for _, e in ipairs(self[name] or {}) do
          if type(e) == "table" and (e.pkmFollower or e.pkmFollowerRemote or e.coopVisitor) then
            held = held or { npcs = {}, entities = {} }
            table.insert(held[name], e)
          end
        end
      end
      local a, b, c = syncObjectVisibility(self, ...)
      if held then
        for name, list in pairs(held) do
          local present = {}
          for _, e in ipairs(self[name] or {}) do present[e] = true end
          for _, e in ipairs(list) do
            if not present[e] then
              self[name] = self[name] or {}
              table.insert(self[name], e)
            end
          end
        end
      end
      return a, b, c
    end
  end)

  -- A on the walking Pokemon: it answers itself (it has no map text).
  -- In Gen 1, hand-ported Lua talk functions on trainers (gym leaders, Rocket
  -- Hideout Giovanni, Game Corner Rocket, Cerulean thief) handle both the
  -- undefeated and defeated states themselves, and item-ball pickups share
  -- the item and itemsTaken key with the partner via CoopStory.recordAction.
  wrap(OverworldState, "OverworldState", "talkTo", function(talkTo)
    return function(self, npc, ...)
      if type(npc) == "table" and npc.pkmFollower then
        local okF, FollowMon = pcall(require, "src.follow.FollowMon")
        if okF and FollowMon.talk(self.game or package.loaded["src.core.Game"], self, npc) then return end
      end
      local GV = package.loaded["src.core.GameVersion"]
      if GV and GV.isGen1 and GV.isGen1() and type(npc) == "table" and type(npc.def) == "table" then
        local d = npc.def
        local game = self.game or package.loaded["src.core.Game"]
        if d.trainerClass and not self:trainerDefeated(npc) and self.map then
          local okM, MS = pcall(require, "src.script.MapScripts")
          local ts = okM and MS and MS.talkScript and MS.talkScript(self.map.id, d.text)
          if type(ts) == "function" then
            if npc.facePlayer then npc:facePlayer(self.player) end
            self:showMapText(d.text, npc, function() npc.frozen = false end)
            return
          end
        end
        if d.item and d.item ~= "0" and d.item ~= 0 and not d.fruitTree then
          local okS, CoopStory = pcall(require, "src.coop.CoopStory")
          if okS and CoopStory and CoopStory.recordAction then
            return CoopStory.recordAction(game, self, function()
              return talkTo(self, npc)
            end)
          end
        end
      end
      return talkTo(self, npc, ...)
    end
  end)

  for _, name in ipairs({ "tryHiddenObject", "tryCardKeyDoor" }) do
    wrap(OverworldState, "OverworldState", name, function(original)
      return function(self, fx, fy, ...)
        local okS, CoopStory = pcall(require, "src.coop.CoopStory")
        local game = self.game or package.loaded["src.core.Game"]
        if okS and CoopStory and CoopStory.recordAction then
          return CoopStory.recordAction(game, self, function()
            return original(self, fx, fy)
          end)
        end
        return original(self, fx, fy, ...)
      end
    end)
  end

  wrap(OverworldState, "OverworldState", "billsHouseBillExits", function(billsHouseBillExits)
    return function(self, ...)
      local a, b, c = billsHouseBillExits(self, ...)
      pcall(function()
        local game = self.game or package.loaded["src.core.Game"]
        local save = game and game.save
        local CoopStory = require("src.coop.CoopStory")
        if save and CoopStory and CoopStory.deliver then
          save.flags = save.flags or {}
          save.flags.EVENT_USED_CELL_SEPARATOR_ON_BILL = true
          save.flags.EVENT_MET_BILL = true
          save.flags.EVENT_MET_BILL_2 = true
          CoopStory.deliver({ game = game, save = save, overworld = self }, {
            map = "BILLS_HOUSE",
            rewards = {
              { kind = "set_flag", id = "EVENT_USED_CELL_SEPARATOR_ON_BILL" },
              { kind = "set_flag", id = "EVENT_MET_BILL" },
              { kind = "set_flag", id = "EVENT_MET_BILL_2" },
              { kind = "toggle", map = "BILLS_HOUSE", obj = "BILLSHOUSE_BILL1", visible = true },
            },
          })
        end
      end)
      return a, b, c
    end
  end)

  wrap(OverworldState, "OverworldState", "engageTrainer", function(engageTrainer)
    return function(self, npc, onDone, ...)
      local GV = package.loaded["src.core.GameVersion"]
      if not (GV and GV.isGen1 and GV.isGen1()) then
        return engageTrainer(self, npc, onDone, ...)
      end
      local game = self.game or package.loaded["src.core.Game"]
      local okS, CoopStory = pcall(require, "src.coop.CoopStory")
      local ctx = (okS and CoopStory and CoopStory.beginLua) and CoopStory.beginLua(game, self) or nil
      if ctx and ctx.coopStory then
        ctx.coopStory.battled = true
        if CoopStory.stepHold and self.map and CoopStory.stepHold.map == self.map.id then
          ctx.coopHoldSent = true
          ctx.coopHoldSent_map = self.map.id
          CoopStory.stepHold = nil
        end
      end
      local closed = false
      local function close(...)
        if not closed then
          closed = true
          -- Yellow's Rocket Hideout B4F grunt drops the Lift Key the moment
          -- his battle ends, even when engaged by trainer sight.
          if type(npc) == "table" and type(npc.def) == "table"
             and npc.def.name == "ROCKETHIDEOUTB4F_ROCKET"
             and self:trainerDefeated(npc)
             and game and game.save and game.save.flags
             and not game.save.flags.EVENT_ROCKET_DROPPED_LIFT_KEY then
            game.save.flags.EVENT_ROCKET_DROPPED_LIFT_KEY = true
            local okC, Commands = pcall(require, "src.script.Commands")
            if okC and Commands and Commands.show_object then
              Commands.show_object({ game = game, save = game.save, overworld = self },
                "ROCKET_HIDEOUT_B4F", "ROCKETHIDEOUTB4F_LIFT_KEY")
            end
          end
          if self.map and self.map.id == "SILPH_CO_11F"
             and game and game.save and game.save.flags
             and game.save.flags.EVENT_BEAT_SILPH_CO_GIOVANNI then
            local okM, MS = pcall(require, "src.script.MapScripts")
            local hooks = okM and MS and MS.get and MS.get("SILPH_CO_11F")
            if hooks and hooks.onEnter then pcall(hooks.onEnter, game, self) end
          end
          if ctx and CoopStory and CoopStory.finishLua then
            pcall(CoopStory.finishLua, ctx)
          end
        end
        if onDone then return onDone(...) end
      end
      self._askingBigBattle = nil
      local a, b, c = engageTrainer(self, npc, close, ...)
      if self._askingBigBattle then
        self._askingBigBattle = nil
        closed = true
        if ctx and CoopStory and CoopStory.current == ctx.coopStory then
          CoopStory.current = nil
        end
      end
      return a, b, c
    end
  end)

  -- the partner's avatar, emotes and chat bubble (world pass), and the
  -- co-op overlays (UI pass)
  -- A WANDERING NPC DOES NOT WALK INTO THE POKEMON THAT FOLLOWS YOU.  The
  -- follower is passable so it never blocks the player (FollowMon), and that
  -- let a townsperson step into its cell: two pictures on one spot, taking
  -- turns on top.  Only an NPC's own step (wander, its route) is refused;
  -- the player, scripted scenes and a trainer's line of sight are untouched
  -- (they do not come through here, or come through as the player).
  local okC, Collision = pcall(require, "src.world.Collision")
  if okC and type(Collision) == "table" and Collision.canMove and Collision.target then
    wrap(Collision, "Collision", "canMove", function(canMove)
      return function(map, entities, mover, dir, ...)
        local ok, why = canMove(map, entities, mover, dir, ...)
        if not ok or type(mover) ~= "table" or not mover.def or mover.pkmFollower or mover.pkmFollowerRemote then
          return ok, why
        end
        local Game = package.loaded["src.core.Game"]
        local ow = Game and Game.overworld
        if ow and mover == ow.player then return ok, why end
        local tx, ty = Collision.target(mover.cellX, mover.cellY, dir)
        for _, e in ipairs(entities or {}) do
          if e.pkmFollower or e.pkmFollowerRemote then
            if (e.cellX == tx and e.cellY == ty) or (e.targetX == tx and e.targetY == ty)
               or (e.goalX == tx and e.goalY == ty) then
              return false, "entity"
            end
          end
        end
        return ok, why
      end
    end)
  end

  wrap(OverworldState, "OverworldState", "drawWorld", function(drawWorld)
    return function(self, ...)
      local a, b, c = drawWorld(self, ...)
      local CM = coopManager()
      if CM and CM.drawWorld then
        -- already drawn through a render pipeline's camera (below)
        if CM.pipelineDrew then CM.pipelineDrew = false else CM.drawWorld(self) end
      end
      return a, b, c
    end
  end)

  -- WITH A RENDER PIPELINE (DramaticShapes' 3D diorama) the world is the
  -- pipeline's own canvas, so co-op layers drawn after drawWorld land on a
  -- picture nobody is shown: the partner's name, emotes and chat bubble, a
  -- visitor's tag.  They ride ctx.drawFx instead -- the seam the engine's own
  -- field FX (the "!" bubble, the fishing rod) use -- each anchored through
  -- the pipeline's camera.  When the pipeline declines a frame the flat
  -- path above draws them as before.
  local okP, Pipelines = pcall(require, "src.render.Pipelines")
  if okP and type(Pipelines) == "table" and Pipelines.drawWorld then
    wrap(Pipelines, "Pipelines", "drawWorld", function(drawWorldP)
      return function(id, ctx, ...)
        local CM = coopManager()
        local fx = type(ctx) == "table" and ctx.drawFx or nil
        local projected = false
        if fx and CM and CM.drawWorldProjected then
          ctx.drawFx = function(project, scale, ...)
            local r = fx(project, scale, ...)
            local ok, err = pcall(CM.drawWorldProjected, ctx.state, project, scale)
            projected = ok
            if not ok and CM.projectErr ~= err then
              CM.projectErr = err
              require("src.coop.CoopLog").error("MANAGER", "3D co-op layer failed: " .. tostring(err))
            end
            return r
          end
        end
        local out = drawWorldP(id, ctx, ...)
        if fx then ctx.drawFx = fx end
        if CM then CM.pipelineDrew = out ~= nil and projected end
        return out
      end
    end)
  end

  wrap(OverworldState, "OverworldState", "drawUI", function(drawUI)
    return function(self, ...)
      local a, b, c = drawUI(self, ...)
      local CM = coopManager()
      if CM and CM.drawUI then CM.drawUI(self) end
      return a, b, c
    end
  end)
end

-- THE WALKING POKEMON (src/follow/FollowMon.lua) rides on Yellow's Pikachu's
-- calls: the engine already makes them on every map load (onMapEntered),
-- every frame (update), and across a seam (current -> keepPikachu, then
-- rebase). Outside Yellow those do nothing of their own.
Hooks.modules["src.world.PikachuFollower"] = function(PikachuFollower)
  local function follow()
    local ok, FollowMon = pcall(require, "src.follow.FollowMon")
    return ok and FollowMon or nil
  end

  wrap(PikachuFollower, "PikachuFollower", "onMapEntered", function(onMapEntered)
    return function(game, ow, opts, ...)
      local keep = opts and opts.keepPikachu
      local mine = type(keep) == "table" and keep.pkmFollower
      -- the engine's own follower must not be handed ours to re-list
      local a, b, c
      if mine then
        local o = {}
        for k, v in pairs(opts) do o[k] = v end
        o.keepPikachu = nil
        a, b, c = onMapEntered(game, ow, o, ...)
      else
        a, b, c = onMapEntered(game, ow, opts, ...)
      end
      local F = follow()
      if F then pcall(F.onMapEntered, game, ow, opts) end
      return a, b, c
    end
  end)

  wrap(PikachuFollower, "PikachuFollower", "update", function(update)
    return function(game, ow, ...)
      local a, b, c = update(game, ow, ...)
      local F = follow()
      if F then
        local ok, err = pcall(F.update, game, ow)
        if not ok and err ~= Hooks._lastFollowErr then
          Hooks._lastFollowErr = err
          pcall(function() require("src.coop.CoopLog").error("FOLLOW", tostring(err)) end)
        end
      end
      return a, b, c
    end
  end)

  -- Yellow's Pikachu first; otherwise ours, so crossConnection carries it
  wrap(PikachuFollower, "PikachuFollower", "current", function(current)
    return function(ow, ...)
      local pika = current(ow, ...)
      if pika then return pika end
      local F = follow()
      return F and F.current(ow) or nil
    end
  end)

  wrap(PikachuFollower, "PikachuFollower", "rebase", function(rebase)
    return function(ow, dx, dy, ...)
      local a, b, c = rebase(ow, dx, dy, ...)
      local F = follow()
      if F then pcall(F.rebase, ow, dx, dy) end
      return a, b, c
    end
  end)
end

-- ui.start_menu.items: the CO-OP ONLINE row, ahead of MODS / QUIT
function Hooks.startMenuItems(next, game, items)
  items = next(game, items)
  if type(items) ~= "table" then return items end
  local Strings = require("src.core.Strings")
  -- it works over the internet too (ZeroTier), not only on a LAN
  local row = { coopTouch = true, label = require("src.coop.CoopI18n").t(Strings("CO-OP ONLINE")), onSelect = function()
    local CoopMenu = require("src.coop.CoopMenu")
    game.stack:push(CoopMenu.new(game))
  end }
  local at = #items + 1
  for i, item in ipairs(items) do
    if item.label == Strings("MODS") or item.label == Strings("QUIT") then
      at = i
      break
    end
  end
  table.insert(items, at, row)
  return items
end

-- ONE CO-OP ROW ON THE TITLE SCREEN (nightly.2, expanded).  CONTINUE CO-OP
-- and NEW CO-OP GAME were two rows of their own (a patch of TitleState:openMenu);
-- now the engine's own hook adds one, CO-OP, right under NEW GAME, which opens
-- a dedicated CO-OP submenu (with a CO-OP header and B returning to the title
-- menu): CONTINUE CO-OP and VISIT when a save exists, NEW CO-OP GAME always,
-- plus REPLAYS and VERSION.  Gen 1 and 2 only.
function Hooks.titleMenuItems(next, game, items)
  items = next(game, items)
  if type(items) ~= "table" then return items end
  local GV = package.loaded["src.core.GameVersion"]
  local gen = GV and GV.generation and GV.generation()
  if gen and gen > 2 then return items end
  local title = game and game.stack and game.stack.top and game.stack:top()
  if type(title) ~= "table" then return items end
  local Strings = require("src.core.Strings")
  local I18n = require("src.coop.CoopI18n")
  local hasContinue, at = false, nil
  for i, item in ipairs(items) do
    if item.label == Strings("CONTINUE") then hasContinue = true end
    if item.label == Strings("NEW GAME") then at = i + 1 end
  end
  local function start(mode)
    local CoopNewGame = require("src.coop.CoopNewGame")
    local done = mode == "continue" and title.onContinue or title.onNewGame
    game.stack:push(CoopNewGame.new(game, function() if done then done() end end, mode))
  end
  local function startVisit()
    if title.onContinue then title.onContinue() end
    local CoopMenu = require("src.coop.CoopMenu")
    local menu = CoopMenu.new(game)
    menu:openJoin(true)
    game.stack:push(menu)
  end
  local function openTitleSub(kind)
    local CoopMenu = require("src.coop.CoopMenu")
    local menu = CoopMenu.new(game, {
      singleScreen = true,
      onClose = function()
        if title.openMenu then title:openMenu() end
      end,
    })
    if kind == "replays" then
      menu.page = "replays"
    elseif kind == "diag" then
      menu.stage = "diag"
    end
    game.stack:push(menu)
  end
  local row = { coopTouch = true, label = I18n.t(Strings("CO-OP")), onSelect = function()
    local Menu = require("src.ui.Menu")
    -- (the menu closes itself before a row's onSelect runs)
    local subItems = {}
    if hasContinue then
      subItems[#subItems + 1] = { label = I18n.t("CONTINUE CO-OP"), onSelect = function() start("continue") end }
    end
    subItems[#subItems + 1] = { label = I18n.t("NEW CO-OP GAME"), onSelect = function() start("new") end }
    if hasContinue then
      subItems[#subItems + 1] = { label = I18n.t("VISIT"), onSelect = startVisit }
    end
    subItems[#subItems + 1] = { label = I18n.t("REPLAYS"), onSelect = function() openTitleSub("replays") end }
    subItems[#subItems + 1] = { label = I18n.t("VERSION"), onSelect = function() openTitleSub("diag") end }
    local th = #subItems * 2 + 2
    local sub = Menu.new(game, subItems, {
      tx = 1, ty = 3, tw = 18, th = th,
      onCancel = function()
        if title.openMenu then title:openMenu() end
      end,
    })
    sub.header = I18n.t("CO-OP")
    require("src.coop.CoopTouch").attach(sub, "list")
    sub.coopTitleChoice = true
    game.stack:push(sub)
  end }
  table.insert(items, at or (#items + 1), row)
  return items
end

-- Closing the window says goodbye as well.
function Hooks.installQuit()
  if not love or Hooks._quitWrapped then return end
  Hooks._quitWrapped = true
  local quit = love.quit
  love.quit = function(...)
    sayGoodbye()
    if quit then return quit(...) end
  end
end

-- VS FORMATS (1.20): in a format battle the Cable Club sends the part of the
-- party the format allows (src/coop/CoopVS.lua); any other packing -- a
-- trade, a free battle -- gets the party it was given.
Hooks.modules["src.link.Protocol"] = function(Protocol)
  wrap(Protocol, "Protocol", "packParty", function(packParty)
    return function(party, ...)
      local ok, CoopVS = pcall(require, "src.coop.CoopVS")
      if ok and CoopVS.packFor then party = CoopVS.packFor(party) end
      return packParty(party, ...)
    end
  end)
end

return Hooks
