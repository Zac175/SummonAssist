-- ============================================================================
-- Core.lua  —  SummonAssist v1.4.0
-- WoW Classic warlock summoning coordination
-- ============================================================================

local addonName    = "SummonAssist"
local ADDON_PREFIX = "SummonAssist"

-- Classic Era 1.14+ moved these globals into C_ChatInfo.
-- Shim both so the rest of the file never needs to care.
local RawSendAddonMessage = SendAddonMessage or function(prefix, msg, channel, target)
    if target then
        return C_ChatInfo.SendAddonMessage(prefix, msg, channel, target)
    else
        return C_ChatInfo.SendAddonMessage(prefix, msg, channel)
    end
end
-- Every addon whisper we send is recorded here so the "No player named 'X' is
-- currently playing." error for an offline target can be hidden from chat.
local recentAddonWhispers = {}
local WHISPER_ERR_WINDOW  = 15
-- Debug tracer (/sa trace): prints every outgoing addon message with its caller.
local SA_TRACE, SA_TRACE_N = false, 0
SendAddonMessage = function(prefix, msg, channel, target)
    if prefix == "SummonAssist" then
        if channel == "WHISPER" and target then
            local base = tostring(target):match("^([^%-]+)") or tostring(target)
            recentAddonWhispers[base:lower()] = GetTime()
        end
        if SA_TRACE then
            SA_TRACE_N = SA_TRACE_N + 1
            local where = (debugstack(2, 2, 0) or ""):gsub("Interface[/\\]AddOns[/\\]SummonAssist[/\\]", ""):gsub("\n", " <- ")
            print(("|cffff8800SA#%d|r %s %s [%s] %s"):format(SA_TRACE_N, channel or "?", target or "", (msg or ""):sub(1, 24), where))
        end
    end
    return RawSendAddonMessage(prefix, msg, channel, target)
end

-- Hide the offline-target error for names we just addon-whispered. Only the chat
-- display is filtered; the CHAT_MSG_SYSTEM event itself still reaches the addon.
do
    local pat = (ERR_CHAT_PLAYER_NOT_FOUND_S or "No player named '%s' is currently playing.")
    pat = pat:gsub("[%^%$%(%)%.%[%]%*%+%-%?]", "%%%0")   -- escape magic chars
    pat = "^" .. pat:gsub("%%s", "(.-)") .. "$"             -- %s -> name capture
    local function Filter(_, _, msg)
        local name = msg and msg:match(pat)
        if not name then return false end
        local t = recentAddonWhispers[name:lower()]
        if t and (GetTime() - t) <= WHISPER_ERR_WINDOW then return true end
        return false
    end
    if ChatFrame_AddMessageEventFilter then
        ChatFrame_AddMessageEventFilter("CHAT_MSG_SYSTEM", Filter)
    end
end
if not RegisterAddonMessagePrefix then
    RegisterAddonMessagePrefix = function(prefix)
        return C_ChatInfo.RegisterAddonMessagePrefix(prefix)
    end
end

-- ConvertToRaid moved around across Classic versions — try every known path
if not ConvertToRaid then
    if C_PartyInfo and C_PartyInfo.ConvertToRaid then
        ConvertToRaid = function() C_PartyInfo.ConvertToRaid() end
    elseif C_PartyInfo and C_PartyInfo.RequestConvertToRaid then
        ConvertToRaid = function() C_PartyInfo.RequestConvertToRaid() end
    end
end
if not SetRaidSubgroup and C_PartyInfo and C_PartyInfo.SetRaidSubgroup then
    SetRaidSubgroup = function(idx, grp) C_PartyInfo.SetRaidSubgroup(idx, grp) end
end
if not InviteUnit and C_PartyInfo and C_PartyInfo.InviteUnit then
    InviteUnit = function(name) C_PartyInfo.InviteUnit(name) end
end

local SS = {}
_G.SummonAssist  = SS
SS.version = "1.0.3"

-- ─── Class colours ───────────────────────────────────────────────────────────
SS.CLASS_COLORS = {
    WARRIOR={r=0.78,g=0.61,b=0.43}, PALADIN={r=0.96,g=0.55,b=0.73},
    HUNTER ={r=0.67,g=0.83,b=0.45}, ROGUE  ={r=1.00,g=0.96,b=0.41},
    PRIEST ={r=1.00,g=1.00,b=1.00}, SHAMAN ={r=0.00,g=0.55,b=0.95},
    MAGE   ={r=0.41,g=0.80,b=0.94}, WARLOCK={r=0.58,g=0.51,b=0.79},
    DRUID  ={r=1.00,g=0.49,b=0.04},
}

-- ─── The palette: the charcoal of Readycheck's and ZacUI's windows ─────────────
-- Window 0.110, cards 0.150, controls 0.160; white at a low alpha for rows
-- and rules; gold is the accent (hover edges, ticks, the header's line),
-- never a title.
local COLORS = {
    ui = {
        windowBackground    = {r=0.110,g=0.110,b=0.110,a=0.97},
        elementBackground   = {r=0.160,g=0.160,b=0.160,a=1.00},
        cardBackground      = {r=0.150,g=0.150,b=0.150,a=1.00},
        borderNormal        = {r=0.00,g=0.00,b=0.00,a=1.00},
        borderHover         = {r=0.85,g=0.65,b=0.25,a=1.00},
        borderSelected      = {r=0.85,g=0.65,b=0.25,a=1.00},
        accentGold          = {r=0.85,g=0.65,b=0.25,a=0.60},
        headerBackground    = {r=0.140,g=0.140,b=0.140,a=1.00},
        headerText          = {r=1.00,g=1.00,b=1.00,a=1.00},
        rowHover            = {r=1.00,g=1.00,b=1.00,a=0.06},
        rule                = {r=1.00,g=1.00,b=1.00,a=0.07},
        handle              = {r=1.00,g=1.00,b=1.00,a=0.25},
    },
    buttons = {
        normalBackground    = {r=0.165,g=0.165,b=0.165,a=1.00},
        hoverBackground     = {r=0.215,g=0.215,b=0.215,a=1.00},
        pressedBackground   = {r=0.090,g=0.090,b=0.090,a=1.00},
        disabledBackground  = {r=0.120,g=0.120,b=0.120,a=0.60},
        configuredBackground= {r=0.14,g=0.22,b=0.16,a=1.00},
        configuredHover     = {r=0.17,g=0.27,b=0.19,a=1.00},
        closeNormal         = {r=0.90,g=0.20,b=0.20,a=1.00},
        closeHover          = {r=0.90,g=0.30,b=0.30,a=1.00},
        xNormal             = {r=0.70,g=0.70,b=0.70,a=1.00},
    },
    text = {
        normal        = {r=0.90,g=0.90,b=0.90,a=1.00},
        gray          = {r=0.60,g=0.60,b=0.60,a=1.00},
        green         = {r=0.50,g=0.80,b=0.50,a=1.00},
        buttonNormal  = {r=0.90,g=0.90,b=0.90,a=1.00},
        buttonHover   = {r=1.00,g=1.00,b=0.90,a=1.00},
        buttonDisabled= {r=0.50,g=0.50,b=0.50,a=1.00},
        buttonActive  = {r=0.70,g=0.90,b=0.70,a=1.00},
        menuNormal    = {r=0.90,g=0.90,b=0.90,a=1.00},
        menuSelected  = {r=0.70,g=0.90,b=0.70,a=1.00},
    },
    checkbox = {
        background = {r=0.160,g=0.160,b=0.160,a=1.00},
        checkmark  = {r=0.85,g=0.65,b=0.25,a=1.00},
    },
    dropdown = {
        background = {r=0.150,g=0.150,b=0.150,a=0.98},
        itemHover  = {r=0.24,g=0.21,b=0.14,a=1.00},
        arrow      = {r=0.80,g=0.65,b=0.35,a=1.00},
    },
    scrollbar = {
        track               = {r=0.08,g=0.08,b=0.08,a=0.80},
        thumb               = {r=1.00,g=1.00,b=1.00,a=0.27},
        arrowBackground     = {r=0.12,g=0.12,b=0.12,a=1.00},
        arrowBackgroundHover= {r=0.18,g=0.18,b=0.18,a=1.00},
        arrow               = {r=0.70,g=0.70,b=0.70,a=1.00},
    },
    sidebar = {
        background         = {r=0.095,g=0.095,b=0.095,a=1.00},
        buttonNormal       = {r=0.150,g=0.150,b=0.150,a=1.00},
        buttonHover        = {r=0.215,g=0.215,b=0.215,a=1.00},
        buttonSelected     = {r=0.14,g=0.22,b=0.16,a=1.00},
        selectionIndicator = {r=0.35,g=0.70,b=0.40,a=1.00},
    },
}

function SS:GetColor(cat, key)
    return (COLORS[cat] and COLORS[cat][key]) or {r=0.5,g=0.5,b=0.5,a=1}
end
function SS:SetColor(cat, key, r, g, b, a)
    if not COLORS[cat] then COLORS[cat] = {} end
    COLORS[cat][key] = {r=r, g=g, b=b, a=a or 1}
end

-- ─── LibSharedMedia ──────────────────────────────────────────────────────────
SS.LSM = nil
function SS:GetLSM() return self.LSM end

-- A LibSharedMedia font whose file is not in this client (another
-- language's font: the library lists them on every client) makes SetFont
-- raise "Invalid font asset ... file not found". Each path is tried once,
-- on a string of its own that nothing shows; one that does not load is
-- left out of the font list and is never put on a text.
local fontLoads, fontProbeHost = {}, nil
function SS:FontLoads(path)
    if type(path) ~= "string" or path == "" then return false end
    local v = fontLoads[path]
    if v == nil then
        if not fontProbeHost then
            fontProbeHost = CreateFrame("Frame")
            fontProbeHost:Hide()
        end
        local probe = fontProbeHost:CreateFontString(nil, "BACKGROUND")
        local ok, set = pcall(probe.SetFont, probe, path, 12, "")
        v = (ok and set ~= false and probe:GetFont() ~= nil) and true or false
        fontLoads[path] = v
    end
    return v
end

-- A font on a text, falling back to the game's own when the file does not
-- load. Returns true when the asked font is the one that went on.
function SS:SafeSetFont(fs, path, size, flags)
    if self:FontLoads(path) then
        local ok, set = pcall(fs.SetFont, fs, path, size, flags)
        if ok and set ~= false then return true end
    end
    pcall(fs.SetFont, fs, STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", size, flags)
    return false
end

function SS:GetAvailableFonts()
    local lsm = self:GetLSM()
    if lsm then
        local l = lsm:List("font")
        if l and #l > 0 then
            local out = {}
            for _, name in ipairs(l) do
                if self:FontLoads(lsm:Fetch("font", name)) then out[#out + 1] = name end
            end
            if #out > 0 then return out end
        end
    end
    return {"Friz Quadrata TT","Arial Narrow","Morpheus","Skurri"}
end

function SS:GetFontPath(name)
    local lsm = self:GetLSM()
    if lsm and name then local p = lsm:Fetch("font", name); if p then return p end end
    local b = {
        ["Friz Quadrata TT"] = "Fonts\\FRIZQT__.TTF",
        ["Arial Narrow"]      = "Fonts\\ARIALN.TTF",
        ["Morpheus"]          = "Fonts\\MORPHEUS.TTF",
        ["Skurri"]            = "Fonts\\SKURRI.TTF",
    }
    return (name and b[name]) or "Fonts\\FRIZQT__.TTF"
end

function SS:GetAvailableTextures()
    local lsm = self:GetLSM()
    if lsm then local l = lsm:List("statusbar"); if l and #l > 0 then return l end end
    return {"Blizzard","Smooth","Solid"}
end

function SS:GetTexturePath(name)
    name = name or (self.db and self.db.appearance and self.db.appearance.texture)
    local lsm = self:GetLSM()
    if lsm and name then local p = lsm:Fetch("statusbar", name); if p then return p end end
    return "Interface\\Buttons\\WHITE8X8"
end

function SS:GetButtonTexture() return self:GetTexturePath() end

-- ─── Font system ─────────────────────────────────────────────────────────────
function SS:GetCurrentFontPath()
    return self:GetFontPath(self.db and self.db.appearance and self.db.appearance.font)
end
function SS:GetCurrentFontFlags()
    return (self.db and self.db.appearance and self.db.appearance.fontFlags) or "OUTLINE"
end
function SS:GetCurrentFontSize(base)
    local sz = (self.db and self.db.appearance and self.db.appearance.fontSize) or 12
    if base then return math.max(6, base + (sz - 12)) end
    return sz
end
function SS:ApplyCustomFont(fs, size, outline)
    self:SafeSetFont(fs, self:GetCurrentFontPath(), self:GetCurrentFontSize(size),
                     outline or self:GetCurrentFontFlags())
end
function SS:CreateFontString(parent, layer, _, size)
    local fs = parent:CreateFontString(nil, layer or "OVERLAY")
    self:ApplyCustomFont(fs, size or 12)
    if not self.trackedFonts then self.trackedFonts = {} end
    table.insert(self.trackedFonts, {fs=fs, size=(size or 12)})
    return fs
end
function SS:UpdateAllFonts()
    for _, e in ipairs(self.trackedFonts or {}) do
        if e.fs and e.fs.SetFont then self:ApplyCustomFont(e.fs, e.size) end
    end
    local tp = self:GetTexturePath()
    for _, t in ipairs(self.trackedTextures or {}) do
        if t and t.SetTexture then t:SetTexture(tp) end
    end
end
function SS:SetFont(name)
    if not self.db then return end
    if not self.db.appearance then self.db.appearance = {} end
    self.db.appearance.font = name; self:UpdateAllFonts()
end
function SS:SetTexture(name)
    if not self.db then return end
    if not self.db.appearance then self.db.appearance = {} end
    self.db.appearance.texture = name; self:UpdateAllFonts()
end

function SS:DebugPrint() end
function SS:Print(msg) print("|cff9370DBSummonAssist|r " .. tostring(msg)) end

SS.trackedFonts    = {}
SS.trackedTextures = {}

-- ─── Saved data defaults ─────────────────────────────────────────────────────
SS.DB_DEFAULTS = {
    summonQueue   = {},   -- {name=string, done=bool}
    savedPeople   = {},   -- {name, role="warlock"|"clicker"|"main", group=1-8}
    windowWidth   = 620,
    windowHeight  = 540,
    appearance    = {font=nil, fontSize=12, fontFlags="OUTLINE", texture=nil},
    inviteKeyword      = "",  -- empty = accept signals from roster members; set a word = only accept matching keyword
    acceptAllInvites   = false, -- opt-in: auto-accept EVERY group invite, signal or not (old behaviour)
    autoSync           = true, -- broadcast saved people when joining a group
    autoRequestInvite  = true, -- clickers/summoners ask online mains for an invite on login
    trustedCharacters  = {},   -- character names allowed to sync their roster to you
}

-- ─── Runtime state ───────────────────────────────────────────────────────────
SS.raidMembers   = {}
SS.warlocks      = {}
SS.pendingAccepts = {}
SS.pendingInvites = {}
local autoSyncPending = false
local lastAutoSync    = 0

-- Cache player identity at load — these never change during a session
-- (UnitName/UnitClass are safe to call at module level after ADDON_LOADED)
local playerName, playerClass
local autoSortPending = false
-- Bulk invite queue: set by Inv All in UI, processed on GROUP_ROSTER_UPDATE
SS.bulkInviteQueue = nil

-- ─── Group detection ─────────────────────────────────────────────────────────
-- GetNumPartyMembers/GetNumRaidMembers are unreliable in some Classic builds.
-- UnitExists("party1") / UnitExists("raid1") is always accurate.
local function GroupChannel()
    if UnitExists("raid1")  then return "RAID"  end
    if UnitExists("party1") then return "PARTY" end
    return nil
end
-- Expose so UI.lua can call it
function SS:GetGroupChannel() return GroupChannel() end

-- ─── Events ──────────────────────────────────────────────────────────────────
local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("RAID_ROSTER_UPDATE")
events:RegisterEvent("CHAT_MSG_SYSTEM")
events:RegisterEvent("CHAT_MSG_ADDON")
pcall(function() events:RegisterEvent("PLAYER_LOGIN") end)
pcall(function() events:RegisterEvent("PARTY_INVITE_REQUEST") end)
pcall(function() events:RegisterEvent("GROUP_ROSTER_UPDATE") end)
pcall(function() events:RegisterEvent("PARTY_MEMBERS_CHANGED") end)
pcall(function() events:RegisterEvent("CHAT_MSG_PARTY") end)
pcall(function() events:RegisterEvent("CHAT_MSG_PARTY_LEADER") end)
pcall(function() events:RegisterEvent("CHAT_MSG_RAID") end)
pcall(function() events:RegisterEvent("CHAT_MSG_RAID_LEADER") end)

events:SetScript("OnEvent", function(_, event, arg1, arg2, _, arg4)
    if event == "ADDON_LOADED" and arg1 == addonName then
        SS:OnLoad()
    elseif event == "PLAYER_LOGIN" then
        -- Pull the latest roster + groups from trusted characters shortly after login,
        -- then (if we're a clicker/summoner) ask any online mains to invite us.
        C_Timer.After(2, function() SS:SyncWithTrusted() end)
        C_Timer.After(4, function() SS:RequestInviteFromMains() end)
    elseif event == "RAID_ROSTER_UPDATE"
        or event == "PARTY_MEMBERS_CHANGED"
        or event == "GROUP_ROSTER_UPDATE" then
        SS:UpdateRoster()
        SS:ScheduleAutoSync()
        SS:ScheduleAutoSort()
        SS:ProcessBulkInviteQueue()
    elseif event == "CHAT_MSG_SYSTEM" then
        SS:ParseSysMsg(arg1)
    elseif event == "CHAT_MSG_ADDON" then
        if arg1 == ADDON_PREFIX then
            local msgType, payload = arg2:match("^([^|]+)|?(.*)$")
            if msgType == "INVITE_INCOMING" then
                SS:HandleInviteSignal(payload or "", arg4)
            elseif msgType == "SYNC_REQUEST" then
                SS:RespondToSyncRequest(arg4)
            elseif msgType == "INVITE_REQUEST" then
                SS:HandleInviteRequest(arg4)
            elseif msgType == "SUMMON_CLAIMED" then
                -- Another warlock has started summoning this person — clear from our popup
                if payload and payload ~= "" and arg4 ~= playerName then
                    SS:WarlockPopupRemove(payload)
                end
            else
                SS:ReceiveSyncMessage(arg2, arg4)
            end
        end
    elseif event == "PARTY_INVITE_REQUEST" then
        SS:HandleInvite(arg1)
    elseif event == "CHAT_MSG_PARTY"
        or event == "CHAT_MSG_PARTY_LEADER"
        or event == "CHAT_MSG_RAID"
        or event == "CHAT_MSG_RAID_LEADER" then
        SS:HandleChatTrigger123(arg1, arg2)
    end
end)

-- ─── Init ────────────────────────────────────────────────────────────────────
function SS:OnLoad()
    if LibStub then
        local ok, lib = pcall(LibStub, "LibSharedMedia-3.0")
        if ok and lib then self.LSM = lib end
    end

    if RegisterAddonMessagePrefix then
        RegisterAddonMessagePrefix(ADDON_PREFIX)
    end

    -- Cache once — never changes during a session
    playerName  = UnitName("player")
    local _, pc = UnitClass("player")
    playerClass = pc

    SummonAssistDB = SummonAssistDB or {}
    for k, v in pairs(self.DB_DEFAULTS) do
        if SummonAssistDB[k] == nil then
            SummonAssistDB[k] = (type(v) == "table") and {} or v
        end
    end
    SummonAssistDB.appearance = SummonAssistDB.appearance or {}
    for k, v in pairs(self.DB_DEFAULTS.appearance) do
        if SummonAssistDB.appearance[k] == nil then SummonAssistDB.appearance[k] = v end
    end
    self.db = SummonAssistDB

    -- Migrate old data: remove deprecated fields if present
    self.db.knownNames     = nil
    self.db.manualWarlocks = nil
    self.db.pairs          = nil
    self.db.autoAccept     = nil

    self:UpdateRoster()
    -- The login line, once per version: on the first login after an
    -- install or an update, on any character of the account, then it stays
    -- out of the chat (SummonAssistDB.loginLinesVersion).
    if self.db.loginLinesVersion ~= self.version then
        self.db.loginLinesVersion = self.version
        local lsmNote = self.LSM and "|cff44bb44LSM active|r"
                                 or "|cffaaaaaarequires LibSharedMedia-3.0|r"
        print("|cff9370DBSummonAssist|r v" .. self.version .. " - /sa   " .. lsmNote)
    end
end

-- ─── Roster ──────────────────────────────────────────────────────────────────
function SS:UpdateRoster()
    self.raidMembers = {}
    self.warlocks    = {}

    local function Add(name, cls, sg, online)
        if not name then return end
        local m = {name=name, class=cls or "UNKNOWN", subgroup=sg or 1, online=(online ~= false)}
        table.insert(self.raidMembers, m)
        if cls == "WARLOCK" then table.insert(self.warlocks, m) end
    end

    local channel = GroupChannel()
    local inRaid = (channel == "RAID")
    if inRaid then
        for i = 1, 40 do
            if not UnitExists("raid"..i) then break end
            local name, _, sg, _, _, cls, _, online = GetRaidRosterInfo(i)
            Add(name, cls, sg, online)
        end
    else
        for i = 0, 4 do
            local u = (i == 0) and "player" or ("party" .. i)
            if UnitExists(u) then
                local _, cls = UnitClass(u)
                Add(UnitName(u), cls, 1, (i == 0) or (UnitIsConnected and UnitIsConnected(u)))
            end
        end
    end

    self:UIRefresh()
end

-- ─── Summon detection ────────────────────────────────────────────────────────
function SS:ParseSysMsg(msg)
    if not msg then return end
    local name = msg:match("^(.+) has been summoned%.")
    if name then self:MarkSummoned(name) end
end

-- ─── Summon queue ────────────────────────────────────────────────────────────
function SS:QueueAdd(name)
    if not name or name == "" then return end
    name = self:Normalize(name)
    local q = self.db.summonQueue
    for _, e in ipairs(q) do
        if e.name:lower() == name:lower() then return end
    end
    table.insert(q, {name=name, done=false})
    self:UIRefresh()
end

function SS:QueueAddAllOffline()
    for _, m in ipairs(self.raidMembers) do
        if not m.online then self:QueueAdd(m.name) end
    end
end

function SS:QueueRemove(name)
    local q = self.db.summonQueue
    for i, e in ipairs(q) do
        if e.name:lower() == name:lower() then
            table.remove(q, i); self:UIRefresh(); return
        end
    end
end

function SS:ToggleDone(name)
    for _, e in ipairs(self.db.summonQueue) do
        if e.name:lower() == name:lower() then
            e.done = not e.done; self:UIRefresh(); return
        end
    end
end

function SS:MarkSummoned(name)
    -- Remove from queue entirely — they've been summoned, no need to linger
    self:QueueRemove(name)
    -- Also clear from the warlock popup if present
    self:WarlockPopupRemove(name)
end

function SS:QueueClearDone()
    local q = self.db.summonQueue
    for i = #q, 1, -1 do if q[i].done then table.remove(q, i) end end
    self:UIRefresh()
end

function SS:QueueClearAll()
    self.db.summonQueue = {}; self:UIRefresh()
end

-- ─── Chat "123" queue detection ──────────────────────────────────────────────
-- Detects "123" in party/raid chat, adds the sender to the summon queue,
-- and (if we are a warlock) pops up the mini summon UI.

function SS:HandleChatTrigger123(msg, sender)
    if not msg or not sender or sender == "" then return end
    -- Only react to bare "123" (allow leading/trailing whitespace)
    if not msg:match("^%s*123%s*$") then return end
    -- Queue and popup are warlock-only — non-warlocks have no summon capability
    if playerClass ~= "WARLOCK" then return end
    -- Ignore our own messages (use cached name — no API call per message)
    local senderBase = sender:match("^([^%-]+)") or sender
    if playerName and senderBase:lower() == playerName:lower() then return end
    -- Normalise to Firstname capitalisation
    local name = senderBase:sub(1,1):upper() .. senderBase:sub(2):lower()
    self:QueueAdd(name)
    self:Print("|cff9982c7" .. name .. " is requesting a summon (123)|r")
    self:WarlockPopupAdd(name)
end

-- ─── Warlock summon mini-popup ────────────────────────────────────────────────
-- A compact floating frame listing everyone who typed "123".
-- Left-click a row (or press T) → target that player.
-- Right-click a row (or press S) → target + begin Ritual of Summoning.
-- × button → dismiss that entry from the popup (does NOT remove from queue).

SS.warlockPopupPending = {}

function SS:WarlockPopupAdd(name)
    if not name or name == "" then return end
    for _, n in ipairs(self.warlockPopupPending) do
        if n:lower() == name:lower() then return end
    end
    table.insert(self.warlockPopupPending, name)
    self:WarlockPopupRefresh()
end

function SS:WarlockPopupRemove(name)
    if not name then return end
    for i, n in ipairs(self.warlockPopupPending) do
        if n:lower() == name:lower() then
            table.remove(self.warlockPopupPending, i)
            self:WarlockPopupRefresh()
            return
        end
    end
end

function SS:WarlockPopupRefresh()
    if not self.warlockPopupFrame then
        self:WarlockPopupBuild()
    end
    self.warlockPopupFrame:DoRefresh()
end

function SS:WarlockPopupBuild()
    local ROW_H = 28
    local WIN_W = 260
    local HDR_H = 30
    local DISMISS_W = 22  -- matches SS.UI:CreateXCloseButton default

    -- ── Colour helpers (mirrors main UI palette) ──────────────────────────
    local function C(cat, key)
        local c = SS:GetColor(cat, key)
        return c.r, c.g, c.b, c.a or 1
    end
    local function Solid(parent, layer, r, g, b, a)
        local t = parent:CreateTexture(nil, layer or "BACKGROUND")
        t:SetTexture("Interface\\Buttons\\WHITE8X8")
        t:SetVertexColor(r, g, b, a or 1)
        return t
    end
    local function Lbl(parent, size, text, r, g, b, a)
        local fp = SS:GetCurrentFontPath()
        local fs = parent:CreateFontString(nil, "OVERLAY")
        SS:SafeSetFont(fs, fp, size or 11, SS:GetCurrentFontFlags())
        if text then fs:SetText(text) end
        if r    then fs:SetTextColor(r, g, b, a or 1) end
        return fs
    end
    local BT = "Interface\\Buttons\\WHITE8X8"

    -- ── Main frame ────────────────────────────────────────────────────────
    local f = CreateFrame("Frame", "SASummonPopup", UIParent, "BackdropTemplate")
    f:SetWidth(WIN_W)
    f:SetFrameStrata("HIGH")
    f:SetMovable(true); f:EnableMouse(true)
    f:SetBackdrop({bgFile=BT, edgeFile=BT, edgeSize=1})
    f:SetBackdropColor(C("ui", "windowBackground"))
    f:SetBackdropBorderColor(C("ui", "borderNormal"))
    f:SetPoint("CENTER", UIParent, "CENTER", 340, 80)

    -- Drag on header only (like main UI)
    -- ── Header ────────────────────────────────────────────────────────────
    local hdr = CreateFrame("Frame", nil, f, "BackdropTemplate")
    hdr:SetPoint("TOPLEFT",  f, "TOPLEFT",  1, -1)
    hdr:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
    hdr:SetHeight(HDR_H)
    hdr:SetMovable(true); hdr:EnableMouse(true)
    hdr:RegisterForDrag("LeftButton")
    hdr:SetScript("OnDragStart", function() f:StartMoving() end)
    hdr:SetScript("OnDragStop",  function() f:StopMovingOrSizing() end)
    hdr:SetBackdrop({bgFile=BT, edgeFile=BT, edgeSize=1})
    hdr:SetBackdropColor(C("ui", "headerBackground"))
    hdr:SetBackdropBorderColor(C("ui", "borderNormal"))

    -- Warlock icon
    local ico = hdr:CreateTexture(nil, "ARTWORK")
    ico:SetSize(18, 18)
    ico:SetPoint("LEFT", hdr, "LEFT", 8, 0)
    ico:SetTexture("Interface\\Icons\\ClassIcon_Warlock")
    ico:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    -- Title
    local titL = Lbl(hdr, 12, "Summon Requests", C("ui", "headerText"))
    titL:SetPoint("LEFT", ico, "RIGHT", 7, 0)

    -- Gold accent line at bottom of header (identical to main UI)
    local accentL = Solid(hdr, "ARTWORK", C("ui", "accentGold"))
    accentL:SetHeight(1)
    accentL:SetPoint("BOTTOMLEFT",  hdr, "BOTTOMLEFT",  0, 0)
    accentL:SetPoint("BOTTOMRIGHT", hdr, "BOTTOMRIGHT", 0, 0)

    -- Close-all button (top-right of header)
    local xAll = CreateFrame("Button", nil, hdr)
    xAll:SetSize(18, 18)
    xAll:SetPoint("RIGHT", hdr, "RIGHT", -5, 0)
    xAll:SetNormalTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Up")
    xAll:SetPushedTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Down")
    xAll:SetHighlightTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight")
    xAll:SetScript("OnClick", function()
        SS.warlockPopupPending = {}
        f:Hide()
    end)

    -- Hint line just below header
    local hintL = Lbl(f, 8, "|cff888866Left-click: Target     Right-click: Summon|r")
    hintL:SetPoint("TOPLEFT",  f, "TOPLEFT",  8, -(HDR_H + 6))
    hintL:SetPoint("TOPRIGHT", f, "TOPRIGHT", -8, -(HDR_H + 6))
    hintL:SetJustifyH("CENTER")
    local HINT_H = 18

    -- ── Summon announcements (non-protected — called from PostClick) ───────
    -- TargetUnit / CastSpellByName are handled via SecureActionButtonTemplate attributes.
    local function DoSummonAnnounce(capName)
        local zone = (GetRealZoneText and GetRealZoneText()) or "the summoning stone"
        -- Whisper the person being summoned
        pcall(SendChatMessage, "Summoning you to " .. zone .. ".", "WHISPER", nil, capName)
        -- Announce in raid/party so everyone knows
        local ch = GroupChannel()
        if ch then
            pcall(SendChatMessage, "Summoning " .. capName .. " to " .. zone .. ".", ch)
            -- Tell other warlocks this summon is claimed so they drop it from their popup
            pcall(SendAddonMessage, ADDON_PREFIX, "SUMMON_CLAIMED|" .. capName, ch)
        end
        -- Remove from our own popup immediately
        SS:WarlockPopupRemove(capName)
    end

    -- ── Row pool ──────────────────────────────────────────────────────────
    local rows = {}

    local function MakeRow()
        -- Row is a secure button: left-click = target, right-click = summon
        local row = CreateFrame("Button", nil, f, "SecureActionButtonTemplate,BackdropTemplate")
        row:SetHeight(ROW_H)
        row:SetBackdrop({bgFile=BT, edgeSize=0})
        row:SetBackdropColor(0, 0, 0, 0)
        -- Classic 1.15+: secure buttons fire per the ActionButtonUseKeyDown CVar
        -- (default = on key DOWN). Register both edges; the secure handler
        -- internally runs the action only on the edge matching the CVar.
        row:RegisterForClicks("AnyDown", "AnyUp")

        -- the same lift on hover as the main window's rows
        row:HookScript("OnEnter", function(s)
            s:SetBackdropColor(C("ui", "rowHover"))
        end)
        row:HookScript("OnLeave", function(s)
            s:SetBackdropColor(0, 0, 0, 0)
        end)

        -- Name label (full width minus the × button)
        row.nameL = Lbl(row, 12)
        row.nameL:SetPoint("LEFT",  row, "LEFT",  10, 0)
        row.nameL:SetPoint("RIGHT", row, "RIGHT", -(DISMISS_W + 8), 0)
        row.nameL:SetJustifyH("LEFT")
        row.nameL:SetWordWrap(false)

        -- × dismiss button — identical to main UI's X close button
        row.dBtn = SS.UI:CreateXCloseButton(row, DISMISS_W, nil)
        row.dBtn:SetPoint("RIGHT", row, "RIGHT", -6, 0)

        -- the same faint rule between rows as the main window
        local sep = Solid(row, "ARTWORK", C("ui", "rule"))
        sep:SetHeight(1)
        sep:SetPoint("BOTTOMLEFT",  row, "BOTTOMLEFT",  6, 0)
        sep:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -6, 0)

        return row
    end

    -- ── Refresh ───────────────────────────────────────────────────────────
    function f:DoRefresh()
        local pending = SS.warlockPopupPending
        if #pending == 0 then self:Hide(); return end

        -- Grow pool as needed
        while #rows < #pending do
            table.insert(rows, MakeRow())
        end

        -- Show/hide rows
        for i, row in ipairs(rows) do
            row:SetShown(i <= #pending)
        end

        local CONTENT_TOP = HDR_H + HINT_H + 2

        for i, name in ipairs(pending) do
            local row = rows[i]
            local yOff = -(CONTENT_TOP + (i-1)*ROW_H)
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT",  f, "TOPLEFT",  1, yOff)
            row:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, yOff)

            local nc = SS:GetColor("text", "normal")
            row.nameL:SetText(name)
            row.nameL:SetTextColor(nc.r, nc.g, nc.b, 1)

            -- Bind secure actions to current name
            local capName = name

            -- Left-click: target the player
            row:SetAttribute("type1", "target")
            row:SetAttribute("unit1", capName)

            -- Right-click: target + begin Ritual of Summoning
            row:SetAttribute("type2",      "macro")
            row:SetAttribute("macrotext2", "/target " .. capName .. "\n/cast Ritual of Summoning")

            -- PostClick: non-protected announcements (whisper, raid chat, addon msg)
            -- Fires on both down and up now — announce only on the edge the
            -- secure handler actually casts on (per ActionButtonUseKeyDown).
            row:SetScript("PostClick", function(_, button, down)
                if button ~= "RightButton" then return end
                local castOnDown = GetCVarBool and GetCVarBool("ActionButtonUseKeyDown")
                if (down and castOnDown) or (not down and not castOnDown) then
                    DoSummonAnnounce(capName)
                end
            end)

            -- Dismiss button
            row.dBtn:SetScript("OnClick", function()
                SS:WarlockPopupRemove(capName)
            end)

            -- Tooltip
            row:HookScript("OnEnter", function(s)
                GameTooltip:SetOwner(s, "ANCHOR_RIGHT")
                GameTooltip:SetText(capName, 1, 1, 1)
                GameTooltip:AddLine("Left-click  ->  Target", 0.8, 0.75, 1)
                GameTooltip:AddLine("Right-click  ->  Summon", 1, 0.55, 0.75)
                GameTooltip:AddLine("[x]  ->  Dismiss from list", 0.9, 0.45, 0.45)
                GameTooltip:Show()
            end)
            row:HookScript("OnLeave", function(s)
                GameTooltip:Hide()
            end)
        end

        -- Resize frame to fit all rows + header + hint
        local totalH = HDR_H + HINT_H + 2 + #pending * ROW_H + 6
        self:SetHeight(totalH)
        self:Show()
    end

    tinsert(UISpecialFrames, "SASummonPopup")
    f:Hide()
    SS.warlockPopupFrame = f
end
-- ─── Saved people ────────────────────────────────────────────────────────────
-- role = "warlock" | "clicker" | "main"
function SS:SavePerson(name, role)
    if not name or name == "" then return false, "Name required" end
    if role ~= "warlock" and role ~= "clicker" and role ~= "main" then
        return false, "Role must be warlock, clicker, or main"
    end
    name = self:Normalize(name)
    local sp = self.db.savedPeople
    for _, p in ipairs(sp) do
        if p.name:lower() == name:lower() then
            p.role = role; self:UIRefresh(); return true
        end
    end
    table.insert(sp, {name=name, role=role, group=1})
    self:UIRefresh(); return true
end

function SS:RemoveSavedPerson(name)
    local sp = self.db.savedPeople
    for i, p in ipairs(sp) do
        if p.name:lower() == name:lower() then
            table.remove(sp, i); self:UIRefresh(); return
        end
    end
end

function SS:SetPersonGroup(name, group)
    group = math.max(1, math.min(8, group))
    for _, p in ipairs(self.db.savedPeople) do
        if p.name:lower() == name:lower() then
            p.group = group; self:UIRefresh(); return
        end
    end
end

-- ─── Sort raid by roster groups ──────────────────────────────────────────────
-- ─── Automatic raid sorting ──────────────────────────────────────────────────
-- Assigns each sorted character a raid group (1-8) or the bench (group 0):
--   • Mains are packed from group 1 upward.
--   • Warlocks + clickers ("crew") fill the groups after the mains as summoning
--     cells — warlocks spread one per cell, clickers attached to a warlock cell.
--   • Characters whose names share a 3+ character prefix are kept together.
-- When in a raid, only the characters actually in the raid are sorted (everyone
-- else keeps their group), so present toons always claim the 40 slots ahead of
-- any absent ones. Out of a raid the whole saved roster is laid out as a preview,
-- capping at 40 (8×5) with the remainder benched (group 0). Returns the count
-- sorted. More than 40 present at once cannot happen — a raid holds 40.
function SS:AutoSort()
    local people = self.db.savedPeople
    if not people or #people == 0 then return 0 end

    local CAP, NG = 5, 8
    local function baseName(n) return (n:lower():gsub("%-.*$", "")) end
    local function prefixLen(a, b)
        local m, n = math.min(#a, #b), 0
        while n < m and a:byte(n + 1) == b:byte(n + 1) do n = n + 1 end
        return n
    end

    -- Decide who gets sorted. In a raid: only its members (present toons claim the
    -- 40 slots; everyone else is left untouched). Otherwise: the whole roster.
    local toSlot = {}
    if UnitExists("raid1") then
        local present = {}
        for i = 1, 40 do
            if not UnitExists("raid" .. i) then break end
            local rn = UnitName("raid" .. i)
            if rn then present[baseName(rn)] = true end
        end
        for i = 1, #people do
            if present[baseName(people[i].name)] then toSlot[#toSlot + 1] = i end
        end
    else
        for i = 1, #people do toSlot[#toSlot + 1] = i end
    end
    if #toSlot == 0 then return 0 end

    -- Cluster a list of person-indices by shared name prefix (alts together).
    local function buildClusters(idx)
        table.sort(idx, function(a, b) return baseName(people[a].name) < baseName(people[b].name) end)
        local out, cur = {}, nil
        for k = 1, #idx do
            local pi = idx[k]
            if cur and prefixLen(baseName(people[pi].name), baseName(people[idx[k - 1]].name)) >= 3 then
                table.insert(cur, pi)
            else
                cur = { pi }; table.insert(out, cur)
            end
        end
        return out
    end

    local size, locks = {}, {}
    for g = 1, NG do size[g], locks[g] = 0, 0 end
    local function place(pi, g)
        people[pi].group = g
        if g >= 1 then
            size[g] = size[g] + 1
            if people[pi].role == "warlock" then locks[g] = locks[g] + 1 end
        end
    end

    -- split the sorted set into mains and crew (warlocks + clickers)
    local mainsIdx, crewIdx = {}, {}
    for _, i in ipairs(toSlot) do
        if people[i].role == "main" then mainsIdx[#mainsIdx + 1] = i else crewIdx[#crewIdx + 1] = i end
    end

    -- Pass 1 — mains packed from group 1 (keeping a cluster whole when it fits)
    local g = 1
    local function placeMain(pi)
        while g <= NG and size[g] >= CAP do g = g + 1 end
        place(pi, g <= NG and g or 0)
    end
    for _, c in ipairs(buildClusters(mainsIdx)) do
        local room = (g <= NG) and (CAP - size[g]) or 0
        if g <= NG and #c <= CAP and #c > room and size[g] > 0 then g = g + 1 end
        for _, pi in ipairs(c) do placeMain(pi) end
    end
    local mainsLastGroup = 0
    for gg = 1, NG do if size[gg] > 0 then mainsLastGroup = gg end end

    -- Pass 2 — crew as summoning cells in the groups after the mains
    local crew = buildClusters(crewIdx)
    for _, c in ipairs(crew) do
        c.hasLock, c.hasClicker = false, false
        for _, pi in ipairs(c) do
            local r = people[pi].role
            if r == "warlock" then c.hasLock = true elseif r == "clicker" then c.hasClicker = true end
        end
        c.rank = c.hasLock and 0 or 1
    end
    table.sort(crew, function(a, b)
        if a.rank ~= b.rank then return a.rank < b.rank end
        return #a > #b
    end)

    -- score a group for a role; groups at/under the mains' last group carry a large
    -- penalty so crew only backfills there when no later group has room.
    local function roleScore(role, gg)
        local s
        if role == "warlock" then s = locks[gg] * 1000 + size[gg]                       -- spread warlocks
        elseif role == "clicker" then s = (locks[gg] >= 1 and 0 or 1) * 1000 + size[gg]  -- attach to a warlock cell
        else s = size[gg] end
        if gg <= mainsLastGroup then s = s + 100000 end
        return s
    end

    for _, c in ipairs(crew) do
        local crole = c.hasLock and "warlock" or (c.hasClicker and "clicker" or "main")
        local best, bestScore
        for gg = 1, NG do
            if size[gg] + #c <= CAP then
                local s = roleScore(crole, gg)
                if not bestScore or s < bestScore then best, bestScore = gg, s end
            end
        end
        if best then
            for _, pi in ipairs(c) do place(pi, best) end
        else
            -- cluster won't fit any single group: place members individually, bench if full
            for _, pi in ipairs(c) do
                local b2, bs2
                for gg = 1, NG do
                    if size[gg] < CAP then
                        local s = roleScore(people[pi].role, gg)
                        if not bs2 or s < bs2 then b2, bs2 = gg, s end
                    end
                end
                place(pi, b2 or 0)
            end
        end
    end

    return #toSlot
end

-- SetRaidSubgroup is protected during combat; calling it then triggers
-- ADDON_ACTION_BLOCKED (even inside pcall). Defer the sort until combat ends.
local combatDeferFrame = CreateFrame("Frame")
combatDeferFrame:SetScript("OnEvent", function(f)
    f:UnregisterEvent("PLAYER_REGEN_ENABLED")
    if GroupChannel() == "RAID" then SS:SortByRoster() end
end)

function SS:SortByRoster()
    local moved, errors = 0, {}

    self:AutoSort()  -- auto cluster + summoning balance runs first, every sort

    if not SetRaidSubgroup then
        return 0, {"SetRaidSubgroup is nil - API not available on this client."}
    end

    if InCombatLockdown() then
        combatDeferFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
        return 0, {"In combat - moving raid members is blocked by Blizzard. Sorting will run when combat ends."}
    end

    local channel = GroupChannel()
    if channel ~= "RAID" then
        return 0, {"Not in a raid (currently: " .. tostring(channel) .. ")."}
    end

    local nameToIndex = {}
    for i = 1, 40 do
        if not UnitExists("raid"..i) then break end
        local rname = GetRaidRosterInfo(i)
        if rname then nameToIndex[rname:lower()] = i end
    end

    for _, p in ipairs(self.db.savedPeople) do
        if InCombatLockdown() then
            -- combat started mid-sort; finish the rest after combat
            combatDeferFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
            table.insert(errors, "Combat started - remaining moves deferred until combat ends.")
            break
        end
        local idx = nameToIndex[p.name:lower()]
        local grp = p.group or 1
        if idx and grp >= 1 and grp <= 8 then
            local ok, err = pcall(SetRaidSubgroup, idx, grp)
            if ok then moved = moved + 1
            else table.insert(errors, "Could not move " .. p.name .. ": " .. tostring(err)) end
        else
            -- silently skip people not in the raid, or benched (group 0, over the 40 cap)
        end
    end

    C_Timer.After(0.5, function() SS:UpdateRoster() end)
    return moved, errors
end

-- ─── Addon message sync ──────────────────────────────────────────────────────

-- Strip realm suffix so "Player-Realm" and "Player" compare equal
local function BaseName(name)
    return (name or ""):match("^([^%-]+)") or (name or "")
end

function SS:ReceiveSyncMessage(msg, sender)
    if not msg then return end
    -- Only accept syncs from yourself or explicitly trusted characters
    if sender ~= playerName then
        local senderBase = BaseName(sender):lower()
        local trusted = false
        for _, name in ipairs(self.db.trustedCharacters or {}) do
            if BaseName(name):lower() == senderBase then trusted = true; break end
        end
        if not trusted then return end
    end
    local parts = {}
    for part in msg:gmatch("[^|]+") do table.insert(parts, part) end
    if parts[1] ~= "SYNC_PEOPLE" then return end

    -- Sender already passed the trust check above — full trust granted
    local added = 0
    for i = 2, #parts do
        local kw = parts[i]:match("^KEYWORD:(.*)$")
        if kw ~= nil then
            if (self.db.inviteKeyword or "") == "" and kw ~= "" then
                self.db.inviteKeyword = kw
                if SS.UpdateKeywordUI then SS.UpdateKeywordUI() end
            end
        else
            local pname, role, grp = parts[i]:match("^([^:]+):([^:]+):?(%d*)$")
            if pname and (role == "warlock" or role == "clicker" or role == "main") then
                local found = false
                for _, p in ipairs(self.db.savedPeople) do
                    if p.name:lower() == pname:lower() then
                        found = true
                        p.role  = role
                        p.group = tonumber(grp) or p.group or 1
                        break
                    end
                end
                if not found then
                    table.insert(self.db.savedPeople, {
                        name  = pname,
                        role  = role,
                        group = tonumber(grp) or 1,
                    })
                    added = added + 1
                end
            end
        end
    end

    self:UIRefresh()
end

-- Build the SYNC_PEOPLE message including the keyword
local function BuildSyncMsg(db)
    local parts = {"SYNC_PEOPLE"}
    table.insert(parts, "KEYWORD:" .. (db.inviteKeyword or ""))
    for _, p in ipairs(db.savedPeople) do
        table.insert(parts, p.name .. ":" .. p.role .. ":" .. (p.group or 1))
    end
    return table.concat(parts, "|")
end

-- Send a message, splitting across multiple packets if over 240 bytes
local function SendChunked(prefix, msg, channel, target)
    local MAX = 240
    local function Send(m)
        local ok, err
        if target then
            ok, err = pcall(SendAddonMessage, prefix, m, channel, target)
        else
            ok, err = pcall(SendAddonMessage, prefix, m, channel)
        end
        return ok, err
    end

    if #msg <= MAX then
        return Send(msg)
    end

    -- Split into chunks, each starting with SYNC_PEOPLE so receiver can parse any chunk
    local fields = {}
    for f in msg:gmatch("[^|]+") do
        if f ~= "SYNC_PEOPLE" then table.insert(fields, f) end
    end

    local chunk = "SYNC_PEOPLE"
    local delay = 0
    local firstErr
    for _, f in ipairs(fields) do
        local candidate = chunk .. "|" .. f
        if #candidate > MAX then
            -- flush current chunk
            local fchunk = chunk
            C_Timer.After(delay, function()
                local ok, err = Send(fchunk)
                if not ok and not firstErr then firstErr = err end
            end)
            delay = delay + 0.35
            chunk = "SYNC_PEOPLE|" .. f
        else
            chunk = candidate
        end
    end
    if chunk ~= "SYNC_PEOPLE" then
        local fchunk = chunk
        C_Timer.After(delay, function() Send(fchunk) end)
    end
    return true
end

-- Manual sync: try RAID → PARTY → whisper each person

function SS:ManualSync()
    local sp = self.db.savedPeople
    if #sp == 0 then self:Print("No saved people to sync."); return end
    local msg = BuildSyncMsg(self.db)

    local channel = GroupChannel()
    if channel then
        local ok, err = SendChunked(ADDON_PREFIX, msg, channel)
        if ok then
            lastAutoSync = GetTime()
            self:Print("Synced " .. #sp .. " people -> " .. channel .. ".")
            pcall(SendAddonMessage, ADDON_PREFIX, "SYNC_REQUEST", channel)
            return
        end
        self:Print("|cffff4444" .. channel .. " send error: " .. tostring(err) .. "|r")
    end

    -- Not in a group — whisper each saved person directly
    -- silent: whispering fallback
    for i, p in ipairs(sp) do
        C_Timer.After((i-1) * 0.4, function()
            local ok, err = SendChunked(ADDON_PREFIX, msg, "WHISPER", p.name)
            if not ok then
                SS:Print("|cffff4444Whisper to " .. p.name .. " failed: " .. tostring(err) .. "|r")
            end
        end)
    end
end

-- Auto-sync debounce on group join
function SS:ScheduleAutoSync()
    if not self.db or not self.db.autoSync then return end
    if autoSyncPending then return end
    if GetTime() - lastAutoSync < 20 then return end
    autoSyncPending = true
    C_Timer.After(3, function()
        autoSyncPending = false
        if not SS.db or not SS.db.autoSync then return end
        if #SS.db.savedPeople == 0 then return end
        local channel = GroupChannel()
        if not channel then return end
        -- Only broadcast outgoing — never auto-open the receive window
        local ok = SendChunked(ADDON_PREFIX, BuildSyncMsg(SS.db), channel)
        if ok then lastAutoSync = GetTime() end
    end)
end

-- Login-time sync through the trusted system. Whispers each trusted character to
-- both push our roster (groups included in the payload) and request theirs — the
-- recipient's RespondToSyncRequest whispers its roster back. This keeps the sort
-- (group assignments) consistent across all of your trusted characters without
-- needing to be in a group together. Trusted characters who are offline simply
-- never reply; failed whispers are ignored.
function SS:SyncWithTrusted()
    if not self.db then return end
    local trusted = self.db.trustedCharacters or {}
    if #trusted == 0 then return end
    local msg = (#self.db.savedPeople > 0) and BuildSyncMsg(self.db) or nil
    local mine = BaseName(playerName):lower()
    local i = 0
    for _, name in ipairs(trusted) do
        if name and name ~= "" and BaseName(name):lower() ~= mine then
            i = i + 1
            local target = name
            C_Timer.After((i - 1) * 0.4, function()
                if msg then SendChunked(ADDON_PREFIX, msg, "WHISPER", target) end
                pcall(SendAddonMessage, ADDON_PREFIX, "SYNC_REQUEST", "WHISPER", target)
            end)
        end
    end
end

-- ─── Bulk invite (Inv All) ───────────────────────────────────────────────────
local function TryConvertToRaid()
    if ConvertToRaid then ConvertToRaid()
    elseif C_PartyInfo and C_PartyInfo.ConvertToRaid then C_PartyInfo.ConvertToRaid()
    elseif C_PartyInfo and C_PartyInfo.RequestConvertToRaid then C_PartyInfo.RequestConvertToRaid()
    end
end

-- Spacing between successive invites. This mainly paces the addon-message
-- pre-invite signals (whisper throttle); the invites themselves follow fast.
local INVITE_SPACING = 0.1

-- Base names (lowercased) of everyone currently in our group.
local function CurrentGroupSet()
    local set = {}
    if UnitExists("raid1") then
        for i = 1, 40 do
            local u = "raid" .. i
            if not UnitExists(u) then break end
            local n = UnitName(u)
            if n then set[BaseName(n):lower()] = true end
        end
    else
        for i = 1, 4 do
            local u = "party" .. i
            if UnitExists(u) then
                local n = UnitName(u)
                if n then set[BaseName(n):lower()] = true end
            end
        end
    end
    return set
end

local function DoSortAfterDelay(count)
    C_Timer.After(count * INVITE_SPACING + 8, function()
        if GroupChannel() == "RAID" and UnitIsGroupLeader("player") then
            local moved, errs = SS:SortByRoster()
            if moved > 0 then
                SS:Print("|cff44bb44Sorted " .. moved .. " member(s) into groups.|r")
            end
            for _, e in ipairs(errs or {}) do SS:Print("|cffaaaaaa" .. e .. "|r") end
        end
    end)
end

-- Fire the pre-invite signal + invite for one name, after an optional delay.
local function FireInvite(name, delay)
    local function go()
        SS:SendInviteSignal(name)
        InviteUnit(name)
    end
    if delay and delay > 0 then C_Timer.After(delay, go) else go() end
end

function SS:StartBulkInvite(savedPeople)
    if not savedPeople or #savedPeople == 0 then
        self:Print("No saved people to invite."); return
    end

    local ch = GroupChannel()

    -- Permission gate: party invites need the leader; raid invites need leader or assist.
    if ch == "PARTY" and not UnitIsGroupLeader("player") then
        self:Print("|cffff4444Only the party leader can invite.|r"); return
    end
    if ch == "RAID" and not (UnitIsGroupLeader("player") or UnitIsGroupAssistant("player")) then
        self:Print("|cffff4444Only the raid leader or an assistant can invite.|r"); return
    end

    -- Skip ourselves and anyone already grouped with us.
    local grouped = CurrentGroupSet()
    local mine = BaseName(playerName or UnitName("player") or ""):lower()
    local names, skipped = {}, 0
    for _, p in ipairs(savedPeople) do
        local base = BaseName(p.name):lower()
        if base == mine then
            -- our own toon: never invite, never count
        elseif grouped[base] then
            skipped = skipped + 1
        else
            names[#names + 1] = p.name
        end
    end

    if #names == 0 then
        self:Print("Everyone saved is already in the group."); return
    end
    local note = (skipped > 0) and (" (" .. skipped .. " already here)") or ""
    self:Print("Inviting " .. #names .. " people..." .. note)

    if ch == "RAID" then
        -- Raid holds 40 and has no party cap — fire them all quickly.
        self.bulkInviteQueue = nil
        for i, name in ipairs(names) do FireInvite(name, (i-1) * INVITE_SPACING) end
        DoSortAfterDelay(#names)
        return
    end

    if ch == "PARTY" then
        -- Convert to raid first so the 5-man party cap never drops invites.
        self.bulkInviteQueue = nil
        TryConvertToRaid()
        C_Timer.After(0.5, function()
            for i, name in ipairs(names) do FireInvite(name, (i-1) * INVITE_SPACING) end
            DoSortAfterDelay(#names)
        end)
        return
    end

    -- Solo: fire all invites now. They queue as pending; as soon as the first
    -- person accepts, GROUP_ROSTER_UPDATE fires and ProcessBulkInviteQueue
    -- converts to raid — the rest are already pending and flow in automatically.
    self.bulkInviteQueue = names
    for i, name in ipairs(names) do FireInvite(name, (i-1) * INVITE_SPACING) end
    DoSortAfterDelay(#names + 3)
end

-- Invite a single person immediately (used by the per-row "Inv" button), so a
-- specific toon can be grabbed without waiting on the whole bulk sequence.
function SS:InviteOne(name)
    if not name or name == "" then return end
    -- In a full 5-man party, convert to raid first so the invite has room.
    if GroupChannel() == "PARTY" and UnitExists("party4") then
        TryConvertToRaid()
        C_Timer.After(0.5, function() FireInvite(name, 0) end)
    else
        FireInvite(name, 0)
    end
end

-- Called on GROUP_ROSTER_UPDATE. Only relevant in the solo→party→raid flow.
function SS:ProcessBulkInviteQueue()
    if not self.bulkInviteQueue then return end

    local ch = GroupChannel()
    if ch == "PARTY" or ch == "RAID" then
        -- Someone accepted — convert to raid. The pending invites WoW already
        -- has queued will be accepted into the raid automatically.
        self.bulkInviteQueue = nil
        TryConvertToRaid()
    end
end
function SS:ScheduleAutoSort()
    if autoSortPending then return end
    autoSortPending = true
    C_Timer.After(8, function()
        autoSortPending = false
        if GroupChannel() ~= "RAID" then return end
        if not UnitIsGroupLeader("player") then return end
        if #(SS.db and SS.db.savedPeople or {}) == 0 then return end
        SS:SortByRoster()
    end)
end

-- Respond to a SYNC_REQUEST
function SS:RespondToSyncRequest(sender)
    if not sender or #self.db.savedPeople == 0 then return end
    SendChunked(ADDON_PREFIX, BuildSyncMsg(self.db), "WHISPER", sender)
end

-- ─── Invite keyword system ───────────────────────────────────────────────────
-- Empty keyword  → auto-accept ALL invites (original behaviour).
-- Keyword set    → only auto-accept invites that include the matching keyword
--                  via the INVITE_INCOMING addon whisper sent by "Inv All".

-- Strip realm suffix so "Player-Realm" and "Player" compare equal
-- Whisper a pre-invite signal including our configured keyword to the target
function SS:SendInviteSignal(name)
    if not name or name == "" then return end
    local keyword = (self.db and self.db.inviteKeyword) or ""
    pcall(SendAddonMessage, ADDON_PREFIX, "INVITE_INCOMING|" .. keyword, "WHISPER", name)
end

-- Received INVITE_INCOMING from another SummonAssist user — check keyword then pre-approve
function SS:HandleInviteSignal(keyword, sender)
    if not sender then return end
    local myKeyword = (self.db and self.db.inviteKeyword) or ""
    if myKeyword ~= "" then
        -- Keyword set: it must match
        if keyword:lower() ~= myKeyword:lower() then
            self:Print("|cffff4444Invite signal from " .. sender .. " - keyword mismatch, ignoring.|r")
            return
        end
    elseif not (self.db and self.db.acceptAllInvites) then
        -- No keyword and not accept-all: only honor signals from people in our roster
        local sbase = BaseName(sender):lower()
        local known = false
        for _, p in ipairs((self.db and self.db.savedPeople) or {}) do
            if BaseName(p.name):lower() == sbase then known = true; break end
        end
        if not known then return end
    end
    local key = BaseName(sender):lower()
    -- If PARTY_INVITE_REQUEST already arrived, accept immediately
    if self.pendingInvites[key] and GetTime() <= self.pendingInvites[key] then
        self.pendingInvites[key] = nil
        AcceptGroup()
        if StaticPopup_Hide then StaticPopup_Hide("PARTY_INVITE") end
        self:Print("|cff44bb44Auto-accepted invite from " .. sender .. "|r")
    else
        -- Pre-approve for when the invite arrives (window: 15 seconds)
        self.pendingAccepts[key] = GetTime() + 15
    end
end

-- Received PARTY_INVITE_REQUEST
function SS:HandleInvite(inviter)
    if not inviter then return end

    -- If we proactively asked a main to invite us (just logged in), accept it from
    -- that main — regardless of keyword, since we initiated the request.
    if self.invitePullPending and GetTime() <= self.invitePullPending then
        local ibase = BaseName(inviter):lower()
        local fromMain = false
        for _, p in ipairs(self.db and self.db.savedPeople or {}) do
            if p.role == "main" and BaseName(p.name):lower() == ibase then fromMain = true; break end
        end
        if fromMain then
            self.invitePullPending = nil
            AcceptGroup()
            if StaticPopup_Hide then StaticPopup_Hide("PARTY_INVITE") end
            self:Print("|cff44bb44Auto-accepted invite from " .. inviter .. "|r")
            return
        end
        -- not from a main → fall through to the normal keyword handling below
    end

    local myKeyword = (self.db and self.db.inviteKeyword) or ""
    local key = BaseName(inviter):lower()

    -- Accept-all mode (opt-in, off by default): accept every invite immediately
    if myKeyword == "" and self.db and self.db.acceptAllInvites then
        AcceptGroup()
        if StaticPopup_Hide then StaticPopup_Hide("PARTY_INVITE") end
        self:Print("|cff44bb44Auto-accepted invite from " .. inviter .. "|r")
        return
    end

    -- Otherwise only accept if pre-approved by HandleInviteSignal
    if self.pendingAccepts[key] and GetTime() <= self.pendingAccepts[key] then
        self.pendingAccepts[key] = nil
        AcceptGroup()
        if StaticPopup_Hide then StaticPopup_Hide("PARTY_INVITE") end
        self:Print("|cff44bb44Auto-accepted invite from " .. inviter .. "|r")
    else
        -- Signal hasn't arrived yet — hold the invite for up to 15 seconds
        self.pendingInvites[key] = GetTime() + 15
    end
end

-- ─── Auto-request invite (clicker/summoner → main, on login) ──────────────────
-- Our own role, taken from the synced roster (falls back to class for warlocks).
function SS:OwnRole()
    if not self.db or not playerName then return nil end
    local mybase = BaseName(playerName):lower()
    for _, p in ipairs(self.db.savedPeople or {}) do
        if BaseName(p.name):lower() == mybase then return p.role end
    end
    if playerClass == "WARLOCK" then return "warlock" end
    return nil
end

-- On login: if we're a clicker or summoner and not already grouped, invisibly ask
-- each main to invite us. Mains that are offline never see the whisper; an online
-- main that can invite pulls us in (and the invite auto-accepts above). One-shot
-- and cheap — early-exits, bounded loop, staggered addon whispers, no polling.
function SS:RequestInviteFromMains()
    if not self.db or self.db.autoRequestInvite == false then return end
    if GroupChannel() then return end                       -- already in a group
    local myRole = self:OwnRole()
    if myRole ~= "clicker" and myRole ~= "warlock" then return end

    local mine = BaseName(playerName):lower()
    local mains = {}
    for _, p in ipairs(self.db.savedPeople) do
        if p.role == "main" and BaseName(p.name):lower() ~= mine then
            mains[#mains + 1] = p.name
        end
    end
    if #mains == 0 then return end

    self.invitePullPending = GetTime() + 30                  -- accept the invite that comes back
    for i, name in ipairs(mains) do
        local target = name
        C_Timer.After((i - 1) * 0.3, function()
            pcall(SendAddonMessage, ADDON_PREFIX, "INVITE_REQUEST", "WHISPER", target)
        end)
    end
end

-- A clicker/summoner that just logged in is asking us to invite them. Honor it
-- only for a character we actually know (in the roster) and only when we can
-- invite (solo, or the group leader), and don't re-invite someone already with us.
function SS:HandleInviteRequest(sender)
    if not sender or sender == "" then return end
    if not self.db then return end
    local sbase = BaseName(sender):lower()

    local known = false
    for _, p in ipairs(self.db.savedPeople or {}) do
        if BaseName(p.name):lower() == sbase then known = true; break end
    end
    if not known then return end

    local ch = GroupChannel()
    -- Party: only the leader can invite. Raid: leader or an assistant.
    if ch == "PARTY" and not UnitIsGroupLeader("player") then return end
    if ch == "RAID" and not (UnitIsGroupLeader("player") or UnitIsGroupAssistant("player")) then return end

    -- already grouped with them? skip.
    if ch == "RAID" then
        for i = 1, 40 do
            if not UnitExists("raid" .. i) then break end
            local rn = UnitName("raid" .. i)
            if rn and BaseName(rn):lower() == sbase then return end
        end
    elseif ch == "PARTY" then
        for i = 1, 4 do
            local u = "party" .. i
            if UnitExists(u) then
                local pn = UnitName(u)
                if pn and BaseName(pn):lower() == sbase then return end
            end
        end
    end

    self:InviteOne(sender)
end

-- ─── Util ────────────────────────────────────────────────────────────────────
function SS:Normalize(name)
    name = name:match("^%s*(.-)%s*$") or name
    return name:sub(1,1):upper() .. name:sub(2):lower()
end

function SS:UIRefresh()
    if self.UI and self.UI.Refresh then self.UI:Refresh() end
end

-- ─── Slash commands ──────────────────────────────────────────────────────────
SLASH_SUMMONASSIST1, SLASH_SUMMONASSIST2, SLASH_SUMMONASSIST3 = "/sa", "/summonassist", "/ss"
SlashCmdList["SUMMONASSIST"] = function(msg)
    msg = (msg or ""):lower():match("^%s*(.-)%s*$")
    if msg == "reset" then
        local f = SS.UI and SS.UI.mainFrame
        if f then
            f:ClearAllPoints()
            local uw = UIParent:GetWidth(); local uh = UIParent:GetHeight()
            f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", (uw-f:GetWidth())/2, (uh+f:GetHeight())/2)
        end
    elseif msg == "inv" or msg == "invite" then
        SS:StartBulkInvite(SS.db.savedPeople)
    elseif msg == "trace" then
        SA_TRACE = not SA_TRACE
        SS:Print("Whisper trace " .. (SA_TRACE and "ON" or "OFF"))
        -- Also watch every addon's outgoing whispers so the sender can be identified.
        if SA_TRACE and not SS._globalHook and hooksecurefunc then
            SS._globalHook = true
            local function Report(kind, prefix, channel, target)
                if not SA_TRACE or channel ~= "WHISPER" then return end
                local where = (debugstack(3, 3, 0) or ""):gsub("Interface[/\\]AddOns[/\\]", ""):gsub("\n", " <- ")
                print(("|cffff4444%s|r prefix=%s -> %s  %s"):format(kind, tostring(prefix), tostring(target), where))
            end
            if C_ChatInfo and C_ChatInfo.SendAddonMessage then
                hooksecurefunc(C_ChatInfo, "SendAddonMessage", function(prefix, _, channel, target)
                    Report("ADDONMSG", prefix, channel, target)
                end)
            end
            if SendChatMessage then
                hooksecurefunc("SendChatMessage", function(_, channel, _, target)
                    Report("CHATMSG", "-", channel, target)
                end)
            end
        end
    elseif msg == "help" then
        SS:Print("/sa - toggle the window")
        SS:Print("/sa inv - invite everyone saved (skips people already grouped)")
        SS:Print("/sa reset - re-center the window")
        SS:Print("/sa debug - addon-message diagnostics")
    elseif msg == "debug" then
        local ch = GroupChannel()
        SS:Print("=== Group Debug ===")
        SS:Print("GroupChannel() = " .. tostring(ch))
        SS:Print("UnitExists(party1) = " .. tostring(UnitExists("party1")))
        SS:Print("UnitExists(raid1)  = " .. tostring(UnitExists("raid1")))
        SS:Print("C_ChatInfo.SendAddonMessage = " .. tostring(C_ChatInfo and C_ChatInfo.SendAddonMessage ~= nil))
        if ch then
            local ok, err = pcall(SendAddonMessage, ADDON_PREFIX, "SYNC_PEOPLE|DEBUG_PING", ch)
            SS:Print("Send to " .. ch .. ": ok=" .. tostring(ok) .. " err=" .. tostring(err))
        else
            SS:Print("(not in a group - cannot test PARTY/RAID send)")
        end
        -- Whisper a test packet to yourself
        local me = UnitName("player")
        SS:Print("Sending test ping to yourself (" .. (me or "?") .. ")...")
        local ok, err = pcall(SendAddonMessage, ADDON_PREFIX, "SYNC_PEOPLE|TEST_PING", "WHISPER", me)
        if ok then
            SS:Print("|cff44bb44Sent - if addon messaging works you'll see a reply below.|r")
        else
            SS:Print("|cffff4444Send failed: " .. tostring(err) ..
                     "\n  (Make sure SummonAssist prefix is registered)|r")
        end
    else
        if SS.UI then SS.UI:Toggle() end
    end
end
