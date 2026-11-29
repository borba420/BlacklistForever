local addonName, API = ...
API = API or {}
local db, window, alertFrame, nameInput, reasonInput, transcript
local rows, tabs = {}, {}
local selectedTab, page = "current", 1
local present, session = {}, {}
local pending, pendingOrder = {}, {}
local refresh, showAlert
local searchInput, statusText
local filterText, selectedName = "", nil
local chatPerson
local CHAT_LIMIT, PAGE_SIZE = 300, 9
local minimapButton, minimapLibrary, brokerObject
local showWarning
local EMBLEM = "Interface\\AddOns\\BlacklistForever\\Media\\Emblem"

local function fill(parent, layer, x, y, width, height, r, g, b, alpha)
    local texture = parent:CreateTexture(nil, layer)
    texture:SetPoint("TOPLEFT", x, y); texture:SetSize(width, height)
    texture:SetColorTexture(r, g, b, alpha or 1)
    return texture
end

local function artwork(parent, size, x, y)
    local texture = parent:CreateTexture(nil, "ARTWORK")
    texture:SetPoint("TOPLEFT", x, y); texture:SetSize(size, size); texture:SetTexture(EMBLEM)
    return texture
end

local function accessible(value)
    if not canaccessvalue then return true end
    local ok, result = pcall(canaccessvalue, value)
    return ok and result == true
end

local function clean(value, limit)
    if not accessible(value) or type(value) ~= "string" then return nil end
    value = value:gsub("|", ""):gsub("[%c]", " "):match("^%s*(.-)%s*$")
    if value == "" then return nil end
    if #value > limit then
        local ending = limit
        -- Keep UTF-8 characters intact when limiting saved text or outgoing chat.
        while ending > 0 and value:byte(ending + 1) and value:byte(ending + 1) >= 128
            and value:byte(ending + 1) < 192 do ending = ending - 1 end
        value = value:sub(1, ending)
    end
    return value
end

local function key(name) return name and string.lower(name) end
local function printMessage(message)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cffff9955[Blacklisted: Forever]|r " .. message) end
end

local function unitName(unit)
    local first, surname = UnitName(unit)
    if not accessible(first) or not accessible(surname) then return nil end
    if type(first) ~= "string" or first == "" then return nil end
    local separator = Constants and Constants.CharacterNameSeparatorConsts
        and Constants.CharacterNameSeparatorConsts.CHARACTERNAME_SURNAME_SEPARATOR or "-"
    if type(surname) == "string" and surname ~= "" then first = first .. separator .. surname end
    return clean(first, 100)
end

local function namesFromSet(set)
    local result = {}
    for _, name in pairs(set) do result[#result + 1] = name end
    table.sort(result)
    return result
end

local function warning(entry)
    return "[Blacklisted: Forever] " .. entry.name .. " is blacklisted: " .. entry.reason
end

local function queueAlert(name)
    local id = key(name)
    local entry = db.entries[id]
    if not entry then return end
    if not pending[id] then pendingOrder[#pendingOrder + 1] = id end
    pending[id] = true
    printMessage(warning(entry))
    if showAlert then showAlert() end
end

function API.Add(name, reason)
    name, reason = clean(name, 100), clean(reason, 500)
    if not name or not reason then printMessage("Enter a full name and a reason."); return false end
    db.entries[key(name)] = { name = name, reason = reason }
    if present[key(name)] then queueAlert(name) end
    if refresh then refresh() end
    return true
end

function API.Remove(name)
    name = clean(name, 100)
    if not name then return false end
    db.entries[key(name)], pending[key(name)] = nil, nil
    if showAlert then showAlert() end
    if refresh then refresh() end
    return true
end

function API.ScanRoster()
    local current = {}
    local raid = IsInRaid and IsInRaid()
    local count = raid and GetNumGroupMembers() or 4
    for i = 1, count do
        local unit = (raid and "raid" or "party") .. i
        if UnitExists(unit) and not UnitIsUnit(unit, "player") then
            local name = unitName(unit)
            if name then current[key(name)] = name end
        end
    end
    for id, name in pairs(current) do
        session[id] = name
        if not present[id] then queueAlert(name) end
    end
    if next(current) == nil and next(present) ~= nil then
        db.lastGroup = namesFromSet(session)
        session = {}
    end
    present = current
    db.currentGroup = namesFromSet(current)
    db.sessionGroup = namesFromSet(session)
    if refresh then refresh() end
end

local channels = {
    CHAT_MSG_PARTY = "party", CHAT_MSG_PARTY_LEADER = "party",
    CHAT_MSG_INSTANCE_CHAT = "instance", CHAT_MSG_INSTANCE_CHAT_LEADER = "instance",
    CHAT_MSG_WHISPER = "whisper", CHAT_MSG_WHISPER_INFORM = "whisper",
}

local function migrateChat(line)
    if type(line) == "table" then return line end
    if type(line) ~= "string" then return { line = "" } end
    local timeText, sender, message = line:match("^(%d%d:%d%d:%d%d)%s+(.-):%s?(.*)$")
    if not sender then sender, message = line:match("^%s*(.-):%s?(.*)$") end
    local outgoing = sender and sender:sub(1, 3) == "To " or false
    if outgoing then sender = sender:sub(4) end
    return { line = line, time = timeText, sender = sender, message = message, outgoing = outgoing }
end

function API.ChatPeople(channel)
    local people = {}
    local selfName = unitName("player")
    for _, record in ipairs(db.chats[channel] or {}) do
        if record.sender and key(record.sender) ~= key(selfName) then people[key(record.sender)] = record.sender end
    end
    return namesFromSet(people)
end

function API.ChatLines(channel, person)
    local lines = {}
    for _, record in ipairs(db.chats[channel] or {}) do
        if not person or key(record.sender) == key(person) then lines[#lines + 1] = record.line end
    end
    return lines
end

function API.Log(event, message, sender)
    local channel = channels[event]
    message, sender = clean(message, 2000), clean(sender, 100)
    if not channel or not message or not sender then return end
    local timeText = date and date("%H:%M:%S") or ""
    local direction = event == "CHAT_MSG_WHISPER_INFORM" and "To " or ""
    local log = db.chats[channel]
    log[#log + 1] = { time = timeText, sender = sender, message = message,
        outgoing = event == "CHAT_MSG_WHISPER_INFORM",
        line = timeText .. " " .. direction .. sender .. ": " .. message }
    while #log > CHAT_LIMIT do table.remove(log, 1) end
    -- Leave a selected transcript untouched while the user is copying it.
    if selectedTab == channel and refresh and not transcript:HasFocus() then refresh() end
end

function API.Warn(name)
    name = clean(name, 100)
    local entry = name and db.entries[key(name)]
    if not entry then
        printMessage("Select a saved blacklist entry first."); return false
    end
    local grouped = (IsInGroup and IsInGroup()) or (IsInRaid and IsInRaid()) or next(present) ~= nil
    if not grouped then return showWarning(entry) end
    local prefix = "/p "
    if IsInGroup and LE_PARTY_CATEGORY_INSTANCE and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then
        prefix = "/i "
    elseif IsInRaid and IsInRaid() then prefix = "/raid " end
    local draft = prefix .. clean(warning(entry), 255)
    -- Prepare ordinary player chat; the player reviews it and presses Enter.
    -- Both API names exist across modern/Forever UI revisions.
    local openChat = ChatFrameUtil and ChatFrameUtil.OpenChat or ChatFrame_OpenChat
    if not openChat then
        printMessage("Open group chat and copy this warning: " .. draft); return false
    end
    local ok, result = pcall(openChat, draft)
    if not ok or result == false then
        printMessage("Could not open chat. Copy this warning: " .. draft); return false
    end
    return true
end

local function button(parent, text, width, x, y, callback)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(width, 28); b:SetPoint("TOPLEFT", x, y)
    b:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    b:SetBackdropColor(0.12, 0.15, 0.20, 1); b:SetBackdropBorderColor(0.25, 0.30, 0.38, 1)
    fill(b, "BORDER", 1, -1, width - 2, 1, 0.80, 0.70, 0.54, 0.12)
    local bevel = fill(b, "BORDER", 1, 0, width - 2, 1, 0, 0, 0, 0.28)
    bevel:ClearAllPoints(); bevel:SetPoint("BOTTOMLEFT", 1, 1)
    b:SetNormalFontObject("GameFontHighlightSmall"); b:SetDisabledFontObject("GameFontDisableSmall")
    b:SetHighlightTexture("Interface\\Buttons\\UI-Listbox-Highlight2", "ADD")
    b:SetText(text)
    b:SetScript("OnClick", callback)
    return b
end

local function label(parent, text, x, y)
    local font = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    font:SetPoint("TOPLEFT", x, y); font:SetText(text)
    font:SetTextColor(0.77, 0.80, 0.85)
    return font
end

local function panel(name, width, height)
    local frame = CreateFrame("Frame", name, UIParent, "BackdropTemplate")
    frame:SetSize(width, height); frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG"); frame:SetClampedToScreen(true)
    frame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    frame:SetBackdropColor(0.055, 0.067, 0.09, 0.98)
    frame:SetBackdropBorderColor(0.28, 0.33, 0.41, 1)
    -- Quiet inset lighting and a fine brass rim instead of an opaque glow.
    fill(frame, "BACKGROUND", 1, -1, width - 2, 73, 0.13, 0.12, 0.115)
    fill(frame, "BORDER", 1, -1, width - 2, 1, 0.80, 0.61, 0.36, 0.85)
    fill(frame, "BORDER", 12, -74, width - 24, 1, 0.62, 0.46, 0.28, 0.40)
    fill(frame, "BORDER", 1, 0, 1, height, 0.58, 0.45, 0.30, 0.35)
    fill(frame, "BORDER", width - 2, 0, 1, height, 0, 0, 0, 0.45)
    frame:SetMovable(true); frame:EnableMouse(true); frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
    frame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    frame:Hide()
    return frame
end

local function edit(parent, width, height, x, y)
    local box = CreateFrame("EditBox", nil, parent, "BackdropTemplate")
    box:SetSize(width, height); box:SetPoint("TOPLEFT", x, y); box:SetAutoFocus(false)
    box:SetFontObject("ChatFontNormal"); box:SetTextColor(0.94, 0.94, 0.92)
    box:SetTextInsets(10, 10, 3, 3)
    box:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    box:SetBackdropColor(0.035, 0.044, 0.061, 1); box:SetBackdropBorderColor(0.28, 0.31, 0.37, 1)
    box:SetScript("OnEditFocusGained", function(self) self:SetBackdropBorderColor(0.87, 0.60, 0.31, 1) end)
    box:SetScript("OnEditFocusLost", function(self) self:SetBackdropBorderColor(0.28, 0.31, 0.37, 1) end)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    return box
end

local function buildUI()
    local removeArmed, clearArmed = false, false
    window = panel("BlacklistForeverWindow", 960, 610)
    artwork(window, 58, 22, -9)
    local title = label(window, "BLACKLISTED:  |cfff4b66aFOREVER|r", 94, -22)
    title:SetFontObject("GameFontNormalLarge"); title:SetTextColor(0.93, 0.95, 1)
    local subtitle = label(window, "A personal ledger of the company you keep.", 94, -48)
    subtitle:SetTextColor(0.60, 0.67, 0.77)
    button(window, "Close", 64, 872, -22, function() window:Hide() end)
    if db.position then
        window:ClearAllPoints()
        window:SetPoint(db.position.point, UIParent, db.position.relativePoint, db.position.x, db.position.y)
    end
    window:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relativePoint, x, y = self:GetPoint()
        db.position = { point = point, relativePoint = relativePoint, x = x, y = y }
    end)
    local definitions = { { "current", "Current group" }, { "last", "Last group" }, { "blacklist", "Blacklist" },
        { "party", "Party chat" }, { "instance", "Instance chat" }, { "whisper", "Whispers" } }
    for i, definition in ipairs(definitions) do
        local id = definition[1]
        tabs[id] = button(window, definition[2], 148, 24 + (i - 1) * 153, -80, function()
            removeArmed, clearArmed = false, false
            selectedTab, page, filterText, chatPerson = id, 1, "", nil
            searchInput:SetText(""); searchInput:ClearFocus(); transcript:ClearFocus(); refresh()
        end)
    end
    local heading = label(window, "", 24, -130)
    heading:SetFontObject("GameFontNormalLarge")
    searchInput = edit(window, 370, 26, 152, -158)
    local searchLabel = label(window, "Find player / reason", 24, -165)
    searchLabel:SetTextColor(0.60, 0.67, 0.77)
    searchInput:SetMaxLetters(100)
    searchInput:SetScript("OnTextChanged", function(self)
        filterText = string.lower(self:GetText()); page = 1; refresh()
    end)
    local empty = label(window, "", 42, -260)
    empty:SetWidth(460); empty:SetJustifyH("LEFT"); empty:SetTextColor(0.65, 0.71, 0.80)
    local listShell = CreateFrame("Frame", nil, window, "BackdropTemplate")
    listShell:SetPoint("TOPLEFT", 18, -196); listShell:SetSize(518, 336)
    listShell:SetFrameLevel(window:GetFrameLevel() + 1)
    listShell:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    listShell:SetBackdropColor(0.035, 0.044, 0.061, 1); listShell:SetBackdropBorderColor(0.23, 0.26, 0.32, 1)
    for i = 1, PAGE_SIZE do
        local row = button(window, "", 506, 24, -204 - (i - 1) * 36, function() end)
        row:SetHeight(32)
        row:SetFrameLevel(listShell:GetFrameLevel() + 1)
        row.title = label(row, "", 12, -5)
        row.title:SetFontObject("GameFontHighlightSmall"); row.title:SetWidth(335); row.title:SetJustifyH("LEFT")
        row.title:SetWordWrap(false)
        row.detail = label(row, "", 12, -18)
        row.detail:SetFontObject("GameFontDisableSmall"); row.detail:SetWidth(478); row.detail:SetJustifyH("LEFT")
        row.detail:SetTextColor(0.65, 0.70, 0.77)
        row.detail:SetWordWrap(false)
        row.badge = label(row, "", 370, -7)
        rows[i] = row
    end
    local pageLabel = label(window, "", 210, -548)
    local previous = button(window, "< Previous", 100, 24, -538, function() page = math.max(1, page - 1); refresh() end)
    local nextPage = button(window, "Next >", 100, 430, -538, function() page = page + 1; refresh() end)
    window:EnableMouseWheel(true)
    window:SetScript("OnMouseWheel", function(_, delta)
        page = math.max(1, page - delta); refresh()
    end)
    local editor = CreateFrame("Frame", nil, window, "BackdropTemplate")
    editor:SetPoint("TOPLEFT", 554, -126); editor:SetSize(382, 440)
    editor:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    editor:SetBackdropColor(0.085, 0.10, 0.135, 1)
    editor:SetBackdropBorderColor(0.30, 0.31, 0.35, 1)
    fill(editor, "BORDER", 1, -1, 380, 2, 0.76, 0.54, 0.30, 0.6)
    local editorTitle = label(editor, "ADD A PLAYER", 18, -18)
    editorTitle:SetTextColor(0.96, 0.72, 0.42)
    label(editor, "Full player name", 18, -53)
    nameInput = edit(editor, 346, 30, 18, -75); nameInput:SetMaxLetters(100)
    label(editor, "Reason", 18, -115)
    local reasonShell = CreateFrame("Frame", nil, editor, "BackdropTemplate")
    reasonShell:SetPoint("TOPLEFT", 18, -137); reasonShell:SetSize(346, 102)
    reasonShell:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    reasonShell:SetBackdropColor(0.035, 0.044, 0.061, 1); reasonShell:SetBackdropBorderColor(0.28, 0.31, 0.37, 1)
    local reasonScroll = CreateFrame("ScrollFrame", nil, editor, "UIPanelScrollFrameTemplate")
    reasonScroll:SetPoint("TOPLEFT", 28, -145); reasonScroll:SetSize(306, 86)
    reasonScroll:SetFrameLevel(reasonShell:GetFrameLevel() + 1)
    reasonInput = CreateFrame("EditBox", nil, reasonScroll)
    reasonInput:SetWidth(300); reasonInput:SetHeight(86); reasonInput:SetMultiLine(true)
    reasonInput:SetTextColor(0.94, 0.94, 0.92)
    reasonInput:SetAutoFocus(false); reasonInput:SetFontObject("ChatFontNormal"); reasonInput:SetMaxLetters(500)
    reasonInput:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    reasonInput:SetScript("OnEditFocusGained", function() reasonShell:SetBackdropBorderColor(0.87, 0.60, 0.31, 1) end)
    reasonInput:SetScript("OnEditFocusLost", function() reasonShell:SetBackdropBorderColor(0.28, 0.31, 0.37, 1) end)
    reasonScroll:SetScrollChild(reasonInput)
    reasonInput:SetScript("OnCursorChanged", function(_, _, y, _, height)
        local offset = reasonScroll:GetVerticalScroll()
        if -y < offset then reasonScroll:SetVerticalScroll(-y)
        elseif -y + height > offset + 86 then reasonScroll:SetVerticalScroll(-y + height - 86) end
    end)
    label(editor, "Quick reasons", 18, -249)
    for i, preset in ipairs({ "Toxic chat", "Left group", "Ninja loot" }) do
        button(editor, preset, 106, 18 + (i - 1) * 115, -270, function()
            local existing = clean(reasonInput:GetText(), 500)
            reasonInput:SetText(existing and (existing .. "; " .. preset) or preset)
            reasonInput:SetFocus(); refresh()
        end)
    end
    local addButton, removeButton, warnButton
    local function feedback(text) statusText:SetText(text) end
    local function selectPlayer(name)
        selectedName, removeArmed, clearArmed = name, false, false
        local entry = name and db.entries[key(name)]
        nameInput:SetText(name or ""); reasonInput:SetText(entry and entry.reason or "")
        reasonScroll:SetVerticalScroll(0)
        refresh()
    end
    button(editor, "Use target", 105, 255, -40, function()
        if UnitExists("target") and UnitIsPlayer and UnitIsPlayer("target") then
            local name = unitName("target")
            if name then chatPerson = nil; transcript:ClearFocus(); selectPlayer(name); reasonInput:SetFocus(); return end
        end
        feedback("Target a player first, or choose one from the list.")
    end)
    local function save()
        local name = clean(nameInput:GetText(), 100)
        local updating = name and db.entries[key(name)]
        if API.Add(nameInput:GetText(), reasonInput:GetText()) then
            selectedName = name; reasonInput:ClearFocus(); nameInput:ClearFocus()
            feedback(updating and "Reason updated." or "Added to your blacklist."); refresh()
        else feedback("Choose a player and enter a reason first.") end
    end
    addButton = button(editor, "Add to blacklist", 346, 18, -318, save)
    addButton:SetBackdropColor(0.46, 0.23, 0.10, 1)
    addButton:SetBackdropBorderColor(0.92, 0.57, 0.27, 1)
    removeButton = button(editor, "Remove", 166, 18, -355, function()
        if not removeArmed then removeArmed = true; removeButton:SetText("Confirm removal"); return end
        API.Remove(nameInput:GetText()); removeArmed = false; refresh(); feedback("Removed from your blacklist.")
    end)
    warnButton = button(editor, "Share warning", 166, 198, -355, function()
        local name = clean(nameInput:GetText(), 100)
        local entry = name and db.entries[key(name)]
        if entry then showWarning(entry) end
    end)
    button(editor, "New / clear selection", 346, 18, -396, function()
        chatPerson = nil; transcript:ClearFocus(); selectPlayer(nil); nameInput:SetFocus()
    end)
    nameInput:SetScript("OnTextChanged", function() removeArmed = false; if refresh then refresh() end end)
    reasonInput:SetScript("OnTextChanged", function() if refresh then refresh() end end)
    nameInput:SetScript("OnTabPressed", function(self) self:ClearFocus(); reasonInput:SetFocus() end)
    nameInput:SetScript("OnEnterPressed", function(self) self:ClearFocus(); reasonInput:SetFocus() end)
    reasonInput:SetScript("OnTabPressed", function(self) self:ClearFocus(); nameInput:SetFocus() end)
    local chatHint = label(window, "", 24, -165)
    chatHint:SetWidth(506); chatHint:SetWordWrap(false)
    chatHint:SetTextColor(0.60, 0.67, 0.77)
    local chatPeopleRows = {}
    local allMessages = button(window, "All messages", 192, 24, -204, function()
        chatPerson = nil; transcript:ClearFocus(); selectPlayer(nil); refresh()
    end)
    for i = 1, 7 do
        local row = button(window, "", 192, 24, -240 - (i - 1) * 36, function() end)
        row.title = label(row, "", 8, -7)
        row.title:SetFontObject("GameFontHighlightSmall"); row.title:SetWidth(176); row.title:SetWordWrap(false)
        row.title:SetJustifyH("LEFT")
        chatPeopleRows[i] = row
    end
    local peoplePage = label(window, "", 30, -514)
    peoplePage:SetParent(listShell); peoplePage:ClearAllPoints(); peoplePage:SetPoint("TOPLEFT", 12, -318)
    local chatShell = CreateFrame("Frame", nil, window, "BackdropTemplate")
    chatShell:SetPoint("TOPLEFT", 240, -196); chatShell:SetSize(296, 336)
    chatShell:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    chatShell:SetBackdropColor(0.035, 0.044, 0.061, 1); chatShell:SetBackdropBorderColor(0.23, 0.26, 0.32, 1)
    local scroll = CreateFrame("ScrollFrame", nil, window, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 250, -204); scroll:SetSize(258, 318)
    scroll:SetFrameLevel(chatShell:GetFrameLevel() + 1)
    transcript = CreateFrame("EditBox", nil, scroll)
    transcript:SetMultiLine(true); transcript:SetAutoFocus(false); transcript:SetFontObject("ChatFontNormal")
    transcript:SetWidth(252); transcript:SetHeight(318)
    transcript:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    scroll:SetScrollChild(transcript)
    transcript:SetScript("OnEditFocusLost", function() if refresh then refresh() end end)
    local copyButton = button(window, "Select all / Copy", 140, 240, -538, function()
        transcript:SetFocus(); transcript:HighlightText(); feedback("Text selected. Press Ctrl+C to copy.")
    end)
    local clearButton = button(window, "Clear this chat", 146, 390, -538, function()
        if not clearArmed then clearArmed = true; return refresh() end
        if chatPerson then
            local log = db.chats[selectedTab]
            for i = #log, 1, -1 do if key(log[i].sender) == key(chatPerson) then table.remove(log, i) end end
        else db.chats[selectedTab] = {} end
        chatPerson = nil; clearArmed = false; transcript:ClearFocus(); refresh(); feedback("Chat history cleared.")
    end)
    statusText = label(window, "Select a player to get started. /blf opens this window.", 24, -586)
    statusText:SetTextColor(0.65, 0.72, 0.81)
    statusText:SetWidth(908); statusText:SetJustifyH("LEFT")
    refresh = function()
        for id, tab in pairs(tabs) do
            tab:SetBackdropColor(id == selectedTab and 0.33 or 0.12, id == selectedTab and 0.23 or 0.15, 0.17, 1)
            tab:SetBackdropBorderColor(id == selectedTab and 0.92 or 0.25, id == selectedTab and 0.57 or 0.30, 0.27, 1)
        end
        local log = db.chats[selectedTab]
        local name = clean(nameInput:GetText(), 100)
        local entry = name and db.entries[key(name)]
        editorTitle:SetText(entry and "EDIT BLACKLIST ENTRY" or "ADD A PLAYER")
        addButton:SetText(entry and "Update reason" or "Add to blacklist")
        addButton:SetEnabled(name ~= nil and clean(reasonInput:GetText(), 500) ~= nil)
        removeButton:SetEnabled(entry ~= nil); removeButton:SetText(removeArmed and "Confirm removal" or "Remove")
        warnButton:SetEnabled(entry ~= nil)
        empty:SetParent(log and chatShell or listShell)
        empty:ClearAllPoints(); empty:SetPoint("TOPLEFT", log and 14 or 24, -64)
        empty:SetWidth(log and 264 or 460)
        scroll:SetShown(log ~= nil)
        chatShell:SetShown(log ~= nil); listShell:Show()
        listShell:SetWidth(log and 210 or 518)
        editor:Show(); searchInput:Show(); searchLabel:Show()
        previous:Show(); nextPage:Show()
        previous:SetWidth(log and 92 or 100); nextPage:SetWidth(log and 92 or 100)
        nextPage:ClearAllPoints(); nextPage:SetPoint("TOPLEFT", log and 124 or 430, -538)
        pageLabel:SetShown(log == nil); peoplePage:SetShown(log ~= nil)
        allMessages:SetShown(log ~= nil)
        for _, row in ipairs(chatPeopleRows) do row:Hide() end
        copyButton:SetShown(log ~= nil); clearButton:SetShown(log ~= nil); chatHint:SetShown(log ~= nil)
        empty:Hide()
        for _, definition in ipairs(definitions) do if definition[1] == selectedTab then heading:SetText(definition[2]) end end
        for _, row in ipairs(rows) do row:Hide() end
        if log then
            searchLabel:SetText("Find character")
            local people = {}
            for _, person in ipairs(API.ChatPeople(selectedTab)) do
                if filterText == "" or string.find(string.lower(person), filterText, 1, true) then people[#people + 1] = person end
            end
            local pages = math.max(1, math.ceil(#people / 7)); page = math.min(page, pages)
            previous:SetEnabled(page > 1); nextPage:SetEnabled(page < pages)
            peoplePage:SetText(#people .. " characters  |  " .. page .. "/" .. pages)
            allMessages:SetBackdropBorderColor(not chatPerson and 0.87 or 0.25, not chatPerson and 0.60 or 0.30, 0.31, 1)
            for i, row in ipairs(chatPeopleRows) do
                local person = people[(page - 1) * 7 + i]
                if person then
                    row.person = person; row.title:SetText(person); row:Show()
                    row:SetBackdropColor(chatPerson == person and 0.23 or 0.10, chatPerson == person and 0.19 or 0.12, 0.16, 1)
                    row:SetScript("OnClick", function()
                        chatPerson = person; transcript:ClearFocus(); selectPlayer(person); reasonInput:SetFocus()
                        feedback("Review this player's chat, then enter a reason to add them.")
                    end)
                end
            end
            local lines = API.ChatLines(selectedTab, chatPerson)
            if not transcript:HasFocus() then
                transcript:SetText(table.concat(lines, "\n")); transcript:SetCursorPosition(0)
                scroll:SetVerticalScroll(0)
            end
            heading:SetText(chatPerson or (selectedTab == "whisper" and "Whisper conversations" or "Group chat participants"))
            heading:SetWidth(506); heading:SetWordWrap(false)
            chatHint:ClearAllPoints(); chatHint:SetPoint("TOPLEFT", 250, -180); chatHint:SetWidth(280)
            chatHint:SetText(chatPerson and (#lines .. " messages - " .. (selectedTab == "whisper" and "both directions" or "from this player")) or (#lines .. " messages - all characters"))
            clearButton:SetText(clearArmed and "Confirm clear" or (chatPerson and "Clear conversation" or "Clear this chat"))
            if #lines == 0 then empty:SetText("No messages captured yet.\nSelect a character to view their chat and add them to your blacklist."); empty:Show() end
            return
        end
        searchLabel:SetText("Find player / reason")
        clearArmed = false
        local list = selectedTab == "current" and db.currentGroup or db.lastGroup
        if selectedTab == "blacklist" then
            list = {}
            for _, entry in pairs(db.entries) do list[#list + 1] = entry.name end
            table.sort(list)
        end
        local filtered = {}
        for _, name in ipairs(list) do
            local entry = db.entries[key(name)]
            if filterText == "" or string.find(string.lower(name .. " " .. (entry and entry.reason or "")), filterText, 1, true) then
                filtered[#filtered + 1] = name
            end
        end
        list = filtered
        local pages = math.max(1, math.ceil(#list / PAGE_SIZE))
        page = math.min(page, pages)
        pageLabel:SetText("Page " .. page .. " / " .. pages .. " (" .. #list .. " players)")
        previous:SetEnabled(page > 1); nextPage:SetEnabled(page < pages)
        if #list == 0 then
            empty:SetText(filterText ~= "" and "No matches. Try a different name or reason." or
                selectedTab == "current" and "You're not grouped with anyone yet.\nJoin a party, or add a player by name on the right." or
                selectedTab == "last" and "Your previous group will appear here after you leave.\nYou can still add a player by name on the right." or
                "Your blacklist is empty.\nSelect someone from your group, or type a full name.")
            empty:Show()
        end
        for i, row in ipairs(rows) do
            local name = list[(page - 1) * PAGE_SIZE + i]
            if name then
                local entry = db.entries[key(name)]
                row.title:SetText(name)
                row.detail:SetText(entry and entry.reason or "Click to add a reason")
                row.badge:SetText(entry and "|cffff9977Blacklisted|r" or "|cff88bba4Not listed|r")
                row:SetBackdropColor(selectedName == name and 0.23 or 0.10, selectedName == name and 0.19 or 0.12, 0.16, 1)
                row:SetBackdropBorderColor(selectedName == name and 0.78 or 0.19, selectedName == name and 0.55 or 0.22, selectedName == name and 0.30 or 0.27, 1)
                row:Show()
                row:SetScript("OnClick", function()
                    selectPlayer(name)
                    reasonInput:SetFocus()
                end)
            end
        end
    end
    alertFrame = panel("BlacklistForeverAlert", 600, 292)
    alertFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 240)
    artwork(alertFrame, 44, 18, -16)
    local alertTitle = label(alertFrame, "BLACKLISTED PLAYER IN YOUR GROUP", 78, -20)
    alertTitle:SetTextColor(1, 0.57, 0.40)
    local alertName = label(alertFrame, "", 78, -46)
    alertName:SetFontObject("GameFontNormalLarge")
    local alertScroll = CreateFrame("ScrollFrame", nil, alertFrame, "UIPanelScrollFrameTemplate")
    alertScroll:SetPoint("TOPLEFT", 20, -85); alertScroll:SetSize(538, 138)
    local alertBody = CreateFrame("Frame", nil, alertScroll)
    alertBody:SetSize(532, 138); alertScroll:SetScrollChild(alertBody)
    local alertText = label(alertBody, "", 0, 0)
    alertText:SetWidth(528); alertText:SetJustifyH("LEFT"); alertText:SetTextColor(0.86, 0.89, 0.94)
    local function dismiss()
        local id = table.remove(pendingOrder, 1)
        if id then pending[id] = nil end
        showAlert()
    end
    showAlert = function()
        while pendingOrder[1] and (not pending[pendingOrder[1]] or not db.entries[pendingOrder[1]]) do
            table.remove(pendingOrder, 1)
        end
        local entry = pendingOrder[1] and db.entries[pendingOrder[1]]
        if entry then
            alertName:SetText(entry.name .. (#pendingOrder > 1 and ("  +" .. (#pendingOrder - 1) .. " more") or ""))
            alertText:SetText("Reason: " .. entry.reason)
            alertBody:SetHeight(math.max(138, alertText:GetStringHeight() or 138))
            alertScroll:SetVerticalScroll(0)
            alertFrame:Show()
        else alertFrame:Hide() end
    end
    button(alertFrame, "Prepare group warning", 190, 20, -244, function()
        local entry = pendingOrder[1] and db.entries[pendingOrder[1]]
        if entry and API.Warn(entry.name) then dismiss() end
    end)
    button(alertFrame, "Dismiss / Next", 160, 220, -244, dismiss)
    button(alertFrame, "View player", 190, 390, -244, function()
        local entry = pendingOrder[1] and db.entries[pendingOrder[1]]
        selectedTab, filterText = "blacklist", ""; searchInput:SetText("")
        if entry then selectPlayer(entry.name) end
        refresh(); window:Show()
    end)
    local shareFrame = panel("BlacklistForeverShareWarning", 600, 300)
    shareFrame:SetFrameLevel(window:GetFrameLevel() + 20)
    label(shareFrame, "COPY OR SHARE WARNING", 20, -22)
    label(shareFrame, "Copy with Ctrl+C and paste anywhere. The player need not be in your group.", 20, -50)
    button(shareFrame, "Close", 64, 516, -16, function() shareFrame:Hide() end)
    local shareScroll = CreateFrame("ScrollFrame", nil, shareFrame, "UIPanelScrollFrameTemplate")
    shareScroll:SetPoint("TOPLEFT", 24, -88); shareScroll:SetSize(532, 140)
    local shareText = CreateFrame("EditBox", nil, shareScroll)
    shareText:SetWidth(526); shareText:SetHeight(140); shareText:SetMultiLine(true)
    shareText:SetAutoFocus(false); shareText:SetFontObject("ChatFontNormal")
    shareText:SetScript("OnEscapePressed", function() shareFrame:Hide() end)
    shareScroll:SetScrollChild(shareText)
    local shareName
    button(shareFrame, "Copy warning text", 180, 20, -250, function()
        shareText:SetFocus(); shareText:HighlightText()
    end)
    local prepareButton = button(shareFrame, "Prepare group chat", 200, 380, -250, function()
        if not ((IsInGroup and IsInGroup()) or (IsInRaid and IsInRaid()) or next(present) ~= nil) then
            printMessage("You are no longer in a group. Copy the warning instead."); return
        end
        if API.Warn(shareName) then shareFrame:Hide() end
    end)
    showWarning = function(entry)
        shareName = entry.name
        shareText:SetText(warning(entry)); shareText:SetCursorPosition(0); shareScroll:SetVerticalScroll(0)
        prepareButton:SetEnabled((IsInGroup and IsInGroup()) or (IsInRaid and IsInRaid()) or next(present) ~= nil)
        shareFrame:Show(); shareText:SetFocus(); shareText:HighlightText()
        return true
    end
    if UISpecialFrames then table.insert(UISpecialFrames, "BlacklistForeverWindow") end
    if UISpecialFrames then table.insert(UISpecialFrames, "BlacklistForeverShareWarning") end
end

local function toggleWindow(mouseButton)
    if mouseButton == "RightButton" then
        selectedTab, page, filterText = "blacklist", 1, ""
        searchInput:SetText(""); refresh(); window:Show()
    else
        refresh(); window:SetShown(not window:IsShown())
    end
end

local function minimapTooltip(tooltip)
    tooltip:AddLine("Blacklisted: Forever", 1, 0.72, 0.42)
    tooltip:AddLine("Left-click: open / close", 1, 1, 1)
    tooltip:AddLine("Right-click: saved blacklist", 1, 1, 1)
    tooltip:AddLine("Drag to move. /blf minimap hide to hide.", 0.65, 0.72, 0.81)
end

local function positionMinimapButton()
    if not minimapButton or minimapButton:GetParent() ~= Minimap then return end
    local angle = math.rad(db.minimap.minimapPos)
    local x, y = math.cos(angle), math.sin(angle)
    local radius = 80
    if GetMinimapShape and GetMinimapShape() == "SQUARE" then
        radius = radius / math.max(math.abs(x), math.abs(y))
    end
    minimapButton:ClearAllPoints()
    minimapButton:SetPoint("CENTER", Minimap, "CENTER", x * radius, y * radius)
end

local function createMinimapButton()
    if minimapLibrary or not Minimap then return end
    local ldb = LibStub and LibStub("LibDataBroker-1.1", true)
    local icons = LibStub and LibStub("LibDBIcon-1.0", true)
    if ldb and icons then
        brokerObject = brokerObject or ldb:NewDataObject("BlacklistForever", {
            type = "launcher", text = "Blacklisted: Forever",
            icon = EMBLEM,
            OnClick = function(_, mouseButton) toggleWindow(mouseButton) end,
            OnTooltipShow = minimapTooltip,
        })
        icons:Register("BlacklistForever", brokerObject, db.minimap)
        minimapLibrary = icons
        -- A library loaded later can replace the fallback without two visible buttons.
        if minimapButton then minimapButton:SetScript("OnUpdate", nil); minimapButton:Hide() end
        return
    end
    if minimapButton then return end
    minimapButton = CreateFrame("Button", "BlacklistForeverMinimapButton", Minimap)
    minimapButton:SetSize(32, 32); minimapButton:SetFrameStrata("MEDIUM")
    minimapButton:SetFrameLevel((Minimap:GetFrameLevel() or 0) + 8)
    minimapButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    minimapButton:RegisterForDrag("LeftButton")
    minimapButton:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    local icon = minimapButton:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(EMBLEM); icon:SetSize(24, 24); icon:SetPoint("CENTER")
    minimapButton.icon = icon
    local border = minimapButton:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(54, 54); border:SetPoint("TOPLEFT")
    minimapButton:SetScript("OnClick", function(_, mouseButton) toggleWindow(mouseButton) end)
    minimapButton:SetScript("OnEnter", function(self)
        if GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_LEFT"); minimapTooltip(GameTooltip); GameTooltip:Show()
        end
    end)
    minimapButton:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    minimapButton:SetScript("OnDragStart", function(self)
        -- Collectors own positioning after reparenting a button into their bag.
        if self:GetParent() ~= Minimap then return end
        self:SetScript("OnUpdate", function()
            local atan2 = math.atan2 or _G.atan2
            if not atan2 or not GetCursorPosition or self:GetParent() ~= Minimap then return end
            local x, y = GetCursorPosition()
            local centerX, centerY = Minimap:GetCenter()
            if not centerX or not centerY then return end
            local scale = Minimap:GetEffectiveScale()
            db.minimap.minimapPos = math.deg(atan2(y / scale - centerY, x / scale - centerX)) % 360
            positionMinimapButton()
        end)
    end)
    minimapButton:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    positionMinimapButton()
    minimapButton:SetShown(not db.minimap.hide)
end

function API.Init()
    if db then return end
    BlacklistForeverDB = BlacklistForeverDB or {}
    db = BlacklistForeverDB
    db.entries = db.entries or {}; db.lastGroup = db.lastGroup or {}
    db.currentGroup = db.currentGroup or {}; db.chats = db.chats or {}
    db.minimap = db.minimap or {}
    db.minimap.minimapPos = db.minimap.minimapPos or 225
    for _, channel in ipairs({ "party", "instance", "whisper" }) do
        db.chats[channel] = db.chats[channel] or {}
        for i, record in ipairs(db.chats[channel]) do db.chats[channel][i] = migrateChat(record) end
        while #db.chats[channel] > CHAT_LIMIT do table.remove(db.chats[channel], 1) end
    end
    for _, name in ipairs(db.sessionGroup or db.currentGroup) do session[key(name)] = name end
    -- Restore the previous session before the initial scan, including an offline departure.
    for _, name in ipairs(db.currentGroup) do present[key(name)] = name end
    buildUI()
    createMinimapButton()
    -- Alert again after login/reload, while retaining the saved group session.
    local restored = present
    API.ScanRoster()
    for id, name in pairs(present) do if restored[id] then queueAlert(name) end end
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED"); events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("GROUP_ROSTER_UPDATE")
for event in pairs(channels) do events:RegisterEvent(event) end
events:SetScript("OnEvent", function(_, event, ...)
    if event == "ADDON_LOADED" then
        if (...) == addonName then API.Init() end
        if db then createMinimapButton() end
    elseif db then
        if event == "GROUP_ROSTER_UPDATE" or event == "PLAYER_ENTERING_WORLD" then API.ScanRoster()
        else API.Log(event, ...) end
    end
end)

SLASH_BLACKLISTFOREVER1, SLASH_BLACKLISTFOREVER2 = "/blacklist", "/blf"
SlashCmdList.BLACKLISTFOREVER = function(command)
    if not db then API.Init() end
    local minimapCommand = string.lower(command or ""):match("^%s*minimap%s*(.-)%s*$")
    if minimapCommand then
        if minimapCommand == "show" then db.minimap.hide = false
        elseif minimapCommand == "hide" then db.minimap.hide = true
        elseif minimapCommand == "" then db.minimap.hide = not db.minimap.hide
        else printMessage("Use /blf minimap show or /blf minimap hide."); return end
        if minimapLibrary then
            if db.minimap.hide then minimapLibrary:Hide("BlacklistForever")
            else minimapLibrary:Show("BlacklistForever") end
        elseif minimapButton then minimapButton:SetShown(not db.minimap.hide) end
        printMessage(db.minimap.hide and "Minimap button hidden. /blf still opens the window." or "Minimap button enabled.")
        return
    end
    toggleWindow()
end
