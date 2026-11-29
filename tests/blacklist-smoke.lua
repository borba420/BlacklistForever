local frames, messages, sent = {}, {}, {}
local drafts = {}
ChatFrameUtil = { OpenChat = function(text) drafts[#drafts + 1] = text end }
local function noop() end
local focusedFrame
local lastSelectedFrame
local function frame()
    local f = { scripts = {}, shown = false, text = "" }
    setmetatable(f, { __index = function() return noop end })
    function f:SetScript(event, callback) self.scripts[event] = callback end
    function f:CreateFontString() return frame() end
    function f:CreateTexture() return frame() end
    function f:GetParent() return self.parent end
    function f:SetParent(parent) self.parent = parent end
    function f:GetFrameLevel() return rawget(self, "frameLevel") or 0 end
    function f:SetFrameLevel(value) self.frameLevel = value end
    function f:SetPoint(...) self.point = { ... } end
    function f:GetPoint() return table.unpack(self.point) end
    function f:SetText(text)
        self.text = text
        if self.scripts.OnTextChanged then self.scripts.OnTextChanged(self) end
    end
    function f:SetEnabled(value) self.enabled = value end
    function f:SetFocus()
        if focusedFrame == self then return end
        if focusedFrame then focusedFrame:ClearFocus() end
        focusedFrame, self.focused = self, true
        if self.scripts.OnEditFocusGained then self.scripts.OnEditFocusGained(self) end
    end
    function f:ClearFocus()
        if not rawget(self, "focused") then return end
        self.focused = false
        if focusedFrame == self then focusedFrame = nil end
        if self.scripts.OnEditFocusLost then self.scripts.OnEditFocusLost(self) end
    end
    function f:HasFocus() return rawget(self, "focused") == true end
    function f:HighlightText()
        if lastSelectedFrame then lastSelectedFrame.selected = false end
        self.selected = true; lastSelectedFrame = self
    end
    function f:GetText() return self.text end
    function f:Show() self.shown = true end
    function f:Hide() self.shown = false end
    function f:IsShown() return self.shown end
    function f:SetShown(value) self.shown = value end
    frames[#frames + 1] = f
    return f
end
function CreateFrame(_, name, parent)
    local f = frame()
    f.parent = parent
    if name then _G[name] = f end
    return f
end
UIParent = frame()
SlashCmdList, UISpecialFrames = {}, {}
DEFAULT_CHAT_FRAME = { AddMessage = function(_, message) messages[#messages + 1] = message end }
local units = { player = { "Me", "Self" }, party1 = { "Ada", "Oak" }, party2 = { "Ada", "Ash" } }
local secret = {}
function canaccessvalue(value) return value ~= secret end
function UnitName(unit) return table.unpack(units[unit]) end
function UnitExists(unit) return units[unit] ~= nil end
function UnitIsUnit(a, b) return a == b end
local raid, instance, locked = false, false, false
function IsInRaid() return raid end
function GetNumGroupMembers() return 3 end
function IsInGroup() return instance end
LE_PARTY_CATEGORY_INSTANCE = 2
C_ChatInfo = {
    InChatMessagingLockdown = function() return locked end,
    SendChatMessage = function(message, channel) sent[#sent + 1] = { message, channel } end,
}
function date() return "12:00:00" end
local api = {}
assert(loadfile("BlacklistForever.lua"))("BlacklistForever", api)
api.Init()
assert(#BlacklistForeverDB.currentGroup == 2)
assert(api.Add("Ada-Oak", "Left the group mid-run"))
assert(not api.Add("Ada-Ash", ""))
assert(BlacklistForeverDB.entries["ada-oak"].reason == "Left the group mid-run")
assert(not BlacklistForeverDB.entries["ada-ash"])
local alertCount = #messages
api.ScanRoster(); api.ScanRoster()
assert(#messages == alertCount, "duplicate roster events must not repeat alerts")
assert(api.Warn("Ada-Oak") and drafts[1]:find("^/p "))
assert(drafts[1]:find("Ada%-Oak is blacklisted: Left the group mid%-run"))
instance = true
assert(api.Warn("Ada-Oak") and drafts[2]:find("^/i "))
locked = true
assert(api.Warn("Ada-Oak") and #drafts == 3, "restricted addon chat must not block manual drafts")
assert(#sent == 0, "never send chat automatically")
local modernChat = ChatFrameUtil
ChatFrameUtil = nil
ChatFrame_OpenChat = function(text) drafts[#drafts + 1] = text end
assert(api.Warn("Ada-Oak") and drafts[#drafts]:find("^/i "), "legacy chat UI support")
ChatFrame_OpenChat = nil
assert(not api.Warn("Ada-Oak"), "unavailable chat UI reports failure")
ChatFrameUtil = { OpenChat = function() error("unavailable") end }
assert(not api.Warn("Ada-Oak"), "chat UI errors must be contained")
ChatFrameUtil = modernChat
locked, instance = false, false
units.party1 = nil
api.ScanRoster()
units.party2 = nil
api.ScanRoster()
assert(#BlacklistForeverDB.lastGroup == 2, "retain members who departed earlier")
local draftCount = #drafts
assert(api.Warn("Ada-Oak") and BlacklistForeverShareWarning.shown)
assert(#drafts == draftCount, "solo warnings must open copy text, not invalid party chat")
assert(lastSelectedFrame.text:find("Ada%-Oak is blacklisted: Left the group mid%-run"), "copy includes name and reason")
instance = true
assert(api.Warn("Ada-Oak") and drafts[#drafts]:find("^/i "), "warn another group about an absent player")
instance = false
units.party1 = { "Ada", "Oak" }
api.ScanRoster()
assert(messages[#messages]:find("Left the group mid%-run"), "rejoin reason alert")
api.Log("CHAT_MSG_PARTY", "hello", "Ada-Oak")
api.Log("CHAT_MSG_INSTANCE_CHAT_LEADER", "instance", "Ada-Oak")
api.Log("CHAT_MSG_WHISPER", "incoming", "Ada-Oak")
api.Log("CHAT_MSG_WHISPER_INFORM", "outgoing", "Ada-Oak")
assert(#BlacklistForeverDB.chats.party == 1 and #BlacklistForeverDB.chats.instance == 1)
assert(#BlacklistForeverDB.chats.whisper == 2)
assert(BlacklistForeverDB.chats.whisper[2].line:find("To Ada%-Oak"))
assert(BlacklistForeverDB.chats.whisper[2].outgoing == true)
assert(BlacklistForeverDB.chats.whisper[1].sender == "Ada-Oak"
    and BlacklistForeverDB.chats.whisper[1].message == "incoming")
api.Log("CHAT_MSG_WHISPER", "Ada-Oak: this belongs to Ash", "Ada-Ash")
api.Log("CHAT_MSG_WHISPER_INFORM", "reply to Ash", "Ada-Ash")
api.Log("CHAT_MSG_WHISPER", "same full name, different casing", "ada-oak")
api.Log("CHAT_MSG_WHISPER", "local player", "Me-Self")
local whisperPeople = api.ChatPeople("whisper")
assert(#whisperPeople == 2, "participants deduplicate full names and exclude the player")
assert(string.lower(whisperPeople[1]) == "ada-ash" and string.lower(whisperPeople[2]) == "ada-oak",
    "participants sort by full name")
local oakWhispers = api.ChatLines("whisper", "ADA-OAK")
assert(#oakWhispers == 3 and oakWhispers[1]:find("incoming", 1, true)
    and oakWhispers[2]:find("To Ada-Oak", 1, true), "whisper selection includes both directions")
for _, line in ipairs(oakWhispers) do
    assert(not line:find("belongs to Ash", 1, true), "body text cannot select another person's chat")
end
assert(#api.ChatLines("whisper", "Ada-Ash") == 2, "surname collisions remain separate")
assert(#api.ChatLines("whisper") == 6, "all messages retain the full transcript")
api.Log("CHAT_MSG_INSTANCE_CHAT", "instance Ash", "Ada-Ash")
assert(#api.ChatLines("instance", "Ada-Oak") == 1
    and #api.ChatLines("instance", "Ada-Ash") == 1, "instance messages filter by sender")
api.Log("CHAT_MSG_PARTY", secret, "Ada-Oak")
api.Log("CHAT_MSG_PARTY", "hidden sender", secret)
assert(#BlacklistForeverDB.chats.party == 1)
for i = 1, 310 do api.Log("CHAT_MSG_PARTY", tostring(i), "Ada-Oak") end
assert(#BlacklistForeverDB.chats.party == 300)
assert(BlacklistForeverDB.chats.party[1].line:find(": 11$"))
api.Log("CHAT_MSG_PARTY", "party Ash", "Ada-Ash")
api.Log("CHAT_MSG_PARTY", "party local", "Me-Self")
assert(#api.ChatPeople("party") == 2 and #api.ChatLines("party", "Ada-Ash") == 1,
    "party participants and sender filters use exact identities")
units.party2 = { secret, "Hidden" }
api.ScanRoster()
assert(#BlacklistForeverDB.currentGroup == 1)
units.party2 = nil
units.party1 = nil
raid = true
units.raid1, units.raid2 = { "Me", "Self" }, { "Ada", "Oak" }
function UnitIsUnit(a, b) return a == b or (a == "raid1" and b == "player") end
api.ScanRoster()
assert(#BlacklistForeverDB.currentGroup == 1)
assert(api.Warn("Ada-Oak") and drafts[#drafts]:find("^/raid "))
instance = true
assert(api.Warn("Ada-Oak") and drafts[#drafts]:find("^/i "), "instance group takes priority over raid")
instance = false
assert(api.Add("Ada-Oak", string.rep("x", 500)))
assert(api.Warn("Ada-Oak") and #drafts[#drafts] <= 255 + #"/raid ")
assert(#sent == 0, "all warning paths must only prepare chat")
api.Remove("Ada-Oak")
assert(not BlacklistForeverDB.entries["ada-oak"] and not api.Warn("Ada-Oak"))
SlashCmdList.BLACKLISTFOREVER()
SlashCmdList.BLACKLISTFOREVER()
-- Reload restores logs and the full previous session, and warns about current matches.
api.Add("Ada-Oak", "Saved reason")
local api2 = {}
assert(loadfile("BlacklistForever.lua"))("BlacklistForever", api2)
local beforeReload = #messages
api2.Init()
assert(#messages == beforeReload + 1)
assert(#BlacklistForeverDB.chats.party == 300)
-- Leaving while offline must preserve the saved group, without a stale alert on login.
units.raid1, units.raid2 = nil, nil
raid = false
local api3 = {}
assert(loadfile("BlacklistForever.lua"))("BlacklistForever", api3)
local beforeOffline = #messages
api3.Init()
assert(#messages == beforeOffline)
assert(#BlacklistForeverDB.currentGroup == 0 and #BlacklistForeverDB.lastGroup == 1)
assert(BlacklistForeverDB.lastGroup[1] == "Ada-Oak")
-- Exercise the actual UI callbacks against the same data as the roster logic.
local function findButton(text)
    for i = #frames, 1, -1 do
        if frames[i].text == text and frames[i].scripts.OnClick then return frames[i] end
    end
    error("Button not found: " .. text)
end
local function click(text)
    local b = findButton(text)
    assert(b.enabled ~= false, "disabled button: " .. text)
    b.scripts.OnClick(b)
    return b
end
local function selectRow(name)
    for i = #frames, 1, -1 do
        local row = frames[i]
        if type(row.title) == "table" and row.title.text == name and row.shown then
            row.scripts.OnClick(row); return
        end
    end
    error("Player row not found: " .. name)
end
click("Last group")
local search
for i = #frames, 1, -1 do
    if frames[i].scripts.OnTextChanged and not frames[i].scripts.OnTabPressed then search = frames[i]; break end
end
assert(search)
search:SetText("no matching person")
for i = #frames, 1, -1 do
    local row = frames[i]
    if type(row.title) == "table" and row.title.text == "Ada-Oak" then
        assert(not row.shown, "unmatched rows must be hidden")
        break
    end
end
search:SetText("saved reason")
selectRow("Ada-Oak")
assert(findButton("Update reason").enabled)
assert(findButton("Share warning").enabled, "saved entries can be shared after the player leaves")
click("Share warning")
assert(BlacklistForeverShareWarning.shown and lastSelectedFrame.text:find("Saved reason", 1, true))
click("Toxic chat")
click("Update reason")
assert(BlacklistForeverDB.entries["ada-oak"].reason == "Saved reason; Toxic chat")
search:SetText("")
click("Remove")
assert(BlacklistForeverDB.entries["ada-oak"], "first click must not remove")
click("Confirm removal")
assert(not BlacklistForeverDB.entries["ada-oak"])
assert(findButton("Add to blacklist").enabled)
click("Add to blacklist")
assert(BlacklistForeverDB.entries["ada-oak"])
click("Party chat")
click("Select all / Copy")
local copied
for i = #frames, 1, -1 do if rawget(frames[i], "selected") then copied = frames[i]; break end end
assert(copied and copied.focused)
local selectedText = copied.text
api3.Log("CHAT_MSG_PARTY", "While copying", "Ada-Oak")
assert(copied.text == selectedText, "incoming chat must preserve copied selection")
copied.scripts.OnEscapePressed(copied)
assert(not copied.focused and copied.text:find("While copying", 1, true),
    "Escape must leave copy mode and show newly received messages")
api3.Log("CHAT_MSG_PARTY", "After copying", "Ada-Oak")
assert(copied.text:find("After copying", 1, true), "live updates resume after copying")
click("Clear this chat")
assert(#BlacklistForeverDB.chats.party > 0, "first click must not erase history")
click("Whispers")
assert(findButton("Clear this chat"), "changing tabs cancels clear confirmation")
click("Party chat")
click("Clear this chat")
click("Confirm clear")
assert(#BlacklistForeverDB.chats.party == 0)
click("Last group")
click("New / clear selection")
assert(findButton("Add to blacklist").enabled == false, "empty editor cannot submit")
units.target = { "Target", "Player" }
function UnitIsPlayer(unit) return unit == "target" end
click("Use target")
click("Ninja loot")
click("Add to blacklist")
assert(BlacklistForeverDB.entries["target-player"].reason == "Ninja loot")
-- Chat participants can be reviewed and blacklisted without leaving the chat tab.
local function selectPerson(name)
    for i = #frames, 1, -1 do
        local row = frames[i]
        if rawget(row, "person") == name and row.shown then row.scripts.OnClick(row); return end
    end
    error("Chat participant not found: " .. name)
end
local function currentCopiedText()
    for i = #frames, 1, -1 do
        if rawget(frames[i], "selected") then return frames[i].text end
    end
    error("No selected transcript")
end
click("Whispers")
selectPerson("Ada-Ash")
click("Select all / Copy")
local ashText = currentCopiedText()
assert(ashText:find("belongs to Ash", 1, true) and ashText:find("reply to Ash", 1, true)
    and not ashText:find("same full name", 1, true), "selected whisper history stays with that counterpart")
click("Toxic chat")
click("Add to blacklist")
assert(BlacklistForeverDB.entries["ada-ash"].reason == "Toxic chat",
    "chat selection fills the blacklist editor with the selected participant")
api3.Log("CHAT_MSG_PARTY", "Bran message", "Bran-Stone")
api3.Log("CHAT_MSG_PARTY", "Ash party message", "Ada-Ash")
click("Party chat")
selectPerson("Bran-Stone")
click("Select all / Copy")
local branText = currentCopiedText()
assert(branText:find("Bran message", 1, true) and not branText:find("Ash party message", 1, true))
api3.Log("CHAT_MSG_PARTY", "Bran while copying", "Bran-Stone")
api3.Log("CHAT_MSG_PARTY", "Ash while copying", "Ada-Ash")
assert(currentCopiedText() == branText, "selected conversation must not refresh during copying")
for i = #frames, 1, -1 do
    if rawget(frames[i], "selected") then frames[i].scripts.OnEscapePressed(frames[i]); break end
end
local refreshedBran = currentCopiedText()
assert(refreshedBran:find("Bran while copying", 1, true) and not refreshedBran:find("Ash while copying", 1, true),
    "resuming updates must preserve the selected participant filter")
click("Left group")
click("Add to blacklist")
assert(BlacklistForeverDB.entries["bran-stone"].reason == "Left group",
    "party chat selection supports direct blacklisting too")
click("All messages")
click("Select all / Copy")
local allPartyText = currentCopiedText()
assert(allPartyText:find("Bran message", 1, true) and allPartyText:find("Ash party message", 1, true),
    "all messages restores the full group transcript")
selectPerson("Bran-Stone")
click("Select all / Copy")
click("New / clear selection")
assert(findButton("Add to blacklist").enabled == false, "new selection clears the chat participant editor")
assert(currentCopiedText():find("Bran message", 1, true)
    and currentCopiedText():find("Ash party message", 1, true),
    "clearing selection releases copy mode and restores all messages")
assert(not rawget(focusedFrame, "selected"), "new selection must move focus out of the transcript")
selectPerson("Bran-Stone")
click("Select all / Copy")
click("Use target")
assert(currentCopiedText():find("Bran message", 1, true)
    and currentCopiedText():find("Ash party message", 1, true),
    "targeting a different player resets the old conversation filter")
assert(not rawget(focusedFrame, "selected"), "use target must release transcript copy mode")
click("Toxic chat")
click("Update reason")
assert(BlacklistForeverDB.entries["target-player"].reason == "Ninja loot; Toxic chat"
    and BlacklistForeverDB.entries["bran-stone"].reason == "Left group",
    "use target must edit the target rather than the previously selected chat participant")
selectPerson("Bran-Stone")
click("Clear conversation")
assert(#api3.ChatLines("party", "Bran-Stone") == 2, "clearing a conversation requires confirmation")
click("Confirm clear")
assert(#api3.ChatLines("party", "Bran-Stone") == 0 and #api3.ChatLines("party", "Ada-Ash") == 2,
    "clearing one conversation must preserve the other participants' messages")
assert(BlacklistForeverDB.entries["bran-stone"], "clearing chat must not delete a blacklist entry")
-- The launcher works without external libraries and does not fight a collector.
Minimap = frame()
function Minimap:GetFrameLevel() return 2 end
function Minimap:GetCenter() return 100, 100 end
function Minimap:GetEffectiveScale() return 1 end
function GetMinimapShape() return "SQUARE" end
function GetCursorPosition() return 200, 100 end
atan2 = math.atan -- WoW's atan2 API; Fengari uses Lua 5.3's two-argument atan.
local api4 = {}
assert(loadfile("BlacklistForever.lua"))("BlacklistForever", api4)
api4.Init()
BlacklistForeverWindow:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 31, -47)
BlacklistForeverWindow.scripts.OnDragStop(BlacklistForeverWindow)
assert(BlacklistForeverDB.position.point == "TOPLEFT" and BlacklistForeverDB.position.x == 31
    and BlacklistForeverDB.position.y == -47, "window movement must save the dragged position")
local native = BlacklistForeverMinimapButton
assert(native and native.shown and native:GetParent() == Minimap)
assert(math.abs(math.abs(native.point[4]) - 80) < 0.01, "square minimap positioning")
native.scripts.OnClick(native, "LeftButton")
assert(BlacklistForeverWindow.shown)
native.scripts.OnClick(native, "LeftButton")
assert(not BlacklistForeverWindow.shown)
native.scripts.OnClick(native, "RightButton")
assert(BlacklistForeverWindow.shown)
SlashCmdList.BLACKLISTFOREVER("minimap hide")
assert(BlacklistForeverDB.minimap.hide and not native.shown)
SlashCmdList.BLACKLISTFOREVER("minimap show")
assert(not BlacklistForeverDB.minimap.hide and native.shown)
native.scripts.OnDragStart(native)
assert(native.scripts.OnUpdate)
native.scripts.OnUpdate()
assert(BlacklistForeverDB.minimap.minimapPos == 0)
native.scripts.OnDragStop(native)
assert(not native.scripts.OnUpdate)
native:SetParent(frame())
native.scripts.OnDragStart(native)
assert(not native.scripts.OnUpdate, "collector controls dragging after reparenting")
-- Late-loaded shared libraries upgrade the fallback to one standard LibDBIcon.
local launcher, registeredDB, registrations, hides, shows = nil, nil, 0, 0, 0
local libraries = {
    ["LibDataBroker-1.1"] = { NewDataObject = function(_, name, object)
        assert(name == "BlacklistForever" and object.type == "launcher")
        launcher = object; return object
    end },
    ["LibDBIcon-1.0"] = {
        Register = function(_, name, object, settings)
            assert(name == "BlacklistForever" and object == launcher)
            registeredDB = settings; registrations = registrations + 1
        end,
        Hide = function(_, name) assert(name == "BlacklistForever"); hides = hides + 1 end,
        Show = function(_, name) assert(name == "BlacklistForever"); shows = shows + 1 end,
    },
}
function LibStub(name) return libraries[name] end
local eventFrame
for i = #frames, 1, -1 do if frames[i].scripts.OnEvent then eventFrame = frames[i]; break end end
eventFrame.scripts.OnEvent(eventFrame, "ADDON_LOADED", "Leatrix_Plus")
assert(registrations == 1 and registeredDB == BlacklistForeverDB.minimap)
assert(not native.shown, "fallback hidden after library registration")
eventFrame.scripts.OnEvent(eventFrame, "ADDON_LOADED", "AnotherAddon")
assert(registrations == 1, "no duplicate library registration")
launcher.OnClick(nil, "LeftButton")
assert(not BlacklistForeverWindow.shown)
launcher.OnClick(nil, "RightButton")
assert(BlacklistForeverWindow.shown)
SlashCmdList.BLACKLISTFOREVER("minimap hide")
SlashCmdList.BLACKLISTFOREVER("minimap show")
assert(hides == 1 and shows == 1)
assert(BlacklistForeverDB.minimap.minimapPos == 0, "position survives backend switch")
-- Upgrade saved text transcripts without losing old messages or guessing unknown senders.
LibStub, Minimap = nil, nil
BlacklistForeverDB = {
    entries = {},
    chats = {
        party = { "12:00:00 Ada-Oak: old party", "an unparseable historical line" },
        instance = { "12:04:00 Bran-Stone: old instance" },
        whisper = { "12:01:00 Ada-Oak: legacy incoming", "12:02:00 To Ada-Oak: legacy outgoing",
            "12:03:00 Ada-Ash: different surname" },
    },
}
local migrated = {}
assert(loadfile("BlacklistForever.lua"))("BlacklistForever", migrated)
migrated.Init()
assert(BlacklistForeverDB.chats.party[1].sender == "Ada-Oak")
assert(BlacklistForeverDB.chats.whisper[2].outgoing == true
    and BlacklistForeverDB.chats.whisper[2].sender == "Ada-Oak")
assert(#migrated.ChatLines("whisper", "Ada-Oak") == 2
    and #migrated.ChatLines("whisper", "Ada-Ash") == 1)
assert(#migrated.ChatLines("party") == 2 and #migrated.ChatLines("party", "Ada-Oak") == 1)
assert(BlacklistForeverDB.chats.party[2].line == "an unparseable historical line"
    and BlacklistForeverDB.chats.party[2].sender == nil, "unknown legacy text remains in all messages only")
assert(#migrated.ChatPeople("party") == 1 and migrated.ChatPeople("instance")[1] == "Bran-Stone")
local reloadMigrated = {}
assert(loadfile("BlacklistForever.lua"))("BlacklistForever", reloadMigrated)
reloadMigrated.Init()
assert(#reloadMigrated.ChatLines("whisper", "Ada-Oak") == 2,
    "structured history survives another reload without duplicate migration")
print("Blacklisted: Forever smoke tests passed")
