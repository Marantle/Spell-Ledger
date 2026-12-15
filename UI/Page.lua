local _, SL = ...

-- The quest parchment with scrolling text on it, for the window's right side
-- and the login popup.

-- readable on parchment, where the game's bright green and red aren't
local INK = CreateColor(0.18, 0.12, 0.06)
local BETTER, WORSE, OLD = CreateColor(0, 0.32, 0), CreateColor(0.55, 0, 0), CreateColor(0.38, 0.3, 0.2)

local Page = {}

function Page:Clear()
    for i = 1, self.used do
        self.texts[i]:Hide()
    end
    self.used, self.y = 0, 8
    self.scroll:SetVerticalScroll(0)
end

function Page:Text(font, text, gap, color)
    self.used = self.used + 1
    local fs = self.texts[self.used]
    if not fs then
        fs = self.child:CreateFontString(nil, "ARTWORK")
        fs:SetJustifyH("LEFT")
        self.texts[self.used] = fs
    end
    fs:SetFontObject(font)
    fs:SetTextColor((color or INK):GetRGB())
    self.y = self.y + gap
    fs:ClearAllPoints()
    fs:SetPoint("TOPLEFT", 8, -self.y)
    fs:SetWidth(self.child:GetWidth() - 16)
    fs:SetText(text)
    fs:Show()
    self.y = self.y + fs:GetStringHeight()
end

function Page:Lines(change)
    if #change.lines == 0 then
        self:Text("QuestFont", "Your class can't learn this anymore.", 4, WORSE)
    end
    for _, line in ipairs(change.lines) do
        local way, text, now = unpack(line)
        if way == 2 then
            self:Text("QuestFont", "Removed: " .. text, 6, OLD)
        elseif way == 4 then
            self:Text("QuestFont", "Before: " .. text, 6, OLD)
            self:Text("QuestFont", "Now: " .. now, 6)
        else
            self:Text("QuestFont", text, 6, way == 1 and BETTER or way == -1 and WORSE or nil)
        end
    end
end

function Page:Finish()
    self.child:SetHeight(self.y + 12)
end

-- parent is an InsetFrameTemplate frame. Its width comes along because anchors
-- haven't given it one yet when the window is made.
function SL.CreatePage(parent, width)
    local page = CreateFromMixins(Page)
    page.texts, page.used, page.y = {}, 0, 0

    local bg = parent:CreateTexture(nil, "BACKGROUND", nil, 1)
    bg:SetAtlas("QuestBG-Parchment")
    bg:SetPoint("TOPLEFT", 3, -3)
    bg:SetPoint("BOTTOMRIGHT", -3, 3)

    local scroll = CreateFrame("ScrollFrame", nil, parent, "ScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 6, -6)
    scroll:SetPoint("BOTTOMRIGHT", -24, 6)
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(width - 30, 1)
    scroll:SetScrollChild(child)
    page.scroll, page.child = scroll, child
    return page
end
