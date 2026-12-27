-- UIFramework.lua - UNIFIED NEAR-BLACK BACKGROUND WITH BLACK BORDERS AND FULLY CUSTOM ELEMENTS

-- PERFORMANCE: Localized global functions
local pairs, ipairs, type, tostring = pairs, ipairs, type, tostring
local math_floor, math_ceil, math_max, math_min, math_abs = math.floor, math.ceil, math.max, math.min, math.abs
local table_insert = table.insert
local CreateFrame = CreateFrame
local C_Timer = C_Timer

local function InitializeUIFramework()
    local WR = _G.SummonAssist
    if not WR then
        C_Timer.After(0.1, InitializeUIFramework)
        return
    end

    -- A window that has just been asked for comes up over a moment instead of
    -- all at once: shown at alpha 0, then to the alpha it had, a step on every
    -- drawn frame. One OnUpdate does every fade and runs only while one is
    -- under way.
    local fadeDriver
    local fading = {}
    local function FadeIn(frame, dur)
        if not frame then return end
        local r = fading[frame]
        local to = r and r.to or frame:GetAlpha() or 1
        if to <= 0 then to = 1 end
        frame:SetAlpha(0)
        frame:Show()
        fading[frame] = { t0 = GetTime(), dur = dur or 0.3, to = to }
        if not fadeDriver then
            fadeDriver = CreateFrame("Frame")
            fadeDriver:SetScript("OnUpdate", function(self)
                local now, any = GetTime(), false
                for f, rec in pairs(fading) do
                    local t = (now - rec.t0) / rec.dur
                    if t >= 1 or not f:IsShown() then
                        f:SetAlpha(rec.to)
                        fading[f] = nil
                    else
                        f:SetAlpha(rec.to * (1 - (1 - t) * (1 - t)))
                        any = true
                    end
                end
                if not any then self:Hide() end
            end)
        end
        fadeDriver:Show()
    end
    WR.FadeIn = FadeIn

    WR.UI = {}
    
    -- Initialize tracking tables (FontSystem also creates these, but ensure they exist)
    WR.trackedFonts = WR.trackedFonts or {}
    WR.trackedTextures = WR.trackedTextures or {}

    -- Dynamic color getters - these call WR:GetColor() for customizable colors
    local function GetWindowBG()
        if WR.GetColor then
            return WR:GetColor("ui", "windowBackground")
        end
        return {r = 0.08, g = 0.08, b = 0.08, a = 0.90}
    end
    
    local function GetElementBG()
        if WR.GetColor then
            return WR:GetColor("ui", "elementBackground")
        end
        return {r = 0.12, g = 0.12, b = 0.12, a = 0.9}
    end
    
    local function GetCardBG()
        if WR.GetColor then
            return WR:GetColor("ui", "cardBackground")
        end
        return {r = 0.06, g = 0.06, b = 0.06, a = 1}
    end
    
    local function GetBorderNormal()
        if WR.GetColor then
            return WR:GetColor("ui", "borderNormal")
        end
        return {r = 0, g = 0, b = 0, a = 1}
    end
    
    local function GetBorderHover()
        if WR.GetColor then
            return WR:GetColor("ui", "borderHover")
        end
        return {r = 0.85, g = 0.65, b = 0.25, a = 1}
    end
    
    local function GetAccentGold()
        if WR.GetColor then
            return WR:GetColor("ui", "accentGold")
        end
        return {r = 0.85, g = 0.65, b = 0.25, a = 1}
    end
    
    local function GetHeaderBG()
        if WR.GetColor then
            return WR:GetColor("ui", "headerBackground")
        end
        return {r = 0.1, g = 0.1, b = 0.1, a = 1}
    end
    
    local function GetHeaderText()
        if WR.GetColor then
            return WR:GetColor("ui", "headerText")
        end
        return {r = 1, g = 0.82, b = 0, a = 1}
    end
    
    local function GetButtonNormalBG()
        if WR.GetColor then
            return WR:GetColor("buttons", "normalBackground")
        end
        return {r = 0.15, g = 0.15, b = 0.15, a = 1}
    end
    
    local function GetButtonHoverBG()
        if WR.GetColor then
            return WR:GetColor("buttons", "hoverBackground")
        end
        return {r = 0.22, g = 0.22, b = 0.22, a = 1}
    end
    
    local function GetButtonPressedBG()
        if WR.GetColor then
            return WR:GetColor("buttons", "pressedBackground")
        end
        return {r = 0.06, g = 0.06, b = 0.06, a = 1}
    end
    
    local function GetButtonDisabledBG()
        if WR.GetColor then
            return WR:GetColor("buttons", "disabledBackground")
        end
        return {r = 0.06, g = 0.06, b = 0.06, a = 0.5}
    end
    
    local function GetButtonConfiguredBG()
        if WR.GetColor then
            return WR:GetColor("buttons", "configuredBackground")
        end
        return {r = 0.1, g = 0.2, b = 0.1, a = 1}
    end
    
    local function GetButtonConfiguredHover()
        if WR.GetColor then
            return WR:GetColor("buttons", "configuredHover")
        end
        return {r = 0.15, g = 0.28, b = 0.15, a = 1}
    end
    
    local function GetButtonTextNormal()
        if WR.GetColor then
            return WR:GetColor("text", "buttonNormal")
        end
        return {r = 0.9, g = 0.9, b = 0.9, a = 1}
    end
    
    local function GetButtonTextHover()
        if WR.GetColor then
            return WR:GetColor("text", "buttonHover")
        end
        return {r = 1, g = 0.9, b = 0.7, a = 1}
    end
    
    local function GetButtonTextDisabled()
        if WR.GetColor then
            return WR:GetColor("text", "buttonDisabled")
        end
        return {r = 0.5, g = 0.5, b = 0.5, a = 1}
    end
    
    local function GetButtonTextConfigured()
        if WR.GetColor then
            return WR:GetColor("text", "buttonActive")
        end
        return {r = 0.6, g = 1, b = 0.6, a = 1}
    end
    
    local function GetCloseNormal()
        if WR.GetColor then
            return WR:GetColor("buttons", "closeNormal")
        end
        return {r = 0.9, g = 0.2, b = 0.2, a = 1}
    end
    
    local function GetCloseHover()
        if WR.GetColor then
            return WR:GetColor("buttons", "closeHover")
        end
        return {r = 1, g = 0.3, b = 0.3, a = 1}
    end
    
    local function GetXNormal()
        if WR.GetColor then
            return WR:GetColor("buttons", "xNormal")
        end
        return {r = 0.6, g = 0.6, b = 0.6, a = 1}
    end
    
    local function GetCheckboxBG()
        if WR.GetColor then
            return WR:GetColor("checkbox", "background")
        end
        return {r = 0.1, g = 0.1, b = 0.1, a = 1}
    end
    
    local function GetCheckboxCheckmark()
        if WR.GetColor then
            return WR:GetColor("checkbox", "checkmark")
        end
        return {r = 0.3, g = 1, b = 0.3, a = 1}
    end
    
    local function GetDropdownBG()
        if WR.GetColor then
            return WR:GetColor("dropdown", "background")
        end
        return {r = 0.12, g = 0.12, b = 0.12, a = 0.98}
    end
    
    local function GetDropdownItemHover()
        if WR.GetColor then
            return WR:GetColor("dropdown", "itemHover")
        end
        return {r = 0.18, g = 0.18, b = 0.18, a = 1}
    end
    
    local function GetDropdownArrow()
        if WR.GetColor then
            return WR:GetColor("dropdown", "arrow")
        end
        return {r = 0.6, g = 0.6, b = 0.6, a = 1}
    end
    
    local function GetTextNormal()
        if WR.GetColor then
            return WR:GetColor("text", "normal")
        end
        return {r = 0.9, g = 0.9, b = 0.9, a = 1}
    end
    
    local function GetTextGray()
        if WR.GetColor then
            return WR:GetColor("text", "gray")
        end
        return {r = 0.6, g = 0.6, b = 0.6, a = 1}
    end
    
    local function GetSidebarSelected()
        if WR.GetColor then
            return WR:GetColor("sidebar", "buttonSelected")
        end
        return {r = 0.12, g = 0.22, b = 0.12, a = 1}
    end
    
    local function GetSidebarTextNormal()
        if WR.GetColor then
            return WR:GetColor("text", "menuNormal")
        end
        return {r = 0.75, g = 0.75, b = 0.75, a = 1}
    end
    
    local function GetSidebarTextSelected()
        if WR.GetColor then
            return WR:GetColor("text", "menuSelected")
        end
        return {r = 0.5, g = 1, b = 0.5, a = 1}
    end
    
    -- Default texture (fallback if font system not loaded yet)
    local DEFAULT_TEXTURE = "Interface\\AddOns\\SummonAssist\\Media\\normTex"
    
    -- Helper to get the button texture from font system
    local function GetButtonTexture()
        if WR.GetTexturePath then
            return WR:GetTexturePath()
        end
        return DEFAULT_TEXTURE
    end
    
    -- Expose texture getter publicly for other files to use
    function WR.UI.GetButtonTexture()
        return GetButtonTexture()
    end
    
    -- Also add to WR directly for convenience
    function WR:GetButtonTexture()
        return GetButtonTexture()
    end
    
    -- Helper to register a texture for tracking
    local function RegisterTexture(textureObj)
        if textureObj and WR.trackedTextures then
            table.insert(WR.trackedTextures, textureObj)
        end
    end

    -- Fixed UI constants for optimal display
    local BASE = {
        -- Button dimensions
        BUTTON_WIDTH = 200,
        BUTTON_HEIGHT = 32,
        SMALL_BUTTON_WIDTH = 140,
        SMALL_BUTTON_HEIGHT = 28,
        
        -- Input elements
        SLIDER_WIDTH = 280,
        SLIDER_HEIGHT = 18,
        DROPDOWN_WIDTH = 220,
        DROPDOWN_HEIGHT = 28,
        
        EDITBOX_WIDTH = 120,
        EDITBOX_HEIGHT = 24,
        CHECKBOX_SIZE = 20,
        
        -- Typography
        FONT_SIZE_TINY = 9,
        FONT_SIZE_SMALL = 11,
        FONT_SIZE_NORMAL = 12,
        FONT_SIZE_MEDIUM = 14,
        FONT_SIZE_LARGE = 16,
        FONT_SIZE_HEADER = 18,
        FONT_SIZE_TITLE = 20,
        
        -- Spacing system
        SPACING_MICRO = 3,
        SPACING_TINY = 6,
        SPACING_SMALL = 12,
        SPACING_NORMAL = 18,
        SPACING_LARGE = 28,
        SPACING_SECTION = 40,
        SPACING_MAJOR = 55,
        
        -- Layout constants
        MARGIN = 20,
        CONTENT_PADDING = 15,
        SCROLLBAR_WIDTH = 20,
        BORDER_WIDTH = 1,
        
        -- Fixed window sizing for optimal display
        WINDOW_WIDTH = 950,
        WINDOW_HEIGHT = 700,
        
        -- UI element heights
        ELEMENT_HEIGHTS = {
            button = 32,
            checkbox = 24,
            slider = 45,
            dropdown = 35,
            text = 16,
            section_header = 30
        }
    }

    -- ============================================================================
    -- LOCAL COLOR CONSTANTS (for fallback/direct use)
    -- ============================================================================
    local C = {
        black = {0, 0, 0, 1},
        transparent = {0.1, 0.1, 0.1, 0},
        whiteHint = {1, 1, 1, 0.05},
        green = {0.2, 1, 0.2, 1},
        darkGray = {0.2, 0.2, 0.2, 0.8},
        buttonBg = {0.18, 0.18, 0.18, 0.9},
    }

    -- Professional font creation with font system integration
    local function CreateProfessionalFontString(parent, layer, size, outline)
        local fontString = parent:CreateFontString(nil, layer or "OVERLAY")
        local fontSize = size or BASE.FONT_SIZE_NORMAL
        local fontOutline = outline or "OUTLINE"
        
        -- Use custom font system if available
        if WR.ApplyCustomFont then
            WR:ApplyCustomFont(fontString, fontSize, fontOutline)
        else
            fontString:SetFont("Fonts\\FRIZQT__.TTF", fontSize, fontOutline)
        end
        
        -- Store metadata for font updates
        fontString._wrFontSize = fontSize
        fontString._wrFontOutline = fontOutline
        
        -- Track for font updates
        if WR.trackedFonts then
            table.insert(WR.trackedFonts, fontString)
        end
        
        return fontString
    end

    -- Simple border system - BLACK borders
    function WR.UI:CreateSimpleBorder(frame, borderWidth)
        local borders = {}
        borderWidth = borderWidth or BASE.BORDER_WIDTH
        
        -- Validate frame is actually a frame, not a texture
        if not frame or not frame.CreateTexture then
            return borders
        end
        
        -- Get border color from color picker system, fallback to black
        local borderColor = {0, 0, 0, 1}
        if WR.GetColor then
            local col = WR:GetColor("ui", "borderNormal")
            if col then
                borderColor = {col.r, col.g, col.b, col.a or 1}
            end
        end
        
        -- Create simple border lines
        borders.top = frame:CreateTexture(nil, "OVERLAY")
        borders.top:SetColorTexture(borderColor[1], borderColor[2], borderColor[3], borderColor[4])
        borders.top:SetPoint("TOPLEFT", 0, 0)
        borders.top:SetPoint("TOPRIGHT", 0, 0)
        borders.top:SetHeight(borderWidth)
        
        borders.bottom = frame:CreateTexture(nil, "OVERLAY")
        borders.bottom:SetColorTexture(borderColor[1], borderColor[2], borderColor[3], borderColor[4])
        borders.bottom:SetPoint("BOTTOMLEFT", 0, 0)
        borders.bottom:SetPoint("BOTTOMRIGHT", 0, 0)
        borders.bottom:SetHeight(borderWidth)
        
        borders.left = frame:CreateTexture(nil, "OVERLAY")
        borders.left:SetColorTexture(borderColor[1], borderColor[2], borderColor[3], borderColor[4])
        borders.left:SetPoint("TOPLEFT", 0, 0)
        borders.left:SetPoint("BOTTOMLEFT", 0, 0)
        borders.left:SetWidth(borderWidth)
        
        borders.right = frame:CreateTexture(nil, "OVERLAY")
        borders.right:SetColorTexture(borderColor[1], borderColor[2], borderColor[3], borderColor[4])
        borders.right:SetPoint("TOPRIGHT", 0, 0)
        borders.right:SetPoint("BOTTOMRIGHT", 0, 0)
        borders.right:SetWidth(borderWidth)
        
        return borders
    end
    -- X Close Button - two rotated lines, no background, turns red on hover
    function WR.UI:CreateXCloseButton(parent, size, onClick)
        size = size or 24
        local btn = CreateFrame("Button", nil, parent)
        btn:SetSize(size, size)
        btn:EnableMouse(true)
        
        -- Two rotated lines forming X
        local xSize = math.floor(size * 0.5)
        local xThickness = 2
        
        local xNormColor = GetXNormal()
        
        local x1 = btn:CreateTexture(nil, "ARTWORK")
        x1:SetSize(xSize, xThickness)
        x1:SetPoint("CENTER")
        x1:SetColorTexture(xNormColor.r, xNormColor.g, xNormColor.b, 1)
        x1:SetRotation(math.rad(45))
        btn.x1 = x1
        
        local x2 = btn:CreateTexture(nil, "ARTWORK")
        x2:SetSize(xSize, xThickness)
        x2:SetPoint("CENTER")
        x2:SetColorTexture(xNormColor.r, xNormColor.g, xNormColor.b, 1)
        x2:SetRotation(math.rad(-45))
        btn.x2 = x2
        
        -- Fetch colors dynamically in handlers for live updates
        btn:SetScript("OnEnter", function(self)
            local hoverColor = GetCloseHover()
            self.x1:SetColorTexture(hoverColor.r, hoverColor.g, hoverColor.b, 1)
            self.x2:SetColorTexture(hoverColor.r, hoverColor.g, hoverColor.b, 1)
        end)
        btn:SetScript("OnLeave", function(self)
            local normColor = GetXNormal()
            self.x1:SetColorTexture(normColor.r, normColor.g, normColor.b, 1)
            self.x2:SetColorTexture(normColor.r, normColor.g, normColor.b, 1)
        end)
        if onClick then
            btn:SetScript("OnClick", onClick)
        end
        
        return btn
    end
    -- CUSTOM ELVUI-STYLE BUTTON CREATION WITH MELLI TEXTURE
    function WR.UI:CreateStyledButton(parent, text, width, height, fontSize)
        local button = CreateFrame("Button", nil, parent)
        button:SetSize(width or BASE.BUTTON_WIDTH, height or BASE.BUTTON_HEIGHT)
        
        -- Background with Melli texture (ElvUI style)
        button.bg = button:CreateTexture(nil, "BACKGROUND")
        button.bg:SetAllPoints()
        button.bg:SetTexture(GetButtonTexture())
        local btnBg = GetButtonNormalBG()
        button.bg:SetVertexColor(btnBg.r, btnBg.g, btnBg.b, 1)
        RegisterTexture(button.bg)  -- Track for texture updates
        
        -- Black border
        button.border = self:CreateSimpleBorder(button)
        
        -- Text with font system
        button.text = CreateProfessionalFontString(button, "OVERLAY", fontSize or BASE.FONT_SIZE_NORMAL, "OUTLINE")
        button.text:SetPoint("CENTER")
        button.text:SetText(text)
        button.lbl = button.text  -- alias: legacy call sites reference .lbl
        local txtNorm = GetButtonTextNormal()
        button.text:SetTextColor(txtNorm.r, txtNorm.g, txtNorm.b, 1)
        
        -- Hover highlight (subtle additive blend)
        button.highlight = button:CreateTexture(nil, "HIGHLIGHT")
        button.highlight:SetAllPoints(button.bg)
        button.highlight:SetColorTexture(C.whiteHint[1], C.whiteHint[2], C.whiteHint[3], C.whiteHint[4])
        button.highlight:SetBlendMode("ADD")
        
        -- States - respects configured state
        button:SetScript("OnEnter", function(self)
            local hoverBg = GetButtonHoverBG()
            local configHover = GetButtonConfiguredHover()
            if self.isConfigured then
                self.bg:SetVertexColor(configHover.r, configHover.g, configHover.b, 1)
            else
                self.bg:SetVertexColor(hoverBg.r, hoverBg.g, hoverBg.b, 1)
            end
        end)
        
        button:SetScript("OnLeave", function(self)
            local normBg = GetButtonNormalBG()
            local configBg = GetButtonConfiguredBG()
            if self.isConfigured then
                self.bg:SetVertexColor(configBg.r, configBg.g, configBg.b, 1)
            else
                self.bg:SetVertexColor(normBg.r, normBg.g, normBg.b, 1)
            end
        end)
        
        button:SetScript("OnMouseDown", function(self)
            if self:IsEnabled() then
                local pressedBg = GetButtonPressedBG()
                self.bg:SetVertexColor(pressedBg.r, pressedBg.g, pressedBg.b, 1)
            end
        end)
        
        button:SetScript("OnMouseUp", function(self)
            if self:IsEnabled() then
                local hoverBg = GetButtonHoverBG()
                local configHover = GetButtonConfiguredHover()
                if self.isConfigured then
                    self.bg:SetVertexColor(configHover.r, configHover.g, configHover.b, 1)
                else
                    self.bg:SetVertexColor(hoverBg.r, hoverBg.g, hoverBg.b, 1)
                end
            end
        end)
        
        -- Disabled state
        button:SetScript("OnDisable", function(self)
            local txtDisabled = GetButtonTextDisabled()
            local disabledBg = GetButtonDisabledBG()
            self.text:SetTextColor(txtDisabled.r, txtDisabled.g, txtDisabled.b, 1)
            self.bg:SetVertexColor(disabledBg.r, disabledBg.g, disabledBg.b, disabledBg.a or 0.5)
        end)
        
        button:SetScript("OnEnable", function(self)
            local normBg = GetButtonNormalBG()
            local txtNorm = GetButtonTextNormal()
            local configBg = GetButtonConfiguredBG()
            local txtConfig = GetButtonTextConfigured()
            if self.isConfigured then
                self.text:SetTextColor(txtConfig.r, txtConfig.g, txtConfig.b, 1)
                self.bg:SetVertexColor(configBg.r, configBg.g, configBg.b, 1)
            else
                self.text:SetTextColor(txtNorm.r, txtNorm.g, txtNorm.b, 1)
                self.bg:SetVertexColor(normBg.r, normBg.g, normBg.b, 1)
            end
        end)
        
        button:EnableMouse(true)
        
        return button
    end

    -- EditBox — textures drawn directly on the EB (no wrapper frame, no click interception)
    function WR.UI:CreateEditBox(parent, width, height, placeholder)
        height = height or 22
        local eb = CreateFrame("EditBox", nil, parent)
        if width and width > 0 then eb:SetWidth(width) end
        eb:SetHeight(height)
        eb:SetAutoFocus(false)
        eb:SetMaxLetters(48)
        if WR.ApplyCustomFont then WR:ApplyCustomFont(eb, 11, "OUTLINE") end
        local nc = GetTextNormal()
        eb:SetTextColor(nc.r, nc.g, nc.b, 1)
        eb:SetTextInsets(5, 5, 2, 2)
        local bg = eb:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetTexture(GetButtonTexture())
        local ebg = GetElementBG()
        bg:SetVertexColor(ebg.r, ebg.g, ebg.b, ebg.a or 1)
        RegisterTexture(bg)
        self:CreateSimpleBorder(eb)
        if placeholder then
            local ph = eb:CreateFontString(nil, "OVERLAY")
            if WR.ApplyCustomFont then WR:ApplyCustomFont(ph, 10, "OUTLINE") end
            ph:SetPoint("LEFT", eb, "LEFT", 5, 0)
            ph:SetText(placeholder)
            local gc = GetTextGray()
            ph:SetTextColor(gc.r, gc.g, gc.b, 1)
            eb._ph = ph  -- stored so external callers can hide/show it
            eb:HookScript("OnTextChanged", function(s) ph:SetShown(s:GetText() == "") end)
        end
        return eb
    end

    -- Settings card — titled panel with a gold accent bar
    function WR.UI:CreateCard(parent, yPos, title, padding)
        padding = padding or 10
        local cbg = GetCardBG()
        local card = CreateFrame("Frame", nil, parent)
        card:SetPoint("TOPLEFT",  parent, "TOPLEFT",   padding, yPos)
        card:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -padding, yPos)
        card:SetHeight(60)
        local bg = card:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetTexture(GetButtonTexture())
        bg:SetVertexColor(cbg.r, cbg.g, cbg.b, cbg.a or 1)
        RegisterTexture(bg)
        self:CreateSimpleBorder(card)
        local accent = card:CreateTexture(nil, "ARTWORK")
        local ag = GetAccentGold()
        accent:SetColorTexture(ag.r, ag.g, ag.b, ag.a or 1)
        accent:SetWidth(2)
        accent:SetPoint("TOPLEFT", card, "TOPLEFT", 0, -4)
        accent:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 0, 4)
        if title then
            local h = CreateProfessionalFontString(card, "OVERLAY", BASE.FONT_SIZE_SMALL, "OUTLINE")
            h:SetPoint("TOPLEFT", card, "TOPLEFT", 12, -8)
            h:SetText(title)
            local hc = GetHeaderText()
            h:SetTextColor(hc.r, hc.g, hc.b, 1)
        end
        function card:SetCH(h) self:SetHeight(math.max(40, h + 18)) end
        return card
    end

    -- Embeddable scroll region — returns (scrollFrame, scrollChild, scrollBar).
    -- isResizingFn (optional) lets a caller defer width-sync work during a drag.
    function WR.UI:CreateScrollRegion(parent, topOff, botPad, isResizingFn)
        topOff = topOff or 0; botPad = botPad or 0
        local SW = 12
        local sf = CreateFrame("ScrollFrame", nil, parent)
        sf:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, topOff)
        sf:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -(SW+2), botPad)
        local sc = CreateFrame("Frame", nil, sf)
        sc:SetPoint("TOPLEFT"); sc:SetHeight(500); sf:SetScrollChild(sc)

        local function SyncWidth()
            if isResizingFn and isResizingFn() then return end
            local pw = parent:GetWidth(); if pw and pw > SW + 4 then sc:SetWidth(pw - SW - 2) end
        end
        SyncWidth()
        sf:HookScript("OnSizeChanged", SyncWidth)
        sf:HookScript("OnShow", SyncWidth)
        parent:HookScript("OnShow", SyncWidth)

        local sb = CreateFrame("Slider", nil, parent)
        sb:SetWidth(SW)
        sb:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, topOff)
        sb:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, botPad)
        sb:SetOrientation("VERTICAL"); sb:SetMinMaxValues(0, 0); sb:SetValue(0)
        local st = sb:CreateTexture(nil, "BACKGROUND"); st:SetAllPoints()
        st:SetTexture(GetButtonTexture())
        local trackC = WR:GetColor("scrollbar", "track")
        st:SetVertexColor(trackC.r, trackC.g, trackC.b, trackC.a or 1)
        RegisterTexture(st)
        self:CreateSimpleBorder(sb)
        local sth = sb:CreateTexture(nil, "OVERLAY")
        sth:SetTexture("Interface\\Buttons\\WHITE8X8")
        local thumbC = WR:GetColor("scrollbar", "thumb")
        sth:SetVertexColor(thumbC.r, thumbC.g, thumbC.b, thumbC.a or 1)
        sth:SetSize(SW, 30); sb:SetThumbTexture(sth)
        sb:SetScript("OnValueChanged", function(_, v) sf:SetVerticalScroll(v) end)
        parent:EnableMouseWheel(true)
        parent:SetScript("OnMouseWheel", function(_, d)
            local mn, mx = sb:GetMinMaxValues()
            sb:SetValue(math.max(mn, math.min(mx, sb:GetValue() - d * 30)))
        end)
        local function UpdateRange()
            local ch = sc:GetHeight() or 0; local vh = sf:GetHeight() or 0
            sb:SetMinMaxValues(0, math.max(0, ch - vh))
        end
        sc:HookScript("OnSizeChanged", UpdateRange); sf:HookScript("OnSizeChanged", UpdateRange)
        return sf, sc, sb
    end

    -- Equal-width tab bar with selected/hover states (texture-based to match the UI).
    -- onSelect(id) runs on selection; the caller positions the returned frame and
    -- calls :Layout() on resize and :Select(id, true) to switch tabs.
    function WR.UI:CreateTabBar(parent, tabDefs, height, fontSize, onSelect)
        local SPACING = 2
        local bar = CreateFrame("Frame", nil, parent)
        bar:SetHeight(height)
        bar.buttons = {}
        bar.active = nil
        bar._onSelect = onSelect

        for i, td in ipairs(tabDefs) do
            local btn = CreateFrame("Button", nil, bar)
            btn:SetHeight(height)
            local bg = btn:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints()
            bg:SetTexture(GetButtonTexture())
            local nb = WR:GetColor("sidebar", "buttonNormal")
            bg:SetVertexColor(nb.r, nb.g, nb.b, 1)
            RegisterTexture(bg)
            btn._bg = bg
            self:CreateSimpleBorder(btn)
            local lbl = CreateProfessionalFontString(btn, "OVERLAY", fontSize, "OUTLINE")
            lbl:SetAllPoints(); lbl:SetJustifyH("CENTER"); lbl:SetJustifyV("MIDDLE"); lbl:SetText(td.l)
            local nc = GetTextNormal(); lbl:SetTextColor(nc.r, nc.g, nc.b, 1)
            btn.lbl = lbl
            btn.tid = td.id
            btn:SetScript("OnEnter", function(s)
                if bar.active ~= s.tid then
                    local c = WR:GetColor("sidebar", "buttonHover"); s._bg:SetVertexColor(c.r, c.g, c.b, 1)
                end
            end)
            btn:SetScript("OnLeave", function(s)
                if bar.active ~= s.tid then
                    local c = WR:GetColor("sidebar", "buttonNormal"); s._bg:SetVertexColor(c.r, c.g, c.b, 1)
                end
            end)
            btn:SetScript("OnClick", function(s) bar:Select(s.tid, true) end)
            bar.buttons[i] = btn
        end

        function bar:Select(id, fireCallback)
            self.active = id
            for _, tb in ipairs(self.buttons) do
                local sel = (tb.tid == id)
                local cb = sel and WR:GetColor("sidebar", "buttonSelected") or WR:GetColor("sidebar", "buttonNormal")
                local ct = sel and WR:GetColor("text", "menuSelected") or WR:GetColor("text", "normal")
                tb._bg:SetVertexColor(cb.r, cb.g, cb.b, 1)
                tb.lbl:SetTextColor(ct.r, ct.g, ct.b, 1)
            end
            if fireCallback and self._onSelect then self._onSelect(id) end
        end

        function bar:Layout()
            local cw = self:GetWidth(); if not cw or cw <= 1 then return end
            local n = #self.buttons; if n == 0 then return end
            local tw = math.floor((cw - (n - 1) * SPACING) / n)
            for i, tb in ipairs(self.buttons) do
                tb:SetWidth(tw); tb:ClearAllPoints()
                if i == 1 then tb:SetPoint("LEFT", self, "LEFT", 0, 0)
                else tb:SetPoint("LEFT", self.buttons[i - 1], "RIGHT", SPACING, 0) end
                tb:SetPoint("TOP", self, "TOP", 0, 0); tb:SetPoint("BOTTOM", self, "BOTTOM", 0, 0)
            end
        end

        bar:HookScript("OnSizeChanged", function() bar:Layout() end)
        return bar
    end
    -- CUSTOM CHECKBOX WITH BLACK BORDER
    function WR.UI:CreateCheckbox(parent, text, checked)
        local checkboxFrame = CreateFrame("Frame", nil, parent)
        checkboxFrame:SetSize(BASE.CHECKBOX_SIZE + 200, BASE.CHECKBOX_SIZE)
        
        -- Checkbox button
        local checkbox = CreateFrame("CheckButton", nil, checkboxFrame)
        checkbox:SetSize(BASE.CHECKBOX_SIZE, BASE.CHECKBOX_SIZE)
        checkbox:SetPoint("LEFT")
        
        -- Background with Melli texture
        checkbox.bg = checkbox:CreateTexture(nil, "BACKGROUND")
        checkbox.bg:SetAllPoints()
        checkbox.bg:SetTexture(GetButtonTexture())
        local cbBg = GetCheckboxBG()
        checkbox.bg:SetVertexColor(cbBg.r, cbBg.g, cbBg.b, 1)
        RegisterTexture(checkbox.bg)  -- Track for texture updates
        
        -- Black border
        checkbox.border = self:CreateSimpleBorder(checkbox)
        
        -- Check mark (X style)
        checkbox.check = checkbox:CreateTexture(nil, "ARTWORK")
        checkbox.check:SetSize(BASE.CHECKBOX_SIZE - 6, BASE.CHECKBOX_SIZE - 6)
        checkbox.check:SetPoint("CENTER")
        checkbox.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
        local checkCol = GetCheckboxCheckmark()
        checkbox.check:SetVertexColor(checkCol.r, checkCol.g, checkCol.b, 1)
        
        -- ===== NUCLEAR FIX: Override SetChecked to ALWAYS sync visual =====
        local originalSetChecked = checkbox.SetChecked
        checkbox.SetChecked = function(self, value)
            -- Call original function first
            originalSetChecked(self, value)
            
            -- IMMEDIATELY sync checkmark visibility - NO EXCEPTIONS
            if value then
                if self.check then self.check:Show() end
            else
                if self.check then self.check:Hide() end
            end
        end
        -- ==================================================================
        
        -- Initialize checked state (uses our overridden SetChecked)
        checkbox:SetChecked(checked and true or false)
        
        -- No OnClick needed - WoW's CheckButton handles the toggle automatically
        -- Our overridden SetChecked will sync visuals whenever the state changes
        
        -- Hover effect
        checkbox:SetScript("OnEnter", function(self)
            local hoverBg = GetButtonHoverBG()
            self.bg:SetVertexColor(hoverBg.r, hoverBg.g, hoverBg.b, 1)
        end)
        
        checkbox:SetScript("OnLeave", function(self)
            local normBg = GetCheckboxBG()
            self.bg:SetVertexColor(normBg.r, normBg.g, normBg.b, 1)
        end)
        
        -- Text label with font system
        checkbox.Text = CreateProfessionalFontString(checkboxFrame, "OVERLAY", BASE.FONT_SIZE_NORMAL, "OUTLINE")
        checkbox.Text:SetPoint("LEFT", checkbox, "RIGHT", 8, 0)
        checkbox.Text:SetText(text)
        local txtNorm = GetButtonTextNormal()
        checkbox.Text:SetTextColor(txtNorm.r, txtNorm.g, txtNorm.b, 1)
        
        -- Store references
        checkbox.parentFrame = checkboxFrame
        checkboxFrame.checkbox = checkbox
        
        return checkbox
    end

    -- CUSTOM SLIDER WITH BLACK BORDER AND CLICKABLE TEXT
    function WR.UI:CreateSlider(parent, min, max, value, step)
        -- FIXED: Handle nil value by using min as default
        if value == nil then
            value = min
        end
        
        local sliderFrame = CreateFrame("Frame", nil, parent)
        sliderFrame:SetSize(BASE.SLIDER_WIDTH, 30)
        
        -- Slider track background with Melli texture
        local trackBg = sliderFrame:CreateTexture(nil, "BACKGROUND")
        trackBg:SetPoint("LEFT", 10, 0)
        trackBg:SetPoint("RIGHT", -10, 0)
        trackBg:SetHeight(8)
        trackBg:SetTexture(GetButtonTexture())
        local elemBg = GetElementBG()
        trackBg:SetVertexColor(elemBg.r, elemBg.g, elemBg.b, 1)
        RegisterTexture(trackBg)  -- Track for texture updates
        sliderFrame.trackBg = trackBg
        
        -- Black border for track
        local trackBorder = {}
        trackBorder.top = sliderFrame:CreateTexture(nil, "BORDER")
        trackBorder.top:SetColorTexture(C.black[1], C.black[2], C.black[3], C.black[4])
        trackBorder.top:SetPoint("TOPLEFT", trackBg, "TOPLEFT")
        trackBorder.top:SetPoint("TOPRIGHT", trackBg, "TOPRIGHT")
        trackBorder.top:SetHeight(1)
        
        trackBorder.bottom = sliderFrame:CreateTexture(nil, "BORDER")
        trackBorder.bottom:SetColorTexture(C.black[1], C.black[2], C.black[3], C.black[4])
        trackBorder.bottom:SetPoint("BOTTOMLEFT", trackBg, "BOTTOMLEFT")
        trackBorder.bottom:SetPoint("BOTTOMRIGHT", trackBg, "BOTTOMRIGHT")
        trackBorder.bottom:SetHeight(1)
        
        trackBorder.left = sliderFrame:CreateTexture(nil, "BORDER")
        trackBorder.left:SetColorTexture(C.black[1], C.black[2], C.black[3], C.black[4])
        trackBorder.left:SetPoint("TOPLEFT", trackBg, "TOPLEFT")
        trackBorder.left:SetPoint("BOTTOMLEFT", trackBg, "BOTTOMLEFT")
        trackBorder.left:SetWidth(1)
        
        trackBorder.right = sliderFrame:CreateTexture(nil, "BORDER")
        trackBorder.right:SetColorTexture(C.black[1], C.black[2], C.black[3], C.black[4])
        trackBorder.right:SetPoint("TOPRIGHT", trackBg, "TOPRIGHT")
        trackBorder.right:SetPoint("BOTTOMRIGHT", trackBg, "BOTTOMRIGHT")
        trackBorder.right:SetWidth(1)
        
        -- Slider itself
        local slider = CreateFrame("Slider", nil, sliderFrame)
        slider:SetPoint("LEFT", 10, 0)
        slider:SetPoint("RIGHT", -10, 0)
        slider:SetHeight(20)
        slider:SetOrientation("HORIZONTAL")
        slider:SetMinMaxValues(min, max)
        slider:SetValue(value)
        slider:SetValueStep(step)
        slider:SetObeyStepOnDrag(true)
        
        -- Thumb texture (slider knob)
        local thumb = slider:CreateTexture(nil, "ARTWORK")
        thumb:SetSize(16, 16)
        thumb:SetTexture("Interface\\AddOns\\SummonAssist\\Media\\knobSquare")
        slider:SetThumbTexture(thumb)
        
        -- Container for text/editbox area
        local textContainer = CreateFrame("Frame", nil, sliderFrame)
        textContainer:SetSize(60, 20)
        textContainer:SetPoint("BOTTOM", sliderFrame, "BOTTOM", 0, -8)
        
        -- Display text (visible by default)
        local displayText = CreateProfessionalFontString(textContainer, "OVERLAY", BASE.FONT_SIZE_SMALL, "OUTLINE")
        displayText:SetPoint("CENTER")
        displayText:SetText(tostring(math.floor(value)))
        displayText:SetTextColor(1, 1, 1, 1)
        
        -- Clickable button overlay to make text clickable
        local clickButton = CreateFrame("Button", nil, textContainer)
        clickButton:SetAllPoints()
        clickButton:EnableMouse(true)
        
        -- Hover effect - no text color change
        clickButton:SetScript("OnEnter", function(self)
            -- No text color change on hover
        end)
        
        clickButton:SetScript("OnLeave", function(self)
            -- No text color change on hover
        end)
        
        -- EditBox frame (hidden by default)
        local editBoxFrame = CreateFrame("Frame", nil, sliderFrame)
        editBoxFrame:SetSize(60, 20)
        editBoxFrame:SetPoint("BOTTOM", sliderFrame, "BOTTOM", 0, -8)
        editBoxFrame:Hide()
        
        -- EditBox background
        local editBg = editBoxFrame:CreateTexture(nil, "BACKGROUND")
        editBg:SetAllPoints()
        local elemBg = GetElementBG()
        editBg:SetColorTexture(elemBg.r, elemBg.g, elemBg.b, elemBg.a)
        
        -- EditBox border
        local editBorder = self:CreateSimpleBorder(editBoxFrame)
        
        -- Editable EditBox
        local editBox = CreateFrame("EditBox", nil, editBoxFrame)
        editBox:SetSize(54, 18)
        editBox:SetPoint("CENTER")
        editBox:SetAutoFocus(false)
        editBox:SetMaxLetters(6)
        editBox:SetNumeric(true)
        
        -- Apply font system to editbox
        if WR.ApplyCustomFont then
            WR:ApplyCustomFont(editBox, BASE.FONT_SIZE_SMALL, "OUTLINE")
        end
        
        editBox:SetTextColor(1, 1, 1, 1)
        editBox:SetJustifyH("CENTER")
        
        -- Function to show editbox
        local function ShowEditBox()
            textContainer:Hide()
            editBoxFrame:Show()
            editBox:SetText(displayText:GetText())
            editBox:SetFocus()
            editBox:HighlightText()
            editBg:SetColorTexture(C.buttonBg[1], C.buttonBg[2], C.buttonBg[3], C.buttonBg[4])
        end
        
        -- Function to hide editbox
        local function HideEditBox()
            editBox:ClearFocus()
            editBoxFrame:Hide()
            textContainer:Show()
        end
        
        -- Click to edit
        clickButton:SetScript("OnClick", function(self)
            ShowEditBox()
        end)
        
        -- EditBox focus lost
        editBox:SetScript("OnEditFocusLost", function(self)
            HideEditBox()
        end)
        
        -- Handle text input
        editBox:SetScript("OnEnterPressed", function(self)
            local inputValue = tonumber(self:GetText())
            if inputValue then
                -- Clamp value to min/max
                inputValue = math.max(min, math.min(max, inputValue))
                -- Round to nearest step
                inputValue = math.floor((inputValue / step) + 0.5) * step
                inputValue = math.floor(inputValue)
                
                slider:SetValue(inputValue)
                displayText:SetText(tostring(inputValue))
            else
                -- Invalid input, reset to current slider value
                displayText:SetText(tostring(math.floor(slider:GetValue())))
            end
            HideEditBox()
        end)
        
        editBox:SetScript("OnEscapePressed", function(self)
            HideEditBox()
        end)
        
        -- PERFORMANCE FIX: Throttle slider updates to prevent FPS drops
        local lastUpdateTime = 0
        local updateThrottle = 0.05  -- Update every 50ms max
        local pendingUpdate = false
        local pendingValue = nil
        
        local function DoSliderUpdate(val)
            val = math.floor(val)
            displayText:SetText(tostring(val))
            
            if editBoxFrame:IsShown() then
                editBox:SetText(tostring(val))
            end
        end
        
        slider:SetScript("OnValueChanged", function(self, val)
            local currentTime = GetTime()
            
            -- Always update immediately if mouse is not dragging
            if not self:IsMouseOver() or not IsMouseButtonDown("LeftButton") then
                DoSliderUpdate(val)
                lastUpdateTime = currentTime
                pendingUpdate = false
                return
            end
            
            -- Throttle during drag
            if currentTime - lastUpdateTime >= updateThrottle then
                DoSliderUpdate(val)
                lastUpdateTime = currentTime
                pendingUpdate = false
            else
                -- Queue update for later
                pendingUpdate = true
                pendingValue = val
            end
        end)
        
        -- Handle final update when mouse released
        slider:SetScript("OnMouseUp", function(self)
            if pendingUpdate and pendingValue then
                DoSliderUpdate(pendingValue)
                pendingUpdate = false
                pendingValue = nil
            end
        end)
        
        -- Store references
        slider.Text = displayText  -- For backward compatibility
        slider.displayText = displayText
        slider.editBox = editBox
        slider.parentFrame = sliderFrame
        sliderFrame.slider = slider
        
        -- Make slider mimic frame positioning behavior
        local originalSetPoint = slider.SetPoint
        slider.SetPoint = function(self, ...)
            sliderFrame:SetPoint(...)
        end
        
        slider.realShow = slider.Show
        slider.Show = function(self)
            sliderFrame:Show()
            self:realShow()
        end
        
        slider.realHide = slider.Hide
        slider.Hide = function(self)
            sliderFrame:Hide()
            self:realHide()
        end
        
        return slider
    end

    -- CUSTOM DROPDOWN WITH BLACK BORDER AND STYLED MENU - CLASSIC COMPATIBLE
    -- ========================================================================
    -- SCROLLABLE DROPDOWN - Custom dropdown with scroll support
    -- ========================================================================
    function WR.UI:CreateScrollableDropdown(parent, width, defaultText, maxVisible)
        width = width or BASE.DROPDOWN_WIDTH
        maxVisible = maxVisible or 5
        local itemHeight = 20
        local scrollBarWidth = 12
        
        -- Get dynamic colors
        local btnNorm = GetButtonNormalBG()
        local btnHover = GetButtonHoverBG()
        local dropBg = GetDropdownBG()
        local dropItemHover = GetDropdownItemHover()
        local dropArrow = GetDropdownArrow()
        local txtNorm = GetTextNormal()
        local checkColor = GetCheckboxCheckmark()
        local scrollThumbColor = WR:GetColor("scrollbar", "thumb")
        local scrollTrackColor = WR:GetColor("scrollbar", "track")
        
        -- Create main container (the button part)
        local container = CreateFrame("Frame", "SA_ScrollDropdown_" .. math.random(10000, 99999), parent)
        container:SetSize(width, BASE.DROPDOWN_HEIGHT)
        
        -- Background with Melli texture
        local bg = container:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetTexture(GetButtonTexture())
        bg:SetVertexColor(btnNorm.r, btnNorm.g, btnNorm.b, 1)
        RegisterTexture(bg)  -- Track for texture updates
        container.bg = bg
        
        -- Black border
        local border = self:CreateSimpleBorder(container)
        
        -- Text display
        local text = CreateProfessionalFontString(container, "OVERLAY", BASE.FONT_SIZE_NORMAL, "OUTLINE")
        text:SetPoint("LEFT", 8, 0)
        text:SetPoint("RIGHT", -22, 0)
        text:SetJustifyH("LEFT")
        text:SetText(defaultText or "Select...")
        text:SetTextColor(txtNorm.r, txtNorm.g, txtNorm.b, 1)
        container.text = text
        
        -- Arrow texture
        local arrow = container:CreateTexture(nil, "ARTWORK")
        arrow:SetSize(10, 10)
        arrow:SetPoint("RIGHT", -8, 0)
        arrow:SetTexture("Interface\\AddOns\\SummonAssist\\Media\\arrow")
        arrow:SetVertexColor(dropArrow.r, dropArrow.g, dropArrow.b, 1)
        container.arrow = arrow
        
        -- Store colors for hover
        container.btnNorm = btnNorm
        container.btnHover = btnHover
        
        -- Hover effect for main button - brighten only
        container:EnableMouse(true)
        container:SetScript("OnEnter", function(self)
            bg:SetVertexColor(self.btnHover.r, self.btnHover.g, self.btnHover.b, 1)
        end)
        
        container:SetScript("OnLeave", function(self)
            bg:SetVertexColor(self.btnNorm.r, self.btnNorm.g, self.btnNorm.b, 1)
        end)
        
        -- Create dropdown menu frame (hidden by default)
        local menuHeight = (maxVisible * itemHeight) + 4
        local menu = CreateFrame("Frame", container:GetName() .. "_Menu", UIParent)
        menu:SetSize(width, menuHeight)
        menu:SetPoint("TOPLEFT", container, "BOTTOMLEFT", 0, -2)
        menu:SetFrameStrata("FULLSCREEN_DIALOG")
        menu:SetFrameLevel(100)
        menu:Hide()
        
        -- Menu background
        local menuBg = menu:CreateTexture(nil, "BACKGROUND")
        menuBg:SetAllPoints()
        menuBg:SetTexture(GetButtonTexture())
        menuBg:SetVertexColor(dropBg.r, dropBg.g, dropBg.b, 1)
        
        -- Menu border
        self:CreateSimpleBorder(menu)
        
        -- Create ScrollFrame
        local scrollFrame = CreateFrame("ScrollFrame", container:GetName() .. "_ScrollFrame", menu)
        scrollFrame:SetPoint("TOPLEFT", 2, -2)
        scrollFrame:SetPoint("BOTTOMRIGHT", -(scrollBarWidth + 2), 2)
        
        -- Create scroll child (content holder)
        local scrollChild = CreateFrame("Frame", nil, scrollFrame)
        scrollChild:SetWidth(width - scrollBarWidth - 6)
        scrollFrame:SetScrollChild(scrollChild)
        
        -- Create custom scrollbar
        local scrollBar = CreateFrame("Slider", container:GetName() .. "_ScrollBar", menu)
        scrollBar:SetWidth(scrollBarWidth - 2)
        scrollBar:SetPoint("TOPRIGHT", menu, "TOPRIGHT", -2, -2)
        scrollBar:SetPoint("BOTTOMRIGHT", menu, "BOTTOMRIGHT", -2, 2)
        scrollBar:SetOrientation("VERTICAL")
        scrollBar:SetMinMaxValues(0, 1)
        scrollBar:SetValue(0)
        
        -- Scrollbar track
        local track = scrollBar:CreateTexture(nil, "BACKGROUND")
        track:SetAllPoints()
        track:SetTexture(GetButtonTexture())
        track:SetVertexColor(scrollTrackColor.r, scrollTrackColor.g, scrollTrackColor.b, 1)
        
        -- Scrollbar thumb
        local thumb = scrollBar:CreateTexture(nil, "OVERLAY")
        thumb:SetTexture("Interface\\AddOns\\SummonAssist\\Media\\scrollThumb")
        thumb:SetVertexColor(scrollThumbColor.r, scrollThumbColor.g, scrollThumbColor.b, 1)
        thumb:SetWidth(scrollBarWidth - 2)
        thumb:SetHeight(30)
        scrollBar:SetThumbTexture(thumb)
        
        -- Link scrollbar to scrollframe
        scrollBar:SetScript("OnValueChanged", function(self, value)
            scrollFrame:SetVerticalScroll(value)
        end)
        
        -- Close menu when parent hierarchy hides
        local function CheckParentVisibility()
            local p = parent
            while p do
                if not p:IsShown() then
                    menu:Hide()
                    return
                end
                p = p:GetParent()
            end
        end
        
        -- Hook parent's OnHide to close dropdown
        local function HookParentHide(frame)
            if frame and not frame.wrDropdownHooked then
                frame:HookScript("OnHide", function()
                    menu:Hide()
                end)
                frame.wrDropdownHooked = true
            end
        end
        
        -- Hook the immediate parent and try to find config window
        HookParentHide(parent)
        if parent:GetParent() then
            HookParentHide(parent:GetParent())
        end
        -- Also hook WR's config frame if it exists
        C_Timer.After(0.1, function()
            if WR and WR.configFrame then
                HookParentHide(WR.configFrame)
            end
        end)
        
        -- Mouse wheel support
        local function OnMouseWheel(self, delta)
            local current = scrollBar:GetValue()
            local min, max = scrollBar:GetMinMaxValues()
            local step = itemHeight * 2
            if delta > 0 then
                scrollBar:SetValue(math.max(min, current - step))
            else
                scrollBar:SetValue(math.min(max, current + step))
            end
        end
        
        menu:EnableMouseWheel(true)
        menu:SetScript("OnMouseWheel", OnMouseWheel)
        scrollFrame:EnableMouseWheel(true)
        scrollFrame:SetScript("OnMouseWheel", OnMouseWheel)
        
        -- Store references and colors
        container.menu = menu
        container.scrollFrame = scrollFrame
        container.scrollChild = scrollChild
        container.scrollBar = scrollBar
        container.thumb = thumb
        container.items = {}
        container.selectedValue = nil
        container.isOpen = false
        container.onClick = nil
        container.dropItemHover = dropItemHover
        container.checkColor = checkColor
        container.txtNorm = txtNorm
        
        -- Toggle menu
        container:SetScript("OnMouseDown", function()
            if container.isOpen then
                menu:Hide()
                container.isOpen = false
            else
                FadeIn(menu, 0.18)
                container.isOpen = true
            end
        end)
        
        menu:SetScript("OnShow", function() container.isOpen = true end)
        menu:SetScript("OnHide", function() container.isOpen = false end)
        menu:EnableMouse(true)
        
        -- Set items function (options can include: fontPreview = true for font picker)
        function container:SetItems(items, onClick, options)
            container.onClick = onClick
            options = options or {}
            
            -- Clear old items
            for _, item in ipairs(container.items) do
                item:Hide()
                item:SetParent(nil)
            end
            wipe(container.items)
            
            -- Create items
            local totalHeight = 0
            for i, itemData in ipairs(items) do
                local itemFrame = CreateFrame("Button", nil, scrollChild)
                itemFrame:SetSize(width - scrollBarWidth - 6, itemHeight)
                itemFrame:SetPoint("TOPLEFT", 0, -totalHeight)
                
                -- Background
                local itemBg = itemFrame:CreateTexture(nil, "BACKGROUND")
                itemBg:SetAllPoints()
                itemBg:SetColorTexture(C.transparent[1], C.transparent[2], C.transparent[3], C.transparent[4])
                itemFrame.bg = itemBg
                
                -- Text
                local itemText
                local fontName = itemData.value or itemData.text or itemData
                
                -- Font preview mode: render each item in its own font
                if options.fontPreview and WR and WR.GetFontPath then
                    itemText = itemFrame:CreateFontString(nil, "OVERLAY")
                    local fontPath = WR:GetFontPath(fontName)
                    -- (a font whose file is not in this client falls back
                    -- to the game's font instead of raising an error)
                    if WR.SafeSetFont then
                        WR:SafeSetFont(itemText, fontPath, 11, "OUTLINE")
                    elseif not pcall(itemText.SetFont, itemText, fontPath, 11, "OUTLINE") or not itemText:GetFont() then
                        itemText:SetFont("Fonts\\FRIZQT__.TTF", 11, "OUTLINE")
                    end
                    -- Don't track font preview items - they use specific fonts
                else
                    itemText = CreateProfessionalFontString(itemFrame, "OVERLAY", 11, "OUTLINE")
                end
                
                itemText:SetPoint("LEFT", 6, 0)
                itemText:SetPoint("RIGHT", -20, 0)
                itemText:SetJustifyH("LEFT")
                itemText:SetText(itemData.text or itemData)
                itemText:SetTextColor(container.txtNorm.r, container.txtNorm.g, container.txtNorm.b, 1)
                itemFrame.label = itemText
                itemFrame.isFontPreview = options.fontPreview
                
                -- Check mark (tracked)
                local check = CreateProfessionalFontString(itemFrame, "OVERLAY", 10, "OUTLINE")
                check:SetPoint("RIGHT", -4, 0)
                check:SetText("")
                check:SetTextColor(container.checkColor.r, container.checkColor.g, container.checkColor.b, 1)
                itemFrame.check = check
                
                -- Store value
                itemFrame.value = itemData.value or itemData
                itemFrame.displayText = itemData.text or itemData
                itemFrame.dropItemHover = container.dropItemHover
                
                -- Hover
                itemFrame:SetScript("OnEnter", function(self)
                    self.bg:SetColorTexture(self.dropItemHover.r, self.dropItemHover.g, self.dropItemHover.b, 1)
                end)
                itemFrame:SetScript("OnLeave", function(self)
                    self.bg:SetColorTexture(C.transparent[1], C.transparent[2], C.transparent[3], C.transparent[4])
                end)
                
                -- Click
                itemFrame:SetScript("OnClick", function()
                    container.selectedValue = itemFrame.value
                    text:SetText(itemFrame.displayText)
                    
                    -- Update checks
                    for _, item in ipairs(container.items) do
                        item.check:SetText("")
                    end
                    check:SetText("*")
                    
                    menu:Hide()
                    container.isOpen = false
                    
                    if container.onClick then
                        container.onClick(itemFrame.value, itemFrame.displayText)
                    end
                end)
                
                table.insert(container.items, itemFrame)
                totalHeight = totalHeight + itemHeight
            end
            
            -- Set scroll child height
            scrollChild:SetHeight(math.max(totalHeight, 1))
            
            -- Update menu height
            local visibleItems = math.min(#items, maxVisible)
            local newMenuHeight = (visibleItems * itemHeight) + 4
            menu:SetHeight(newMenuHeight)
            
            -- Configure scrollbar
            local visibleHeight = newMenuHeight - 4
            local maxScroll = math.max(0, totalHeight - visibleHeight)
            
            if maxScroll > 0 then
                scrollBar:Show()
                scrollBar:SetMinMaxValues(0, maxScroll)
                scrollBar:SetValue(0)
                
                -- Thumb size proportional to visible ratio
                local thumbHeight = math.max(20, (visibleHeight / totalHeight) * visibleHeight)
                thumb:SetHeight(thumbHeight)
            else
                scrollBar:Hide()
            end
            
            -- Reset scroll
            scrollFrame:SetVerticalScroll(0)
        end
        
        -- Set selected value
        function container:SetSelectedValue(value, displayText)
            container.selectedValue = value
            if displayText then
                text:SetText(displayText)
            end
            for _, item in ipairs(container.items) do
                if item.value == value then
                    item.check:SetText("*")
                else
                    item.check:SetText("")
                end
            end
        end
        
        -- Get selected value
        function container:GetSelectedValue()
            return container.selectedValue
        end
        
        return container
    end
    -- DEAD CODE REMOVED: ForceCheckboxSync was never called anywhere

    -- ============================================================================
    -- ANIMATION SYSTEM
    -- Simple, clean animation utilities for smooth UI transitions
    -- ============================================================================
    
    WR.UI.Animations = {}
    
    -- Easing functions for smooth animations
    local function EaseOutQuad(t)
        return 1 - (1 - t) * (1 - t)
    end
    
    local function EaseInOutQuad(t)
        if t < 0.5 then
            return 2 * t * t
        else
            return 1 - ((-2 * t + 2) ^ 2) / 2
        end
    end
    
    local function EaseOutCubic(t)
        return 1 - (1 - t) ^ 3
    end
    
    local function EaseInOutCubic(t)
        if t < 0.5 then
            return 4 * t * t * t
        else
            return 1 - ((-2 * t + 2) ^ 3) / 2
        end
    end
    
    -- Get easing function by name
    local function GetEasingFunction(name)
        local easings = {
            linear = function(t) return t end,
            easeOutQuad = EaseOutQuad,
            easeInOutQuad = EaseInOutQuad,
            easeOutCubic = EaseOutCubic,
            easeInOutCubic = EaseInOutCubic
        }
        return easings[name] or easings.easeOutQuad
    end
    -- ============================================================================
    -- STYLED CONFIRMATION DIALOG
    -- ============================================================================
    -- Creates a styled confirmation popup matching the /wr UI style
    -- Usage: WR.UI:CreateConfirmDialog(title, message, onConfirm, onCancel)
    function WR.UI:CreateConfirmDialog(title, message, onConfirm, onCancel)
        -- Create or reuse the confirmation dialog frame
        local dialogName = "WRConfirmDialog"
        local dialog = _G[dialogName]
        
        if not dialog then
            dialog = CreateFrame("Frame", dialogName, UIParent, "BackdropTemplate")
            dialog:SetSize(280, 120)
            dialog:SetPoint("TOP", UIParent, "TOP", 0, -180)
            dialog:SetFrameStrata("DIALOG")
            dialog:SetFrameLevel(100)
            dialog:EnableMouse(true)
            dialog:SetMovable(true)
            dialog:RegisterForDrag("LeftButton")
            dialog:SetScript("OnDragStart", function(self) self:StartMoving() end)
            dialog:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
            
            -- Get dynamic colors
            local winBg = GetWindowBG()
            local hdrBg = GetHeaderBG()
            local hdrTxt = GetHeaderText()
            local txtNorm = GetTextNormal()
            local btnNorm = GetButtonNormalBG()
            local btnHover = GetButtonHoverBG()
            local txtGray = GetTextGray()
            local closeNorm = GetCloseNormal()
            local closeHov = GetCloseHover()
            
            -- Background matching /wr style
            dialog:SetBackdrop({
                bgFile = GetButtonTexture(),
                edgeFile = "Interface\\Buttons\\WHITE8X8",
                edgeSize = 1,
            })
            dialog:SetBackdropColor(winBg.r, winBg.g, winBg.b, 0.98)
            dialog:SetBackdropBorderColor(0, 0, 0, 1)
            
            -- Title bar background
            local titleBar = CreateFrame("Frame", nil, dialog, "BackdropTemplate")
            titleBar:SetHeight(24)
            titleBar:SetPoint("TOPLEFT", dialog, "TOPLEFT", 0, 0)
            titleBar:SetPoint("TOPRIGHT", dialog, "TOPRIGHT", 0, 0)
            titleBar:SetBackdrop({
                bgFile = GetButtonTexture(),
                edgeFile = "Interface\\Buttons\\WHITE8X8",
                edgeSize = 1,
            })
            titleBar:SetBackdropColor(hdrBg.r, hdrBg.g, hdrBg.b, 1)
            titleBar:SetBackdropBorderColor(0, 0, 0, 1)
            dialog.titleBar = titleBar
            
            -- Title text
            local titleText = CreateProfessionalFontString(titleBar, "OVERLAY", BASE.FONT_SIZE_NORMAL, "OUTLINE")
            titleText:SetPoint("LEFT", titleBar, "LEFT", 10, 0)
            titleText:SetTextColor(hdrTxt.r, hdrTxt.g, hdrTxt.b, 1)
            dialog.titleText = titleText
            
            -- X close button in top right of title bar
            local closeBtn = self:CreateXCloseButton(titleBar, 16, function()
                dialog:Hide()
                if dialog.onCancel then
                    dialog.onCancel()
                end
            end)
            closeBtn:SetPoint("RIGHT", titleBar, "RIGHT", -4, 0)
            dialog.closeBtn = closeBtn
            
            -- Gold accent line at bottom of title bar (horizontal)
            local accentLine = titleBar:CreateTexture(nil, "ARTWORK")
            accentLine:SetPoint("BOTTOMLEFT", titleBar, "BOTTOMLEFT", 0, 0)
            accentLine:SetPoint("BOTTOMRIGHT", titleBar, "BOTTOMRIGHT", 0, 0)
            accentLine:SetHeight(1)
            local accent = GetAccentGold()
            accentLine:SetColorTexture(accent.r, accent.g, accent.b, 0.6)
            dialog.accentLine = accentLine
            
            -- Message text
            local messageText = CreateProfessionalFontString(dialog, "OVERLAY", BASE.FONT_SIZE_SMALL)
            messageText:SetPoint("TOPLEFT", dialog, "TOPLEFT", 10, -32)
            messageText:SetPoint("TOPRIGHT", dialog, "TOPRIGHT", -10, -32)
            messageText:SetJustifyH("LEFT")
            messageText:SetJustifyV("TOP")
            messageText:SetWordWrap(true)
            messageText:SetTextColor(txtNorm.r, txtNorm.g, txtNorm.b, 1)
            dialog.messageText = messageText
            
            -- Confirm button (red-tinted for delete actions)
            local confirmBtn = CreateFrame("Button", nil, dialog)
            confirmBtn:SetSize(80, 22)
            confirmBtn:SetPoint("BOTTOMRIGHT", dialog, "BOTTOM", -4, 8)
            
            confirmBtn.bg = confirmBtn:CreateTexture(nil, "BACKGROUND")
            confirmBtn.bg:SetAllPoints()
            confirmBtn.bg:SetTexture(GetButtonTexture())
            confirmBtn.bg:SetVertexColor(closeNorm.r * 0.4, closeNorm.g * 0.4, closeNorm.b * 0.4, 1)
            RegisterTexture(confirmBtn.bg)
            
            confirmBtn.border = self:CreateSimpleBorder(confirmBtn)
            confirmBtn.border.top:SetColorTexture(closeNorm.r * 0.6, closeNorm.g * 0.6, closeNorm.b * 0.6, 1)
            confirmBtn.border.bottom:SetColorTexture(closeNorm.r * 0.6, closeNorm.g * 0.6, closeNorm.b * 0.6, 1)
            confirmBtn.border.left:SetColorTexture(closeNorm.r * 0.6, closeNorm.g * 0.6, closeNorm.b * 0.6, 1)
            confirmBtn.border.right:SetColorTexture(closeNorm.r * 0.6, closeNorm.g * 0.6, closeNorm.b * 0.6, 1)
            
            confirmBtn.text = CreateProfessionalFontString(confirmBtn, "OVERLAY", BASE.FONT_SIZE_SMALL, "OUTLINE")
            confirmBtn.text:SetPoint("CENTER")
            confirmBtn.text:SetText("Delete")
            confirmBtn.text:SetTextColor(closeHov.r, closeHov.g * 0.6, closeHov.b * 0.6, 1)
            
            confirmBtn.closeNorm = closeNorm
            confirmBtn.closeHov = closeHov
            
            confirmBtn:SetScript("OnEnter", function(self)
                self.bg:SetVertexColor(self.closeNorm.r * 0.5, self.closeNorm.g * 0.5, self.closeNorm.b * 0.5, 1)
                self.border.top:SetColorTexture(self.closeHov.r, self.closeHov.g, self.closeHov.b, 1)
                self.border.bottom:SetColorTexture(self.closeHov.r, self.closeHov.g, self.closeHov.b, 1)
                self.border.left:SetColorTexture(self.closeHov.r, self.closeHov.g, self.closeHov.b, 1)
                self.border.right:SetColorTexture(self.closeHov.r, self.closeHov.g, self.closeHov.b, 1)
            end)
            confirmBtn:SetScript("OnLeave", function(self)
                self.bg:SetVertexColor(self.closeNorm.r * 0.4, self.closeNorm.g * 0.4, self.closeNorm.b * 0.4, 1)
                self.border.top:SetColorTexture(self.closeNorm.r * 0.6, self.closeNorm.g * 0.6, self.closeNorm.b * 0.6, 1)
                self.border.bottom:SetColorTexture(self.closeNorm.r * 0.6, self.closeNorm.g * 0.6, self.closeNorm.b * 0.6, 1)
                self.border.left:SetColorTexture(self.closeNorm.r * 0.6, self.closeNorm.g * 0.6, self.closeNorm.b * 0.6, 1)
                self.border.right:SetColorTexture(self.closeNorm.r * 0.6, self.closeNorm.g * 0.6, self.closeNorm.b * 0.6, 1)
            end)
            confirmBtn:SetScript("OnClick", function()
                dialog:Hide()
                if dialog.onConfirm then
                    dialog.onConfirm()
                end
            end)
            dialog.confirmBtn = confirmBtn
            
            -- Cancel button
            local cancelBtn = CreateFrame("Button", nil, dialog)
            cancelBtn:SetSize(80, 22)
            cancelBtn:SetPoint("BOTTOMLEFT", dialog, "BOTTOM", 4, 8)
            
            cancelBtn.bg = cancelBtn:CreateTexture(nil, "BACKGROUND")
            cancelBtn.bg:SetAllPoints()
            cancelBtn.bg:SetTexture(GetButtonTexture())
            cancelBtn.bg:SetVertexColor(btnNorm.r, btnNorm.g, btnNorm.b, 1)
            RegisterTexture(cancelBtn.bg)
            
            cancelBtn.border = self:CreateSimpleBorder(cancelBtn)
            
            cancelBtn.text = CreateProfessionalFontString(cancelBtn, "OVERLAY", BASE.FONT_SIZE_SMALL, "OUTLINE")
            cancelBtn.text:SetPoint("CENTER")
            cancelBtn.text:SetText("Cancel")
            cancelBtn.text:SetTextColor(txtGray.r, txtGray.g, txtGray.b, 1)
            
            cancelBtn.btnNorm = btnNorm
            cancelBtn.btnHover = btnHover
            
            cancelBtn:SetScript("OnEnter", function(self)
                self.bg:SetVertexColor(self.btnHover.r, self.btnHover.g, self.btnHover.b, 1)
            end)
            cancelBtn:SetScript("OnLeave", function(self)
                self.bg:SetVertexColor(self.btnNorm.r, self.btnNorm.g, self.btnNorm.b, 1)
                self.border.top:SetColorTexture(C.black[1], C.black[2], C.black[3], C.black[4])
                self.border.bottom:SetColorTexture(C.black[1], C.black[2], C.black[3], C.black[4])
                self.border.left:SetColorTexture(C.black[1], C.black[2], C.black[3], C.black[4])
                self.border.right:SetColorTexture(C.black[1], C.black[2], C.black[3], C.black[4])
            end)
            cancelBtn:SetScript("OnClick", function()
                dialog:Hide()
                if dialog.onCancel then
                    dialog.onCancel()
                end
            end)
            dialog.cancelBtn = cancelBtn
            
            -- ESC to close - use UISpecialFrames (combat-safe)
            table.insert(UISpecialFrames, dialogName)
            
            dialog:Hide()
        end
        
        -- Update content
        dialog.titleText:SetText(title or "Confirm")
        dialog.messageText:SetText(message or "Are you sure?")
        dialog.onConfirm = onConfirm
        dialog.onCancel = onCancel
        
        -- Adjust height based on message length
        dialog.messageText:SetWidth(260)
        local textHeight = dialog.messageText:GetStringHeight()
        local newHeight = math.max(105, 70 + textHeight)
        dialog:SetHeight(newHeight)
        
        -- Show and raise
        if dialog:IsShown() then dialog:Show() else FadeIn(dialog) end
        dialog:Raise()
        
        return dialog
    end
    WR:DebugPrint("UI Framework loaded (buttons, editboxes, cards, tabs, scroll regions, dropdowns, dialogs)", "system")
end

InitializeUIFramework()