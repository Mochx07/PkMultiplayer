-- DISCORD AND AFK (nightly.2, src/coop/CoopDiscord.lua).
package.path = "./?.lua;./?/init.lua;" .. package.path

local T = require("tests.modkit")
T.fixtures.fresh()
local CoopManager = require("src.coop.CoopManager")
local CD = require("src.coop.CoopDiscord")
local CoopNet = require("src.coop.CoopNet")
require("src.coop.CoopLog").enabled = false

local joined = {}
local shown = {}
package.loaded["src.core.DiscordPresence"] = { setJoinCode = function(code, kind, size, max)
  shown[#shown + 1] = { code = code, kind = kind, size = size, max = max }
end }
local sent = {}
CoopManager.net = { port = 7777, closed = false, send = function(_, m) sent[#sent + 1] = m end }
CoopManager.isHost = true
CoopManager.connected = false
CoopNet.bestIP = function() return "100.101.7.9", true, "TAILSCALE" end

CD.refresh(true)
local last = shown[#shown]
T.check(last and last.kind == "coop" and last.code == CoopNet.inviteCode("100.101.7.9", 7777) and last.size == 1,
        "hosting: the invite code is offered on Discord, party 1/2")
CoopManager.connected = true
CoopManager.partner.name = "DUKEY"
CoopManager.partner.caps = { afk = true }
CD.refresh(false)
T.check(shown[#shown].size == 2, "linked: the party shows 2/2")

local act = { details = "ROUTE 29", state = "Exploring the overworld", assets = { large_image = "logo" } }
CoopManager.discordDecorate(act, {})
T.check(act.state == "Co-op with DUKEY", "the activity says with whom (" .. act.state .. ")")
CD.lastInput = -1000
sent = {}
CD.setAfk(true)
act = { assets = {} }
CoopManager.discordDecorate(act, {})
T.check(act.state:find("AFK") and act.assets.small_text == "AFK", "AFK on Discord")
T.check(sent[1] and sent[1].type == "coop_afk" and sent[1].afk == true, "...and the partner is told")
CD.onInput()
T.check(not CD.afk and sent[2] and sent[2].afk == false, "a key: back, and the partner is told")
CoopManager.handlers.coop_afk(nil, { afk = true })
T.check(CoopManager.partner.afk == true, "the partner's AFK is kept for the Zzz over them")

-- a friend's click
CoopManager.connected = false
local realJoin = CoopManager.join
CoopManager.join = function(ip, port) joined[#joined + 1] = ip .. ":" .. tostring(port) return true end
T.check(CD.onJoinRequested({ kind = "c", code = CoopNet.inviteCode("100.101.7.9", 7777) }) and joined[1] == "100.101.7.9:7777",
        "a Discord join click dials the host")
T.check(not CD.onJoinRequested({ kind = "m", code = "ABCD" }), "an online-match click is the engine's, not ours")

-- visitor mode on Discord Rich Presence
do
  local CoopVisit = require("src.coop.CoopVisit")
  local savedNet, savedHost, savedConn = CoopManager.net, CoopManager.isHost, CoopManager.connected
  local savedServer, savedClient = CoopVisit.server, CoopVisit.client

  -- 1) Visiting a host's world (before and after host name arrives)
  CoopManager.net, CoopManager.isHost, CoopManager.connected = nil, false, false
  CoopVisit.server = nil
  CoopVisit.client = { linked = true, welcomed = true, hostName = nil }
  local beforeCount = #shown
  CD.refresh(false)
  T.check(#shown > beforeCount, "entering visitor mode triggers a Discord presence refresh")
  local vAct = { details = "ROUTE 29", state = "Exploring the overworld", assets = {} }
  CoopManager.discordDecorate(vAct, {})
  T.check(vAct.state == "Visiting a world" and vAct.assets.small_text == "PkMultiplayer (Visitor)",
          "visitor before host name: 'Visiting a world' (" .. tostring(vAct.state) .. ")")

  CoopVisit.client.hostName = "MOCHX"
  beforeCount = #shown
  CD.refresh(false)
  T.check(#shown > beforeCount, "learning the host's name triggers another presence refresh")
  vAct = { details = "ROUTE 29", state = "Exploring the overworld", assets = {} }
  CoopManager.discordDecorate(vAct, {})
  T.check(vAct.state == "Visiting MOCHX", "visitor with host name: 'Visiting MOCHX' (" .. tostring(vAct.state) .. ")")

  -- visitor + AFK
  CD.setAfk(true)
  vAct = { details = "ROUTE 29", state = "Exploring the overworld", assets = {} }
  CoopManager.discordDecorate(vAct, {})
  T.check(vAct.state == "Visiting MOCHX - AFK" and vAct.assets.small_text == "AFK",
          "visitor AFK combines cleanly (" .. tostring(vAct.state) .. ")")
  CD.setAfk(false)

  -- 2) Hosting with visitors & Co-op with visitors
  CoopVisit.client = nil
  CoopManager.net = { port = 7777, closed = false, send = function() end }
  CoopManager.isHost = true
  CoopManager.connected = false
  CoopVisit.server = { visitors = { a = { name = "ASH" } } }
  local hAct = { assets = {} }
  CoopManager.discordDecorate(hAct, {})
  T.check(hAct.state == "Hosting co-op (1 visitor)", "hosting with 1 visitor (" .. tostring(hAct.state) .. ")")

  CoopManager.connected = true
  CoopManager.partner.name = "DUKEY"
  CoopVisit.server = { visitors = { a = { name = "ASH" }, b = { name = "MISTY" } } }
  local cAct = { assets = {} }
  CoopManager.discordDecorate(cAct, {})
  T.check(cAct.state == "Co-op with DUKEY (+2 visitors)", "co-op with 2 visitors (" .. tostring(cAct.state) .. ")")

  -- leaving visitor mode clears visitor status
  CoopVisit.server, CoopVisit.client = nil, nil
  CoopManager.net, CoopManager.isHost, CoopManager.connected = nil, false, false
  local idleAct = { state = "Exploring the overworld", assets = {} }
  CoopManager.discordDecorate(idleAct, {})
  T.check(idleAct.state == "Exploring the overworld", "after leaving visitor mode, presence returns to vanilla")

  CoopVisit.server, CoopVisit.client = savedServer, savedClient
  CoopManager.net, CoopManager.isHost, CoopManager.connected = savedNet, savedHost, savedConn
end

CoopManager.join = realJoin
T.finish("Discord and AFK")
