-- src/coop/CoopNewGame.lua
-- Dedicated lobby and mutual confirmation screen for "NEW CO-OP GAME".
-- Strictly fits 160x144 (20x18 tiles) in English with authentic Game Boy font and borders.

local Font = require("src.coop.CoopI18n").font()
local Sound = require("src.core.Sound")
local Strings = require("src.core.Strings")
local CoopManager = require("src.coop.CoopManager")
local CoopNet = require("src.coop.CoopNet")
local CoopLog = require("src.coop.CoopLog")

local CURSOR = 0xED
local DOWN_ARROW = 0xEE

local function ipDigits(ip)
  local digits = {}
  local a, b, c, d = (ip or ""):match("^(%d+)%.(%d+)%.(%d+)%.(%d+)$")
  local octets = {
    tonumber(a) or 10,
    tonumber(b) or 147,
    tonumber(c) or 17,
    tonumber(d) or 1,
  }
  for _, o in ipairs(octets) do
    o = math.min(255, math.max(0, o))
    table.insert(digits, math.floor(o / 100))
    table.insert(digits, math.floor(o / 10) % 10)
    table.insert(digits, o % 10)
  end
  return digits
end

local function portDigits(port)
  local text = ("%05d"):format(math.max(0, math.min(65535, tonumber(port) or CoopNet.DEFAULT_PORT)))
  local digits = {}
  for ch in text:gmatch("%d") do digits[#digits + 1] = tonumber(ch) end
  return digits
end

local function onOff(v) return v and "ON" or "OFF" end

local function clearGB()
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.rectangle("fill", 0, 0, 160, 144)
  love.graphics.setColor(0, 0, 0, 1)
end

local function getLocalPlayerName(game)
  return CoopManager.getLocalPlayerName(game)
end

-- the name to start the name screen with: the trainer's (a save being
-- continued), else the co-op name kept from last time, else none
local function startingName(game, mode)
  local Profile = require("src.coop.CoopProfile")
  local save = game and game.save
  local trainer = mode == "continue" and save and save.player and save.player.name
  -- CONTINUE from the title screen: no save is loaded yet, so the trainer's
  -- name is read from the file the game is about to continue -- the same
  -- name the partner sees when you link from the START menu in the game
  if mode == "continue" and not (type(trainer) == "string" and trainer ~= "") then
    local ok, loaded = pcall(function() return require("src.core.SaveData").load() end)
    trainer = ok and type(loaded) == "table" and loaded.player and loaded.player.name or nil
  end
  local n = Profile.clean(trainer)
  if n ~= "" and n ~= "TRAINER" then return n end
  return Profile.name() or ""
end

local CoopNewGame = {}
CoopNewGame.__index = CoopNewGame
CoopNewGame.isOpaque = true

function CoopNewGame.new(game, onStartGame, mode)
  local defaultIP = (CoopNet.bestIP())
  local self = setmetatable({
    game = game,
    onStartGame = onStartGame,
    onStartNewGame = onStartGame, -- backward compatibility
    mode = mode or "new",
    -- "name", "role", "joinPick", "portEntry", "hubHost", "ipEntry", "codeEntry", "connecting", "confirm"
    stage = "name",
    roleCursor = 1,
    pickIndex = 1,
    pickScroll = 1,
    addr = ipDigits(defaultIP),
    addrPos = 1,
    ip = defaultIP,
    port = CoopNet.DEFAULT_PORT or 7777,
    portEdit = portDigits(CoopNet.DEFAULT_PORT or 7777),
    portPos = 5,
    hubHosting = nil,
    hubJoining = nil,
    localReady = false,
    partnerReady = false,
    started = false,
    errorMsg = nil,
    timer = 0,
    timeSyncAsked = false,
    timeSynced = false,
    tzDiff = 0,
    localTimeStr = nil,
    partnerTimeStr = nil,
  }, CoopNewGame)
  -- The lobby never touches the transport itself: CoopManager.update (run
  -- every frame by Game:update) pumps it and offers each message here first.
  CoopManager.lobby = self
  -- YOUR NAME FIRST (nightly.2, src/coop/CoopProfile.lua): what the partner
  -- will see, until the save has a trainer name of its own
  self.name = startingName(game, self.mode)
  self.nameEdit = nil
  if self.name == "" then self:editName() end
  return self
end

function CoopNewGame:editName()
  local n = self.name ~= "" and self.name or "A"
  self.nameEdit = { buf = n, pos = math.max(1, #n) }
end

-- done editing: the buffer becomes the name (an empty one is not taken)
function CoopNewGame:finishName()
  local Profile = require("src.coop.CoopProfile")
  local n = Profile.clean(self.nameEdit and self.nameEdit.buf or self.name)
  if n == "" then return false end
  self.name, self.nameEdit = n, nil
  return true
end

function CoopNewGame:confirmName()
  local Profile = require("src.coop.CoopProfile")
  if self.nameEdit and not self:finishName() then return end
  if Profile.clean(self.name) == "" then return self:editName() end
  Profile.setName(self.name)
  self.stage = "role"
end

-- the D-pad editor: up/down step the letter under the cursor, left/right
-- move it (right past the end adds a letter, up to the cartridge's seven)
function CoopNewGame:nameKey(op)
  local e = self.nameEdit
  if not e then return end
  local Profile = require("src.coop.CoopProfile")
  local buf = e.buf
  if op == "up" or op == "down" then
    local ch = buf:sub(e.pos, e.pos)
    ch = Profile.step(ch ~= "" and ch or " ", op == "up" and 1 or -1)
    e.buf = buf:sub(1, e.pos - 1) .. ch .. buf:sub(e.pos + 1)
  elseif op == "left" then
    e.pos = math.max(1, e.pos - 1)
  elseif op == "right" then
    if e.pos < #buf then
      e.pos = e.pos + 1
    elseif #buf < Profile.MAX then
      e.buf = buf .. "A"
      e.pos = #e.buf
    end
  elseif op == "erase" then
    if #buf > 0 then
      e.buf = buf:sub(1, -2)
      e.pos = math.max(1, math.min(e.pos, #e.buf))
    end
  end
end

-- THE HOST'S INVITE CODE, typed or pasted instead of the twelve digits
-- (CoopNet.inviteCode).  While one is typed, the keyboard is the code's.
function CoopNewGame:onTextInput(text)
  if self.stage == "name" and self.nameEdit and type(text) == "string" then
    local Profile = require("src.coop.CoopProfile")
    local e = self.nameEdit
    for ch in text:upper():gmatch("[A-Z0-9 ]") do
      if #e.buf < Profile.MAX then e.buf = e.buf .. ch end
    end
    e.pos = math.max(1, #e.buf)
    return
  end
  if self.stage ~= "codeEntry" or type(text) ~= "string" then return end
  local clean = text:upper():gsub("[^%w%-]", "")
  if #self.code + #clean <= 24 then self.code = self.code .. clean end
end

function CoopNewGame:openJoin()
  self.errorMsg = nil
  self.pickIndex, self.pickScroll = 1, 1
  self.stage = "joinPick"
end

function CoopNewGame:connectTo(ip, port)
  self.errorMsg = nil
  self.hubHosting, self.hubJoining = nil, nil
  self.ip = ip
  self.port = tonumber(port) or self.port
  if CoopManager.join(self.ip, self.port) then
    CoopNet.rememberHost(self.ip, self.port)
    self.stage = "connecting"
    return true
  end
  self.errorMsg = (CoopManager.net and CoopManager.net.error) or "FAILED TO CONNECT"
  return false
end

function CoopNewGame:roleRows()
  local selfRef = self
  local rows = {
    { id = "host", label = "HOST", run = function()
      selfRef.errorMsg = nil
      selfRef.hubHosting, selfRef.hubJoining = nil, nil
      if CoopManager.host(selfRef.port) then
        selfRef.stage = "connecting"
      else
        selfRef.errorMsg = (CoopManager.net and CoopManager.net.error) or "FAILED TO HOST"
      end
    end },
  }
  local okH, CoopHub = pcall(require, "src.coop.CoopHub")
  if okH and CoopHub and CoopHub.available and CoopHub.available() then
    rows[#rows + 1] = { id = "hubHost", label = "HOST ONLINE", run = function()
      selfRef.errorMsg = nil
      selfRef.hubJoining = nil
      if CoopHub.host(selfRef.game, selfRef.port) then
        selfRef.hubHosting = true
        selfRef.stage = "hubHost"
      else
        selfRef.errorMsg = CoopHub.error or "FAILED TO HOST"
      end
    end }
  end
  rows[#rows + 1] = { id = "join", label = "JOIN", run = function()
    selfRef:openJoin()
  end }
  rows[#rows + 1] = { id = "port", label = "PORT " .. tostring(selfRef.port), run = function()
    selfRef.portEdit = portDigits(selfRef.port)
    selfRef.portPos = 5
    selfRef.errorMsg = nil
    selfRef.stage = "portEntry"
  end }
  rows[#rows + 1] = { id = "storySync", label = "STORY SYNC " .. onOff(CoopManager.storySync), run = function()
    CoopManager.setRule("storySync", not CoopManager.storySync)
  end }
  return rows
end

function CoopNewGame:joinRows()
  local selfRef = self
  local rows = {}
  for _, h in ipairs(CoopNet.recentHosts()) do
    rows[#rows + 1] = { label = h.ip, ip = h.ip, port = h.port, run = function()
      selfRef:connectTo(h.ip, h.port)
    end }
  end
  rows[#rows + 1] = { label = "TYPE THE IP", run = function()
    selfRef.errorMsg = nil
    selfRef.stage = "ipEntry"
  end }
  rows[#rows + 1] = { label = "TYPE A CODE", run = function()
    selfRef.code, selfRef.errorMsg = "", nil
    selfRef.stage = "codeEntry"
  end }
  return rows
end

function CoopNewGame:onKeyPressed(key)
  -- typing a name: the keyboard is the name's, not the buttons'
  if self.stage == "name" and self.nameEdit then
    if key == "backspace" then
      self:nameKey("erase")
    elseif key == "return" or key == "kpenter" then
      self:confirmName()
    elseif key == "escape" then
      if self.name ~= "" then self.nameEdit = nil end
    elseif key == "up" or key == "down" or key == "left" or key == "right" then
      self:nameKey(key)
    end
    return
  end
  if self.stage ~= "codeEntry" then
    require("src.core.Input"):keypressed(key)
    return
  end
  local k = love and love.keyboard
  local ctrl = k and k.isDown and (k.isDown("lctrl") or k.isDown("rctrl") or k.isDown("lgui") or k.isDown("rgui"))
  if key == "backspace" then
    self.code = self.code:sub(1, -2)
  elseif key == "return" or key == "kpenter" then
    self:submitCode()
  elseif key == "escape" then
    self.stage = "joinPick"
  elseif key == "v" and ctrl then
    local ok, clip = pcall(function() return love.system.getClipboardText() end)
    if ok and type(clip) == "string" then self.code = clip:upper():gsub("[^%w%-]", ""):sub(1, 24) end
  end
end

function CoopNewGame:submitCode()
  local okH, CoopHub = pcall(require, "src.coop.CoopHub")
  if okH and CoopHub and CoopHub.isGameCode and CoopHub.isGameCode(self.code) then
    local ok, why = CoopHub.join(self.game, self.code)
    if not ok then self.errorMsg = why or "WRONG CODE" return end
    self.errorMsg = nil
    self.hubHosting = nil
    self.hubJoining = true
    self.stage = "connecting"
    return
  end
  local ip, port = CoopNet.parseInviteCode(self.code)
  if not ip then
    self.errorMsg = "WRONG CODE"
    return
  end
  if not self:connectTo(ip, port) then
    self.stage = "joinPick"
  end
end

function CoopNewGame:leave()
  if self.hubJoining or self.hubHosting then
    pcall(function() require("src.coop.CoopHub").cancel() end)
    self.hubJoining = nil
    self.hubHosting = nil
  end
  if CoopManager.lobby == self then CoopManager.lobby = nil end
end

function CoopNewGame:exit()
  self:leave()
end

function CoopNewGame:resetToRole(err)
  self.partnerReady = false
  self.localReady = false
  self.timeSyncAsked = false
  self.hubHosting = nil
  self.hubJoining = nil
  self.errorMsg = err
  self.stage = "role"
end

-- Lobby-only messages are consumed; everything else (hello, positions...)
-- still reaches CoopManager's own handlers.
function CoopNewGame:onNetMessage(msg)
  if msg.type == "coop_newgame_ready" then
    self.partnerReady = true
    pcall(Sound.play, self.game.data, "Recovery")
    if self.stage == "confirm" and self.localReady then self:startGame() end
    return true
  elseif msg.type == "coop_newgame_cancel" then
    self.partnerReady = false
    if self.stage == "confirm" then self.errorMsg = "PARTNER NOT READY" end
    return true
  elseif msg.type == "coop_start_game" then
    CoopLog.sync("START_GAME", "Partner launched the game; following")
    if self.stage == "confirm" then self:startGame() end
    return true
  elseif msg.type == "coop_pos" then
    -- the partner is already walking around: drop straight in
    if self.stage == "confirm" and self.mode == "continue" then self:startGame() end
    return false
  elseif msg.type == "net_disconnect" then
    if self.stage ~= "role" and self.stage ~= "ipEntry" then
      local net = CoopManager.net
      self:resetToRole((net and net.error) or CoopManager.lastLinkError or "DISCONNECTED")
    end
    return false
  end
  return false
end

function CoopNewGame:enterConfirm()
  self.stage = "confirm"
  -- partnerReady is kept: their READY can arrive in the same frame as the
  -- handshake that brings us here
  self.localReady = false
  self.errorMsg = nil
  pcall(Sound.play, self.game.data, "Menu")

  local localTz = (CoopManager.net and CoopManager.net.timezone) or CoopNet.detectTimezone()
  local partnerTz = CoopManager.partner.timezone
  -- Red / Blue / Yellow have no clock to share
  local okV, GameVersion = pcall(require, "src.core.GameVersion")
  if okV and GameVersion.isGen1() then partnerTz = nil end
  if partnerTz then
    local diffSec = (partnerTz.offsetSec or 0) - (localTz.offsetSec or 0)
    if math.abs(diffSec) >= 1800 then
      self.tzDiff = diffSec
      self.timeSyncAsked = true
      -- each side reads its own time first: the guest's line used to put
      -- the host's clock under "H" and their own under "P2"
      self.localTimeStr, self.partnerTimeStr = localTz.timeStr or "12:00", partnerTz.timeStr or "12:00"
      -- default: everyone plays on the host's clock
      if CoopManager.isHost then CoopManager.chooseTimeMode("host") end
    end
  end

  if CoopManager.partner.inWorld and self.mode == "continue" then
    self:startGame()
  end
end

function CoopNewGame:update(dt)
  dt = dt or 0.016
  self.timer = self.timer + dt
  CoopManager.lobby = self
  self.timeSynced = CoopManager.timeMode == "host" or CoopManager.timeMode == "guest"

  if self.stage == "connecting" then
    local net = CoopManager.net
    if CoopManager.connected then
      self.hubJoining = nil
      self:enterConfirm()
      if self.started then return end
    elseif self.hubJoining then
      local CoopHub = require("src.coop.CoopHub")
      if CoopHub.state == "failed" then
        local err = CoopHub.error
        CoopHub.cancel()
        self.hubJoining = nil
        self:resetToRole(err or "CONNECTION FAILED")
      end
    elseif not net or net.closed then
      self:resetToRole((net and net.error) or CoopManager.lastLinkError or "CONNECTION FAILED")
    end
  elseif self.stage == "hubHost" then
    if CoopManager.connected then
      self.hubHosting = nil
      self:enterConfirm()
      if self.started then return end
    else
      local okH, CoopHub = pcall(require, "src.coop.CoopHub")
      if okH and CoopHub and CoopHub.state == "failed" then
        local err = CoopHub.error
        CoopHub.cancel()
        self:resetToRole(err or "FAILED TO HOST")
      end
    end
  elseif self.stage == "confirm" and not CoopManager.isConnected() then
    local st = CoopManager.net and CoopManager.net.state
    if st ~= CoopNet.STATE.RECONNECTING then
      self:resetToRole((CoopManager.net and CoopManager.net.error) or "DISCONNECTED")
    end
  end

  local input = self.game.input
  if not input then return end

  if self.stage == "name" then
    if self.nameEdit then
      for _, d in ipairs({ "up", "down", "left", "right" }) do
        if input:wasPressed(d) then
          self:nameKey(d)
          pcall(Sound.play, self.game.data, "Menu")
        end
      end
      if input:wasPressed("a") or input:wasPressed("start") then
        pcall(Sound.play, self.game.data, "Menu")
        self:confirmName()
      elseif input:wasPressed("b") then
        pcall(Sound.play, self.game.data, "Menu")
        -- B erases, as on the cartridge's name screen; with nothing left
        -- and a name to go back to, it stops editing
        if #self.nameEdit.buf > 0 then
          self:nameKey("erase")
        elseif self.name ~= "" then
          self.nameEdit = nil
        end
      end
    elseif input:wasPressed("a") or input:wasPressed("start") then
      pcall(Sound.play, self.game.data, "Menu")
      self:confirmName()
    elseif input:wasPressed("select") then
      pcall(Sound.play, self.game.data, "Menu")
      self:editName()
    elseif input:wasPressed("b") then
      pcall(Sound.play, self.game.data, "Menu")
      self:leave()
      self.game.stack:pop()
    end

  elseif self.stage == "role" then
    local rows = self:roleRows()
    if self.roleCursor < 1 or self.roleCursor > #rows then self.roleCursor = 1 end
    if input:wasPressed("down") then
      self.roleCursor = (self.roleCursor % #rows) + 1
      pcall(Sound.play, self.game.data, "Menu")
    elseif input:wasPressed("up") then
      self.roleCursor = ((self.roleCursor - 2) % #rows) + 1
      pcall(Sound.play, self.game.data, "Menu")
    elseif input:wasPressed("a") then
      pcall(Sound.play, self.game.data, "Menu")
      local row = rows[self.roleCursor]
      if row and row.run then row.run() end
    elseif input:wasPressed("b") then
      pcall(Sound.play, self.game.data, "Menu")
      self.stage = "name"
    end

  elseif self.stage == "joinPick" then
    local rows = self:joinRows()
    if (tonumber(self.pickIndex) or 1) < 1 or (tonumber(self.pickIndex) or 1) > #rows then self.pickIndex = 1 end
    if input:wasPressed("down") then
      self.pickIndex = (self.pickIndex % #rows) + 1
      pcall(Sound.play, self.game.data, "Menu")
    elseif input:wasPressed("up") then
      self.pickIndex = ((self.pickIndex - 2) % #rows) + 1
      pcall(Sound.play, self.game.data, "Menu")
    elseif input:wasPressed("b") then
      pcall(Sound.play, self.game.data, "Menu")
      self.stage = "role"
    elseif input:wasPressed("a") then
      pcall(Sound.play, self.game.data, "Menu")
      local row = rows[self.pickIndex]
      if row and row.run then row.run() end
    end

  elseif self.stage == "portEntry" then
    local d = self.portEdit or portDigits(self.port)
    self.portEdit = d
    if input:wasPressed("b") then
      pcall(Sound.play, self.game.data, "Menu")
      self.errorMsg = nil
      self.stage = "role"
    elseif input:wasPressed("up") then
      d[self.portPos] = (d[self.portPos] + 1) % 10
      pcall(Sound.play, self.game.data, "Menu")
    elseif input:wasPressed("down") then
      d[self.portPos] = (d[self.portPos] + 9) % 10
      pcall(Sound.play, self.game.data, "Menu")
    elseif input:wasPressed("left") then
      self.portPos = math.max(1, self.portPos - 1)
      pcall(Sound.play, self.game.data, "Menu")
    elseif input:wasPressed("right") then
      self.portPos = math.min(5, self.portPos + 1)
      pcall(Sound.play, self.game.data, "Menu")
    elseif input:wasPressed("a") or input:wasPressed("start") then
      pcall(Sound.play, self.game.data, "Menu")
      local port = tonumber(table.concat(d)) or CoopNet.DEFAULT_PORT
      if port < 1024 or port > 65534 then
        self.errorMsg = "PORT 1024 TO 65534"
      else
        self.port, self.errorMsg = port, nil
        self.stage = "role"
      end
    end

  elseif self.stage == "hubHost" then
    if input:wasPressed("b") then
      pcall(Sound.play, self.game.data, "Menu")
      pcall(function() require("src.coop.CoopHub").cancel() end)
      self:resetToRole(nil)
    end

  elseif self.stage == "codeEntry" then
    if input:wasPressed("b") then
      self.stage = "joinPick"
    elseif input:wasPressed("a") or input:wasPressed("start") then
      self:submitCode()
    end

  elseif self.stage == "ipEntry" then
    if input:wasPressed("b") then
      pcall(Sound.play, self.game.data, "Menu")
      self.stage = "joinPick"
    elseif input:wasPressed("select") then
      pcall(Sound.play, self.game.data, "Menu")
      self.code, self.errorMsg = "", nil
      self.stage = "codeEntry"
    elseif input:wasPressed("up") then
      self.addr[self.addrPos] = (self.addr[self.addrPos] + 1) % 10
      pcall(Sound.play, self.game.data, "Menu")
    elseif input:wasPressed("down") then
      self.addr[self.addrPos] = (self.addr[self.addrPos] - 1 + 10) % 10
      pcall(Sound.play, self.game.data, "Menu")
    elseif input:wasPressed("left") then
      self.addrPos = math.max(1, self.addrPos - 1)
      pcall(Sound.play, self.game.data, "Menu")
    elseif input:wasPressed("right") then
      self.addrPos = math.min(12, self.addrPos + 1)
      pcall(Sound.play, self.game.data, "Menu")
    elseif input:wasPressed("a") or input:wasPressed("start") then
      pcall(Sound.play, self.game.data, "Menu")
      local octets = {}
      for i = 1, 4 do
        local base = (i - 1) * 3
        octets[i] = math.min(255, self.addr[base + 1] * 100
                                  + self.addr[base + 2] * 10
                                  + self.addr[base + 3])
      end
      self:connectTo(table.concat(octets, "."), self.port)
    end

  elseif self.stage == "connecting" then
    if input:wasPressed("select") and CoopManager.isHost then
      self.addrPick = (self.addrPick or 0) + 1
      pcall(Sound.play, self.game.data, "Menu")
    end
    if input:wasPressed("b") then
      pcall(Sound.play, self.game.data, "Menu")
      if self.hubJoining then
        pcall(function() require("src.coop.CoopHub").cancel() end)
        self.hubJoining = nil
      end
      CoopManager.disconnect()
      self:resetToRole(nil)
    end

  elseif self.stage == "confirm" then
    if input:wasPressed("select") and self.timeSyncAsked then
      pcall(Sound.play, self.game.data, "Menu")
      CoopManager.chooseTimeMode(self.timeSynced and "off" or "host")
    elseif input:wasPressed("a") then
      pcall(Sound.play, self.game.data, "Menu")
      self.localReady = not self.localReady
      if self.localReady then
        CoopManager.net:send({ type = "coop_newgame_ready" })
        if self.partnerReady then
          self:startGame()
        end
      else
        CoopManager.net:send({ type = "coop_newgame_cancel" })
      end
    elseif input:wasPressed("b") then
      pcall(Sound.play, self.game.data, "Menu")
      -- a link is not dropped by one stray B: the second one, within 3 s
      if not (self.quitAsk and self.timer - self.quitAsk <= 3) then
        self.quitAsk = self.timer
        return
      end
      self.quitAsk = nil
      CoopManager.net:send({ type = "coop_newgame_cancel" })
      CoopManager.disconnect()
      self:resetToRole(nil)
    end
    if self.quitAsk and self.timer - self.quitAsk > 3 then self.quitAsk = nil end
  end
end

function CoopNewGame:startGame()
  if self.started then return end
  self.started = true
  self:leave()

  local tag = (self.mode == "continue") and "CONTINUE_GAME" or "NEW_GAME"
  local desc = (self.mode == "continue") and "Continue Co-op Game" or "New Co-op Game"
  CoopLog.sync(tag, "Starting synchronized " .. desc)
  CoopManager.isLinkedSession = true

  if CoopManager.net and not CoopManager.net.closed then
    CoopManager.net:send({ type = "coop_start_game", mode = self.mode })
    CoopManager.net:flush()
  end

  local top = self.game.stack:top()
  if top == self then
    self.game.stack:pop()
  else
    CoopManager.removeState(self.game, self)
  end
  local startCb = self.onStartGame or self.onStartNewGame
  if startCb then
    startCb()
  end
  if self.game and self.game.save then
    self.game.save.coopLinked = true
    self.game.save.coopPartner = CoopManager.partner.name or "PARTNER"
    CoopManager.syncTrainerName(self.game)
  end
end

-- Every line here fits the 18 text columns inside a full-width box
-- (x 8..152); the old layout ran past the border and over the footer.
local function fit(text, n)
  -- translated, then cut to n letters (not bytes: an accent is two)
  return require("src.coop.CoopI18n").fit(text, n)
end

function CoopNewGame:draw()
  clearGB()

  Font.drawBox(0, 0, 20, 3)
  local title = (self.mode == "continue") and "CONTINUE CO-OP" or "NEW CO-OP GAME"
  local tW = Font.width and Font.width(title) or (#title * 8)
  Font.draw(title, math.max(8, math.floor((160 - tW) / 2)), 8)

  Font.drawBox(0, 3, 20, 11)
  Font.drawBox(0, 14, 20, 4)
  local footer

  if self.stage == "name" then
    Font.draw("YOUR NAME:", 8, 32)
    local e = self.nameEdit
    local shown = e and e.buf or self.name
    Font.draw(shown, 24, 48)
    if e then
      local blink = math.floor(self.timer * 3) % 2 == 0
      if blink then Font.drawCode(DOWN_ARROW, 24 + (e.pos - 1) * 8, 56) end
      Font.draw("TYPE IT, OR", 8, 70)
      Font.draw("UP/DOWN: LETTER", 8, 82)
      Font.draw("B: ERASE", 8, 96)
      footer = "A:DONE"
    else
      Font.draw("YOUR PARTNER", 8, 70)
      Font.draw("SEES THIS NAME.", 8, 82)
      Font.draw("SELECT: CHANGE IT", 8, 96)
      footer = "A:OK  B:BACK"
    end

  elseif self.stage == "role" then
    local rows = self:roleRows()
    if self.roleCursor < 1 or self.roleCursor > #rows then self.roleCursor = 1 end
    Font.draw("SELECT ROLE:", 8, 32)
    -- five rows (HOST, HOST ONLINE, JOIN, PORT, STORY SYNC) at 11 px end
    -- at y 96, above the box's bottom border (104)
    local pitch = #rows >= 5 and 11 or 12
    for i, r in ipairs(rows) do
      Font.draw(fit(r.label, 16), 24, 44 + (i - 1) * pitch)
    end
    Font.drawCode(CURSOR, 12, 44 + (self.roleCursor - 1) * pitch)
    footer = "A:SELECT  B:BACK"

  elseif self.stage == "joinPick" then
    local rows = self:joinRows()
    if (tonumber(self.pickIndex) or 1) < 1 or (tonumber(self.pickIndex) or 1) > #rows then self.pickIndex = 1 end
    Font.draw("JOIN WHO?", 8, 32)
    local first = self.pickScroll or 1
    if self.pickIndex < first then first = self.pickIndex end
    if self.pickIndex > first + 4 then first = self.pickIndex - 4 end
    self.pickScroll = first
    for i = first, math.min(#rows, first + 4) do
      Font.draw(fit(rows[i].label, 16), 24, 44 + (i - first) * 11)
    end
    Font.drawCode(CURSOR, 12, 44 + (self.pickIndex - first) * 11)
    if first + 4 < #rows then Font.drawCode(DOWN_ARROW, 144, 88) end
    footer = "A:OK  B:BACK"

  elseif self.stage == "portEntry" then
    Font.draw("CO-OP PORT", 8, 32)
    for i, d in ipairs(self.portEdit or {}) do
      local x = 48 + (i - 1) * 12
      Font.draw(tostring(d), x, 52)
      if i == self.portPos then Font.drawCode(DOWN_ARROW, x, 60) end
    end
    Font.draw("HOST AND JOIN ON", 8, 76)
    Font.draw("THIS UDP PORT.", 8, 86)
    footer = "A:OK  B:BACK"

  elseif self.stage == "hubHost" then
    local okH, CoopHub = pcall(require, "src.coop.CoopHub")
    local code = okH and CoopHub and CoopHub.code or nil
    local status = okH and CoopHub and CoopHub.status or ""
    local dots = string.rep(".", math.floor(self.timer * 2) % 4)
    Font.draw("HOST ONLINE", 8, 32)
    if code then
      Font.draw("YOUR CODE:", 8, 44)
      local cut = #code
      if cut > 18 then
        cut = 0
        for i = 1, 18 do if code:sub(i, i) == "-" then cut = i end end
        if cut == 0 then cut = 18 end
      end
      Font.draw(fit(code:sub(1, cut), 18), 8, 54)
      if #code > cut then Font.draw(fit(code:sub(cut + 1), 18), 8, 64) end
      Font.draw(fit(tostring(status), 18), 8, 76)
      Font.draw("YOUR FRIEND TYPES", 8, 88)
      Font.draw("IT IN JOIN, CODE.", 8, 96)
    else
      Font.draw("GETTING A CODE" .. dots, 8, 48)
      Font.draw(fit(tostring(status), 18), 8, 68)
      Font.draw("PLEASE WAIT", 8, 96)
    end
    footer = "B:CANCEL"

  elseif self.stage == "ipEntry" then
    Font.draw("HOST IP:", 8, 32)
    for i = 1, 12 do
      local octet = math.floor((i - 1) / 3)
      local x = 16 + (i - 1) * 9 + octet * 6
      Font.draw(tostring(self.addr[i]), x, 48)
      if i == self.addrPos then
        Font.drawCode(DOWN_ARROW, x, 56)
      end
    end
    for octet = 1, 3 do
      Font.draw(".", 16 + octet * 33 - 6, 48)
    end
    Font.draw("PORT: " .. self.port, 8, 72)
    Font.draw("UP/DOWN: DIGIT", 8, 88)
    Font.draw("SELECT: A CODE", 8, 96)
    footer = "A:JOIN  B:BACK"

  elseif self.stage == "codeEntry" then
    local blink = math.floor(self.timer * 2) % 2 == 0
    Font.draw("HOST'S CODE:", 8, 32)
    local shown = (self.code or "") .. (blink and "_" or "")
    if #shown <= 16 then
      Font.draw(shown, 16, 48)
    else
      local cut = 0
      for i = 1, 18 do if shown:sub(i, i) == "-" then cut = i end end
      if cut == 0 then cut = 18 end
      Font.draw(fit(shown:sub(1, cut), 18), 8, 44)
      Font.draw(fit(shown:sub(cut + 1), 18), 8, 54)
    end
    Font.draw("TYPE THE CODE,", 8, 72)
    Font.draw("CTRL-V PASTES IT.", 8, 80)
    footer = "ENTER:OK  ESC:BACK"

  elseif self.stage == "connecting" then
    local dots = string.rep(".", math.floor(self.timer * 2) % 4)
    if CoopManager.isHost then
      -- every address a guest could reach: ZeroTier, Tailscale, Radmin,
      -- Hamachi, WireGuard, the home network (SELECT steps through them)
      local list = CoopNet.addresses()
      local pick = list[((self.addrPick or 0) % math.max(1, #list)) + 1] or { name = "LAN", ip = CoopNet.lanIP() }
      Font.draw("WAITING GUEST" .. dots, 8, 32)
      -- the box's last text row is y=96 (its border starts at 104)
      Font.draw(fit(pick.name .. " IP:", 18), 8, 48)
      Font.draw(fit(pick.ip, 18), 8, 56)
      if #list > 1 then
        Font.draw(fit(string.format("SELECT: %d MORE", #list - 1), 18), 8, 72)
      end
      Font.draw("CODE: " .. tostring(CoopNet.inviteCode(pick.ip, self.port) or "?"), 8, 88)
      Font.draw("PORT: " .. self.port, 8, 96)
    elseif self.hubJoining then
      local CoopHub = require("src.coop.CoopHub")
      Font.draw("JOIN ONLINE", 8, 32)
      Font.draw(dots, 8, 40)
      Font.draw(fit(tostring(CoopHub.status or "REACHING THE HOST"), 18), 8, 56)
      Font.draw("PLEASE WAIT", 8, 96)
    else
      Font.draw("CONNECTING" .. dots, 8, 32)
      Font.draw("TO:", 8, 48)
      Font.draw(fit(self.ip, 18), 8, 56)
      Font.draw("PORT: " .. self.port, 8, 72)
      Font.draw("PLEASE WAIT", 8, 96)
    end
    footer = "B:CANCEL"

  elseif self.stage == "confirm" then
    local pName = fit(CoopManager.partner.name or "PARTNER", 7)
    local myName = fit(getLocalPlayerName(self.game), 7)
    Font.draw("LINKED:", 8, 32)
    Font.draw(myName .. " & " .. pName, 8, 40)
    if self.timeSyncAsked then
      Font.draw(fit(string.format("YOU %s P2 %s", self.localTimeStr or "12:00", self.partnerTimeStr or "12:00"), 18), 8, 56)
      Font.draw(fit("SELECT: CLOCK " .. (self.timeSynced and "ONE" or "OWN"), 18), 8, 64)
    else
      Font.draw("SAVE LINKED TO", 8, 56)
      Font.draw("THIS PARTNER", 8, 64)
    end
    Font.draw("YOU: " .. (self.localReady and "READY!" or "PRESS A"), 8, 80)
    Font.draw("P2:  " .. (self.partnerReady and "READY!" or "WAITING"), 8, 96)
    footer = self.quitAsk and "B AGAIN: QUIT" or "A:READY  B:QUIT"
  end

  if self.errorMsg then
    -- the reason in full, and what to do about it: in the box's two text
    -- rows (120 and 128) where the footer would be -- a third row at 136
    -- is the border
    require("src.coop.CoopMenu").drawError(self.errorMsg, self.port, 8, 120, 2)
  elseif footer then
    Font.draw(footer, 8, 120)
  end
  love.graphics.setColor(1, 1, 1, 1)
end

require("src.coop.CoopTouch").bind(CoopNewGame, "lobby")

return CoopNewGame
