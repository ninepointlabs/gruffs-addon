-- Minimal flat dark theme + widget kit matching the Nine Point Labs Forever addons.
local _, ns = ...

local UI = {}
ns.UI = UI

local WHITE = "Interface\\Buttons\\WHITE8x8"
UI.WHITE = WHITE

UI.C = {
    bg = { 0.051, 0.051, 0.078, 0.98 },
    head = { 0.063, 0.063, 0.094, 1 },
    side = { 0.059, 0.059, 0.090, 1 },
    card = { 0.086, 0.086, 0.122, 1 },
    cardHover = { 0.122, 0.122, 0.169, 1 },
    border = { 0.165, 0.165, 0.220, 1 },
    softBorder = { 0.137, 0.137, 0.184, 1 },
    text = { 0.925, 0.925, 0.953 },
    dim = { 0.640, 0.640, 0.722 },
    label = { 0.608, 0.608, 0.690 },
    good = { 0.431, 0.906, 0.627 },
    goodBg = { 0.071, 0.196, 0.110, 1 },
    bad = { 1.00, 0.40, 0.40 },
    warn = { 1.00, 0.757, 0.302 },
    warnBg = { 0.227, 0.165, 0.063, 1 },
    info = { 0.620, 0.773, 1.00 },
    infoBg = { 0.114, 0.145, 0.251, 1 },
}

function UI.Hex(c)
    return ("|cff%02x%02x%02x"):format(c[1] * 255, c[2] * 255, c[3] * 255)
end

function UI.Accent()
    return ns.SpecAccent()
end

function UI.Backdrop(frame, bg, border)
    if not frame.SetBackdrop and Mixin and BackdropTemplateMixin then
        Mixin(frame, BackdropTemplateMixin)
    end
    if frame.SetBackdrop then
        frame:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
        frame:SetBackdropColor(unpack(bg or UI.C.card))
        frame:SetBackdropBorderColor(unpack(border or UI.C.border))
    end
end

local FONT = "Fonts\\FRIZQT__.TTF"
function UI.Font(fs, size, flags)
    if fs and fs.SetFont then fs:SetFont(FONT, size or 13, flags or "") end
    return fs
end

function UI.Text(parent, size, color, layer)
    local fs = parent:CreateFontString(nil, layer or "OVERLAY")
    UI.Font(fs, size or 13)
    if fs.SetTextColor then fs:SetTextColor(unpack(color or UI.C.text)) end
    if fs.SetJustifyH then fs:SetJustifyH("LEFT") end
    if fs.SetWordWrap then fs:SetWordWrap(true) end
    return fs
end

function UI.Button(parent, label, width, height, onClick)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(width or 100, height or 28)
    UI.Backdrop(b, { 0.125, 0.125, 0.169, 1 }, { 0.227, 0.227, 0.298, 1 })
    b.label = UI.Text(b, 12)
    b.label:SetPoint("CENTER")
    b.label:SetJustifyH("CENTER")
    b.label:SetWordWrap(false)
    b.label:SetText(label or "")
    b:SetScript("OnEnter", function(self)
        if self.SetBackdropColor then self:SetBackdropColor(unpack(UI.C.cardHover)) end
        if self.tip then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self.tip, 1, 1, 1, 1, true)
            GameTooltip:Show()
        end
    end)
    b:SetScript("OnLeave", function(self)
        if self.SetBackdropColor then self:SetBackdropColor(unpack(self.active and UI.C.cardHover or { 0.125, 0.125, 0.169, 1 })) end
        GameTooltip:Hide()
    end)
    if onClick then b:SetScript("OnClick", onClick) end
    function b:SetActive(on)
        self.active = on
        if self.SetBackdropColor then self:SetBackdropColor(unpack(on and UI.C.cardHover or { 0.125, 0.125, 0.169, 1 })) end
        if self.SetBackdropBorderColor then self:SetBackdropBorderColor(unpack(on and UI.Accent() or { 0.227, 0.227, 0.298, 1 })) end
        self.label:SetTextColor(unpack(on and { 1, 1, 1 } or UI.C.text))
    end
    return b
end

function UI.Check(parent, label, getter, setter)
    local b = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    b:SetSize(22, 22)
    local fs = UI.Text(b, 12, UI.C.text)
    fs:SetPoint("LEFT", b, "RIGHT", 4, 0)
    fs:SetText(label)
    b.textLabel = fs
    b:SetChecked(getter() and true or false)
    b:SetScript("OnClick", function(self) setter(self:GetChecked() and true or false) end)
    return b
end
