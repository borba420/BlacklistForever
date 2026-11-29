-- Developer-only structural preview. This mock does not emulate WoW rendering.
local nodes, focus = {}, nil
local function noop() end
local methods = {}
local function new(kind, name, parent, layer)
    local node = { id = #nodes + 1, kind = kind, name = name, parent = parent,
        layer = layer, width = 0, height = 0, shown = true, enabled = true,
        level = parent and parent.level + 1 or 0, scripts = {}, text = "" }
    setmetatable(node, { __index = function(_, method) return methods[method] or noop end })
    nodes[#nodes + 1] = node
    if name then _G[name] = node end
    return node
end
function methods:SetSize(w, h) self.width, self.height = w, h end
function methods:SetWidth(w) self.width = w end
function methods:SetHeight(h) self.height = h end
function methods:SetPoint(point, relative, relativePoint, x, y)
    if type(relative) == "number" then x, y, relative, relativePoint = relative, relativePoint, self.parent, point end
    self.point = { point, relative or self.parent, relativePoint or point, x or 0, y or 0 }
end
function methods:ClearAllPoints() self.point = nil end
function methods:GetPoint() return table.unpack(self.point or {}) end
function methods:GetParent() return self.parent end
function methods:SetParent(parent)
    self.parent = parent
    if self.kind == "Texture" or self.kind == "FontString" then self.level = parent.level + 1 end
end
function methods:SetFrameLevel(value) self.level = value end
function methods:GetFrameLevel() return self.level end
function methods:CreateTexture(_, layer) return new("Texture", nil, self, layer) end
function methods:CreateFontString(_, layer, font)
    local node = new("FontString", nil, self, layer); node.font = font; return node
end
function methods:SetBackdrop(value) self.backdrop = value end
function methods:SetBackdropColor(...) self.background = { ... } end
function methods:SetBackdropBorderColor(...) self.border = { ... } end
function methods:SetColorTexture(...) self.color = { ... } end
function methods:SetTexture(value) self.texture = value end
function methods:SetTextColor(...) self.textColor = { ... } end
function methods:SetFontObject(font) self.font = font end
function methods:SetNormalFontObject(font) self.font = font end
function methods:SetJustifyH(justify) self.justify = justify end
function methods:SetWordWrap(value) self.wordWrap = value end
function methods:SetMultiLine(value) self.multiline = value end
function methods:SetTextInsets(left, right, top, bottom) self.insets = { left, right, top, bottom } end
function methods:SetText(text)
    self.text = text
    if self.scripts.OnTextChanged then self.scripts.OnTextChanged(self) end
end
function methods:GetText() return self.text end
function methods:GetStringHeight() return 36 end
function methods:SetScript(event, callback) self.scripts[event] = callback end
function methods:SetEnabled(value) self.enabled = value end
function methods:SetClampedToScreen(value) self.clamped = value end
function methods:Show() self.shown = true end
function methods:Hide() self.shown = false end
function methods:SetShown(value) self.shown = value end
function methods:IsShown() return self.shown end
function methods:SetFocus()
    if focus and focus ~= self then focus:ClearFocus() end
    focus = self
    if self.scripts.OnEditFocusGained then self.scripts.OnEditFocusGained(self) end
end
function methods:ClearFocus()
    if focus == self then focus = nil; if self.scripts.OnEditFocusLost then self.scripts.OnEditFocusLost(self) end end
end
function methods:HasFocus() return focus == self end
function methods:SetScrollChild(child) self.scrollChild = child; child.parent = self; child.point = { "TOPLEFT", self, "TOPLEFT", 0, 0 } end
function methods:SetVerticalScroll(value) self.scrollOffset = value end
function methods:GetVerticalScroll() return self.scrollOffset or 0 end
function CreateFrame(kind, name, parent) return new(kind, name, parent) end
UIParent = new("Frame", "UIParent"); UIParent:SetSize(1100, 760)
SlashCmdList, UISpecialFrames = {}, {}
DEFAULT_CHAT_FRAME = { AddMessage = noop }
function canaccessvalue() return true end
function IsInRaid() return false end
local units = { player = { "You", "Dawn" }, party1 = { "Ada", "Oak" }, party2 = { "Bran", "Stone" }, party3 = { "Elara", "Moonfall" } }
function UnitName(unit) if units[unit] then return table.unpack(units[unit]) end end
function UnitExists(unit) return units[unit] ~= nil end
function UnitIsUnit(a, b) return a == b end
function date() return "21:42:18" end
local api = {}
assert(loadfile("BlacklistForever.lua"))("BlacklistForever", api)
api.Init()
api.Add("Ada-Oak", "Left the dungeon after the first boss. Refused to return the group's loot.")
api.Log("CHAT_MSG_PARTY", "Ready when everyone is here.", "Bran-Stone")
api.Log("CHAT_MSG_PARTY", "Please wait for the healer before pulling.", "Elara-Moonfall")
api.Log("CHAT_MSG_PARTY", "I'm leaving after this boss.", "Ada-Oak")
api.Log("CHAT_MSG_PARTY", "Please leave the loot for the group.", "Ada-Oak")
api.Log("CHAT_MSG_WHISPER", "Are you still looking for a healer?", "Elara-Moonfall")
api.Log("CHAT_MSG_WHISPER_INFORM", "Yes, we have one spot. I'll invite you.", "Elara-Moonfall")
api.Log("CHAT_MSG_WHISPER", "Great, I'll be at the entrance shortly.", "Elara-Moonfall")
api.Log("CHAT_MSG_WHISPER", "Can you send another invite?", "Bran-Stone")
api.Log("CHAT_MSG_WHISPER_INFORM", "Sure, one moment.", "Bran-Stone")
SlashCmdList.BLACKLISTFOREVER()
for _, node in ipairs(nodes) do
    if node.kind == "Button" and type(rawget(node, "title")) == "table" and node.title.text == "Ada-Oak" then node.scripts.OnClick(node); break end
end
BlacklistForeverAlert:Hide()
local mode = arg and arg[1] or "main"
if mode == "chat" or mode == "whisper" then
    local tab = mode == "chat" and "Party chat" or "Whispers"
    local person = mode == "chat" and "Ada-Oak" or "Elara-Moonfall"
    for _, node in ipairs(nodes) do if node.text == tab and node.scripts.OnClick then node.scripts.OnClick(node); break end end
    for _, node in ipairs(nodes) do if rawget(node, "person") == person and node.shown and node.scripts.OnClick then node.scripts.OnClick(node); break end end
elseif mode == "share" then
    for _, node in ipairs(nodes) do if node.text == "Share warning" and node.scripts.OnClick then node.scripts.OnClick(node); break end end
    BlacklistForeverWindow:Hide()
elseif mode == "alert" then BlacklistForeverWindow:Hide(); BlacklistForeverAlert:Show()
elseif mode == "empty" then
    for _, node in ipairs(nodes) do if node.text == "Last group" and node.scripts.OnClick then node.scripts.OnClick(node); break end end
end
local anchors = { TOPLEFT = { 0, 0 }, TOP = { 0.5, 0 }, TOPRIGHT = { 1, 0 }, LEFT = { 0, 0.5 }, CENTER = { 0.5, 0.5 }, RIGHT = { 1, 0.5 }, BOTTOMLEFT = { 0, 1 }, BOTTOM = { 0.5, 1 }, BOTTOMRIGHT = { 1, 1 } }
local function position(node)
    if node == UIParent then return 0, 0 end
    local point = rawget(node, "point") or { "TOPLEFT", rawget(node, "parent") or UIParent, "TOPLEFT", 0, 0 }
    local relative = point[2] or UIParent
    local rx, ry = position(relative)
    local a, b = anchors[point[1]], anchors[point[3]]
    local x, y = rx + relative.width * b[1] - node.width * a[1] + point[4], ry + relative.height * b[2] - node.height * a[2] - point[5]
    if rawget(node, "clamped") then
        x = math.max(0, math.min(UIParent.width - node.width, x))
        y = math.max(0, math.min(UIParent.height - node.height, y))
    end
    return x, y
end
local function visible(node)
    local parent = rawget(node, "parent")
    return node.shown and (not parent or visible(parent))
end
local function json(value)
    if value == nil then return "null" end
    if type(value) == "string" then return '"' .. value:gsub('\\', '\\\\'):gsub('"', '\\"'):gsub('\n', '\\n'):gsub('\r', '\\r'):gsub('\t', '\\t') .. '"' end
    if type(value) == "boolean" or type(value) == "number" then return tostring(value) end
    local items = {}
    if #value > 0 then for _, item in ipairs(value) do items[#items + 1] = json(item) end; return "[" .. table.concat(items, ",") .. "]" end
    for k, item in pairs(value) do items[#items + 1] = json(k) .. ":" .. json(item) end
    return "{" .. table.concat(items, ",") .. "}"
end
local output = {}
for _, node in ipairs(nodes) do
    if node ~= UIParent and visible(node) then
        local x, y = position(node)
        output[#output + 1] = { id = node.id, kind = node.kind, x = x, y = y, width = node.width,
            height = node.height, level = node.level, layer = rawget(node, "layer"), text = node.text,
            background = rawget(node, "background"), border = rawget(node, "border"), color = rawget(node, "color"),
            textColor = rawget(node, "textColor"), font = rawget(node, "font"), texture = rawget(node, "texture"),
            enabled = node.enabled, justify = rawget(node, "justify"), wordWrap = rawget(node, "wordWrap"),
            multiline = rawget(node, "multiline"), insets = rawget(node, "insets") }
    end
end
print(json(output))
