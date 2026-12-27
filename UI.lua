-- ============================================================================
-- UI.lua  —  SummonAssist v1.4.0
-- ============================================================================

local function InitSummonAssistUI()
    local SS = _G.SummonAssist
    if not SS or not (SS.UI and type(SS.UI)=="table" and SS.UI.CreateStyledButton) then
        C_Timer.After(0.15, InitSummonAssistUI); return
    end

    local UI = SS.UI
    local db

    local HEADER_H = 32
    local TAB_H    = 28
    local TSPACE   = 2
    local CPAD     = 10
    local ROW_H    = 24
    local GRIP     = 14
    local MIN_W, MAX_W = 440, 960
    local MIN_H, MAX_H = 380, 800

    local function C(a,k)  return SS:GetColor(a,k) end
    local function Cr(a,k) local c=SS:GetColor(a,k); return c.r,c.g,c.b,c.a or 1 end
    local function TC(n)
        local m={normal=function()return C("text","normal")end,
                 gray  =function()return C("text","gray")  end,
                 green =function()return C("text","green") end,
                 gold  =function()return C("ui","headerText")end,
                 sel   =function()return C("text","menuSelected")end}
        return m[n] and m[n]() or C("text","normal")
    end
    local function BT() return SS:GetButtonTexture() end
    local function FS(p,sz,l) return SS:CreateFontString(p,l or "OVERLAY",nil,sz or 11) end
    local function Solid(p,l,r,g,b,a)
        local t=p:CreateTexture(nil,l or "BACKGROUND")
        t:SetColorTexture(r or 0,g or 0,b or 0,a or 1); return t
    end

    -- ── Settings card — routes through the framework's card builder ───────────
    local function Card(parent,yPos,title)
        return UI:CreateCard(parent,yPos,title,CPAD)
    end

    -- Module-level resize gate — set by grip OnMouseDown/Up
    -- ScrollArea width-sync callbacks check this to skip work during drag
    local isResizing = false

    -- ── Scroll area — routes through the framework's scroll region ────────────
    local function ScrollArea(parent,topOff,botPad)
        return UI:CreateScrollRegion(parent,topOff,botPad,function() return isResizing end)
    end

    -- ── EditBox — routes through the framework's editbox builder ──────────────
    local function EB(parent,w,h,ph_text)
        return UI:CreateEditBox(parent,w,h or 22,ph_text)
    end

    -- ── Small button — routes through the framework's styled button ───────────
    -- .lbl is preserved via the framework alias; 10pt keeps the compact look.
    local function SB(parent,text,w,h)
        return UI:CreateStyledButton(parent,text,w or 60,h or 22,10)
    end

    -- Confirm dialog with correct button label
    local function Confirm(title,msg,label,cb)
        local dlg=UI:CreateConfirmDialog(title,msg,cb)
        if dlg and dlg.confirmBtn and dlg.confirmBtn.text then
            dlg.confirmBtn.text:SetText(label or "OK")
        end
    end

    -- Macro popup — select-all EditBox for easy copy
    local function MacroPopup(title, text)
        if _G.SSMacroPopup then _G.SSMacroPopup:Hide() end
        local pop=CreateFrame("Frame","SSMacroPopup",UIParent,"BackdropTemplate")
        pop:SetSize(400,200); pop:SetPoint("CENTER"); pop:SetFrameStrata("FULLSCREEN_DIALOG")
        pop:SetMovable(true); pop:EnableMouse(true); pop:RegisterForDrag("LeftButton")
        pop:SetScript("OnDragStart",pop.StartMoving); pop:SetScript("OnDragStop",pop.StopMovingOrSizing)
        local wbg=C("ui","windowBackground")
        pop:SetBackdrop({bgFile=BT(),edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
        pop:SetBackdropColor(wbg.r,wbg.g,wbg.b,0.97); pop:SetBackdropBorderColor(0,0,0,1)

        local t=FS(pop,12); t:SetPoint("TOPLEFT",pop,"TOPLEFT",10,-10); t:SetText(title)
        local hc=TC("gold"); t:SetTextColor(hc.r,hc.g,hc.b,1)
        local note=FS(pop,9); note:SetPoint("TOPLEFT",pop,"TOPLEFT",10,-26)
        note:SetText("Select all (Ctrl+A) then copy (Ctrl+C)")
        local gc=TC("gray"); note:SetTextColor(gc.r,gc.g,gc.b,1)

        local ebF=CreateFrame("Frame",nil,pop,"BackdropTemplate")
        ebF:SetPoint("TOPLEFT",pop,"TOPLEFT",8,-44); ebF:SetPoint("BOTTOMRIGHT",pop,"BOTTOMRIGHT",-8,34)
        ebF:SetBackdrop({bgFile=BT(),edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
        ebF:SetBackdropColor(Cr("ui","elementBackground")); ebF:SetBackdropBorderColor(0,0,0,1)
        ebF:EnableMouse(false)

        local eb=CreateFrame("EditBox",nil,ebF)
        eb:SetPoint("TOPLEFT",ebF,"TOPLEFT",4,-4); eb:SetPoint("BOTTOMRIGHT",ebF,"BOTTOMRIGHT",-4,4)
        eb:SetAutoFocus(true); eb:SetMultiLine(true); eb:SetMaxLetters(0)
        SS:ApplyCustomFont(eb,10,"OUTLINE")
        local nc=TC("normal"); eb:SetTextColor(nc.r,nc.g,nc.b,1); eb:SetText(text)
        C_Timer.After(0.05,function() eb:HighlightText() end)

        local closeBtn=SB(pop,"Close",60,20); closeBtn:SetPoint("BOTTOMRIGHT",pop,"BOTTOMRIGHT",-6,8)
        closeBtn:SetScript("OnClick",function() pop:Hide() end)

        tinsert(UISpecialFrames,"SSMacroPopup")
        if SS.FadeIn then SS.FadeIn(pop) else pop:Show() end
    end

    -- ── Page header ──────────────────────────────────────────────────────────
    local function PageHdr(parent,yPos,title,sub)
        local hf=CreateFrame("Frame",nil,parent)
        hf:SetPoint("TOPLEFT",parent,"TOPLEFT",6,yPos); hf:SetPoint("TOPRIGHT",parent,"TOPRIGHT",-6,yPos)
        hf:SetHeight(50)
        local t=FS(hf,16); t:SetPoint("TOPLEFT",hf,"TOPLEFT",4,-6); t:SetText(title)
        local hc=TC("gold"); t:SetTextColor(hc.r,hc.g,hc.b,1)
        if sub then
            local s=FS(hf,10); s:SetPoint("TOPLEFT",t,"BOTTOMLEFT",0,-3); s:SetText(sub)
            local gc=TC("gray"); s:SetTextColor(gc.r,gc.g,gc.b,1)
        end
        local l=Solid(hf,"ARTWORK",Cr("ui","accentGold")); l:SetHeight(1)
        l:SetPoint("BOTTOMLEFT",hf,"BOTTOMLEFT",0,0); l:SetPoint("BOTTOMRIGHT",hf,"BOTTOMRIGHT",0,0)
        return hf,yPos-56
    end

    -- ════════════════════════════════════════════════════════════════════
    -- BUILD
    -- ════════════════════════════════════════════════════════════════════
    local function Build()
        db = SS.db

        local savedW=math.max(MIN_W,math.min(MAX_W, db.windowWidth  or 620))
        local savedH=math.max(MIN_H,math.min(MAX_H, db.windowHeight or 540))

        -- ── Main frame — anchor TOPLEFT so StartSizing works correctly ────────
        -- Use UIParent dimensions (UI coordinate units, NOT screen pixels).
        -- GetScreenWidth() returns pixels and produces wrong offsets.
        local uiW = UIParent:GetWidth()
        local uiH = UIParent:GetHeight()
        local startL = (uiW - savedW) / 2
        local startT = (uiH + savedH) / 2

        local f=CreateFrame("Frame","SummonAssistFrame",UIParent,"BackdropTemplate")
        f:SetSize(savedW,savedH)
        f:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT", startL, startT)
        f:SetMovable(true); f:EnableMouse(true)
        -- DO NOT register drag on f — grip is a child of f and
        -- RegisterForDrag on f would fire StartMoving simultaneously with
        -- StartSizing on the grip, causing the resize jolt/growth.
        f:SetFrameStrata("DIALOG")
        f:SetResizable(true); f:SetResizeBounds(MIN_W,MIN_H,MAX_W,MAX_H)
        f:Hide()
        tinsert(UISpecialFrames,"SummonAssistFrame")
        local wbg=C("ui","windowBackground")
        f:SetBackdrop({bgFile=BT(),edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
        f:SetBackdropColor(wbg.r,wbg.g,wbg.b,wbg.a or 0.97); f:SetBackdropBorderColor(0,0,0,1)

        -- ── Header ────────────────────────────────────────────────────────────
        local hdr=CreateFrame("Frame",nil,f,"BackdropTemplate")
        hdr:SetPoint("TOPLEFT",f,"TOPLEFT",1,-1); hdr:SetPoint("TOPRIGHT",f,"TOPRIGHT",-1,-1)
        hdr:SetHeight(HEADER_H)
        -- Drag-to-move registered on the HEADER only — keeps it away from the resize grip
        hdr:SetMovable(true); hdr:EnableMouse(true)
        hdr:RegisterForDrag("LeftButton")
        hdr:SetScript("OnDragStart",function() f:StartMoving() end)
        hdr:SetScript("OnDragStop", function() f:StopMovingOrSizing() end)
        local hbg=C("ui","headerBackground")
        hdr:SetBackdrop({bgFile=BT(),edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
        hdr:SetBackdropColor(hbg.r,hbg.g,hbg.b,1); hdr:SetBackdropBorderColor(0,0,0,1)
        local ico=hdr:CreateTexture(nil,"ARTWORK"); ico:SetSize(20,20)
        ico:SetPoint("LEFT",hdr,"LEFT",10,0)
        ico:SetTexture("Interface\\Icons\\ClassIcon_Warlock"); ico:SetTexCoord(0.08,0.92,0.08,0.92)
        local titT=FS(hdr,13); titT:SetPoint("LEFT",ico,"RIGHT",8,0)
        titT:SetText("SummonAssist  |cff8c8c8cv"..SS.version.."|r")
        local hc=TC("gold"); titT:SetTextColor(hc.r,hc.g,hc.b,1)
        local hl=Solid(hdr,"ARTWORK",Cr("ui","accentGold")); hl:SetHeight(1)
        hl:SetPoint("BOTTOMLEFT",hdr,"BOTTOMLEFT",0,0); hl:SetPoint("BOTTOMRIGHT",hdr,"BOTTOMRIGHT",0,0)
        UI:CreateXCloseButton(hdr,22,function() f:Hide() end):SetPoint("RIGHT",hdr,"RIGHT",-6,0)

        -- ── Tabs ──────────────────────────────────────────────────────────────
        -- Queue tab only shown for warlocks — they're the only ones who summon
        local isWarlock = (select(2, UnitClass("player")) == "WARLOCK")
        local TABS = {}
        if isWarlock then table.insert(TABS, {id="queue",    l="Queue"})    end
        table.insert(TABS, {id="roster",   l="Roster"})
        table.insert(TABS, {id="settings", l="Settings"})
        local panels={}
        local isSizing=false
        local tabBar = UI:CreateTabBar(f, TABS, TAB_H, 11, function(id)
            for pid,p in pairs(panels) do if pid==id then p:Show() else p:Hide() end end
            if panels[id] and panels[id].Refresh then panels[id]:Refresh() end
        end)
        tabBar:SetPoint("TOPLEFT", f,"TOPLEFT",  1,-(HEADER_H+2))
        tabBar:SetPoint("TOPRIGHT",f,"TOPRIGHT",-1,-(HEADER_H+2))
        local tsep=Solid(f,"ARTWORK",0,0,0,1); tsep:SetHeight(1)
        tsep:SetPoint("TOPLEFT",f,"TOPLEFT",0,-(HEADER_H+2+TAB_H))
        tsep:SetPoint("TOPRIGHT",f,"TOPRIGHT",0,-(HEADER_H+2+TAB_H))

        local PT=-(HEADER_H+2+TAB_H+4); local PB=GRIP+2
        local function MkPanel(id)
            local p=CreateFrame("Frame",nil,f)
            p:SetPoint("TOPLEFT",f,"TOPLEFT",2,PT)
            p:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",-2,PB)
            p:Hide(); panels[id]=p; return p
        end

        -- ══════════════════════════════════════════════════════════════════
        -- QUEUE TAB  (warlock-only — built only when isWarlock is true)
        -- ══════════════════════════════════════════════════════════════════
        if isWarlock then do
            local panel=MkPanel("queue")
            local sf,sc,sb=ScrollArea(panel,0)
            panel.forceWidthSync=function()
                local pw=panel:GetWidth(); if pw and pw>14 then sc:SetWidth(pw-14) end
            end

            -- toolbar
            local bOff =SB(sc,"Add Offline",100,24); bOff:SetPoint("TOPLEFT",sc,"TOPLEFT",0,-6)
            local bDone=SB(sc,"Clear Done",   90,24); bDone:SetPoint("LEFT",bOff,"RIGHT",4,0)
            local bAll =SB(sc,"Clear All",    78,24); bAll:SetPoint("LEFT",bDone,"RIGHT",4,0)

            -- FIXED: EditBox directly on sc, no wrapper frame
            local nameEB=EB(sc,0,24,"Add name to queue...")
            nameEB:SetPoint("TOPLEFT",  sc,"TOPLEFT",  0,-36)
            nameEB:SetPoint("TOPRIGHT", sc,"TOPRIGHT", -30,-36)
            local bPlus=SB(sc,"+",26,24); bPlus:SetPoint("LEFT",nameEB,"RIGHT",3,0)

            local listF=CreateFrame("Frame",nil,sc)
            listF:SetPoint("TOPLEFT",  sc,"TOPLEFT",  0,-66)
            listF:SetPoint("TOPRIGHT", sc,"TOPRIGHT", 0,-66); listF:SetHeight(1)

            local statusL=FS(sc,10); local gc=TC("gray"); statusL:SetTextColor(gc.r,gc.g,gc.b,1)

            local emptyL=FS(listF,10); emptyL:SetPoint("TOP",listF,"TOP",0,-10)
            emptyL:SetText("|cff666666Queue is empty. Use 'Add Offline' or type a name above.|r")
            emptyL:SetJustifyH("CENTER")

            local pool,active={},{}
            local function GR()
                if #pool>0 then return table.remove(pool) end
                local r={}
                r.f=CreateFrame("Frame",nil,listF); r.f:SetHeight(ROW_H)
                local rbg=Solid(r.f,"BACKGROUND",0,0,0,0); rbg:SetAllPoints(); r.bg=rbg
                r.f:SetScript("OnEnter",function() rbg:SetColorTexture(Cr("ui","rowHover")) end)
                r.f:SetScript("OnLeave",function() rbg:SetColorTexture(0,0,0,0) end)
                r.lbl=FS(r.f,11); r.lbl:SetPoint("LEFT",r.f,"LEFT",4,0)
                r.lbl:SetPoint("RIGHT",r.f,"RIGHT",-56,0); r.lbl:SetJustifyH("LEFT")
                r.dBtn=SB(r.f,"v",26,20); r.dBtn:SetPoint("RIGHT",r.f,"RIGHT",-28,0)
                r.xBtn=SB(r.f,"x",24,20); r.xBtn:SetPoint("RIGHT",r.f,"RIGHT",-2,0)
                local sep=Solid(r.f,"ARTWORK",Cr("ui","rule")); sep:SetHeight(1)
                sep:SetPoint("BOTTOMLEFT",r.f,"BOTTOMLEFT",4,0)
                sep:SetPoint("BOTTOMRIGHT",r.f,"BOTTOMRIGHT",-4,0)
                return r
            end

            local function Rebuild()
                for _,r in ipairs(active) do r.f:Hide(); r.f:ClearAllPoints(); table.insert(pool,r) end
                active={}
                local q=db.summonQueue; local tot=0
                for _,e in ipairs(q) do
                    local r=GR()
                    r.f:SetPoint("TOPLEFT",listF,"TOPLEFT",0,-tot)
                    r.f:SetPoint("TOPRIGHT",listF,"TOPRIGHT",0,-tot); r.f:Show()
                    if e.done then
                        r.lbl:SetText("|cff44bb44[done]|r "..e.name)
                        r.dBtn.lbl:SetText("<"); r.lbl:SetTextColor(0.4,0.85,0.4,1)
                    else
                        r.lbl:SetText(e.name); r.dBtn.lbl:SetText("v")
                        local nc=TC("normal"); r.lbl:SetTextColor(nc.r,nc.g,nc.b,1)
                    end
                    local n=e.name
                    r.dBtn:SetScript("OnClick",function() SS:ToggleDone(n) end)
                    r.xBtn:SetScript("OnClick",function() SS:QueueRemove(n) end)
                    table.insert(active,r); tot=tot+ROW_H
                end
                listF:SetHeight(math.max(tot,1)); emptyL:SetShown(#q==0)
                local done=0; for _,e in ipairs(q) do if e.done then done=done+1 end end
                statusL:SetText(string.format("|cffFFD100%d|r done  /  |cffffcc00%d|r pending",done,#q-done))
                statusL:SetPoint("TOPLEFT",listF,"BOTTOMLEFT",0,-4)
                sc:SetHeight(math.max(tot+90,200))
            end

            bOff:SetScript("OnClick",  function() SS:QueueAddAllOffline() end)
            bDone:SetScript("OnClick", function() SS:QueueClearDone() end)
            bAll:SetScript("OnClick",  function()
                Confirm("Clear Queue","Remove everyone from the summon queue?","Clear",
                    function() SS:QueueClearAll() end)
            end)
            local function AddN()
                local n=nameEB:GetText():match("^%s*(.-)%s*$")
                if n~="" then SS:QueueAdd(n); nameEB:SetText("") end
            end
            bPlus:SetScript("OnClick",AddN); nameEB:SetScript("OnEnterPressed",AddN)
            panel.Refresh=Rebuild
        end end  -- end queue do + end if isWarlock

        -- ══════════════════════════════════════════════════════════════════
        -- ROSTER TAB
        -- Three sub-tabs: Group | Saved | Sort
        -- Each sub-tab gets full panel height — no more stacked cramming.
        -- ══════════════════════════════════════════════════════════════════
        do
            local panel = MkPanel("roster")
            local hc = TC("gold"); local gc = TC("gray")

            -- ── Sub-tab bar — routes through the framework's tab bar ──────────
            local STAB_H = 22
            local sTabs = {{id="group",l="Group"},{id="saved",l="Saved"},{id="sort",l="Sort"}}
            local sSubPanels={}
            local sBar = UI:CreateTabBar(panel, sTabs, STAB_H, 10, function(id)
                for pid,p in pairs(sSubPanels) do if pid==id then p:Show() else p:Hide() end end
                if sSubPanels[id] and sSubPanels[id].Refresh then sSubPanels[id]:Refresh() end
            end)
            sBar:SetPoint("TOPLEFT", panel,"TOPLEFT",  0, 0)
            sBar:SetPoint("TOPRIGHT",panel,"TOPRIGHT", 0, 0)
            local sTabSep = Solid(panel,"ARTWORK",Cr("ui","accentGold")); sTabSep:SetHeight(1)
            sTabSep:SetPoint("TOPLEFT", panel,"TOPLEFT",  0,-STAB_H)
            sTabSep:SetPoint("TOPRIGHT",panel,"TOPRIGHT", 0,-STAB_H)

            -- Each sub-panel fills the area below the sub-tab bar
            local SP_TOP = -(STAB_H+2)
            local function MkSub(id)
                local p=CreateFrame("Frame",nil,panel)
                p:SetPoint("TOPLEFT",     panel,"TOPLEFT",     0,SP_TOP)
                p:SetPoint("BOTTOMRIGHT", panel,"BOTTOMRIGHT", 0,0)
                p:Hide(); sSubPanels[id]=p; return p
            end

            -- ─────────────────────────────────────────────────────────────────
            -- SUB: Group  (current raid/party members)
            -- ─────────────────────────────────────────────────────────────────
            do
                local sp=MkSub("group")
                local _,sc=ScrollArea(sp,0)
                local gmEmpty=FS(sc,10); gmEmpty:SetPoint("TOPLEFT",sc,"TOPLEFT",6,-6)
                gmEmpty:SetText("|cff666666Not in a group. Will auto-populate when you join.|r")
                local gmRows={}
                local function RebuildGroup()
                    for _,r in ipairs(gmRows) do r:Hide(); r:SetParent(nil) end; gmRows={}
                    local members=SS.raidMembers
                    gmEmpty:SetShown(#members==0)
                    local tot=0
                    for _,m in ipairs(members) do
                        local row=CreateFrame("Frame",nil,sc); row:SetHeight(ROW_H)
                        row:SetPoint("TOPLEFT",sc,"TOPLEFT",0,-tot)
                        row:SetPoint("TOPRIGHT",sc,"TOPRIGHT",0,-tot)
                        local rbg=Solid(row,"BACKGROUND",0,0,0,0); rbg:SetAllPoints()
                        row:SetScript("OnEnter",function() rbg:SetColorTexture(Cr("ui","rowHover")) end)
                        row:SetScript("OnLeave",function() rbg:SetColorTexture(0,0,0,0) end)
                        local dot=Solid(row,"ARTWORK",
                            m.online and 0.3 or 0.5,m.online and 0.9 or 0.5,m.online and 0.3 or 0.5,1)
                        dot:SetSize(6,6); dot:SetPoint("LEFT",row,"LEFT",4,0)
                        local cl=(m.class and SS.CLASS_COLORS[m.class]) or {r=0.9,g=0.9,b=0.9}
                        local nl=FS(row,11); nl:SetPoint("LEFT",dot,"RIGHT",5,0); nl:SetWordWrap(false)
                        nl:SetText(m.name); nl:SetTextColor(cl.r,cl.g,cl.b,1)
                        local sBt=SB(row,"Save",36,16); sBt:SetPoint("RIGHT",row,"RIGHT",-2,0)
                        local mn,mc=m.name,m.class
                        sBt:SetScript("OnClick",function()
                            local role=(mc=="WARLOCK") and "warlock" or "clicker"
                            local ok,err=SS:SavePerson(mn,role)
                            if ok then SS:Print("Saved "..mn.." ("..role..")")
                            else SS:Print("|cffff4444"..(err or "Error").."|r") end
                        end)
                        local cL=FS(row,9); cL:SetPoint("RIGHT",sBt,"LEFT",-4,0)
                        cL:SetText((m.class or ""):sub(1,1):upper()..(m.class or ""):sub(2):lower())
                        cL:SetTextColor(gc.r,gc.g,gc.b,1)
                        nl:SetPoint("RIGHT",cL,"LEFT",-6,0)
                        local sep=Solid(row,"ARTWORK",Cr("ui","rule")); sep:SetHeight(1)
                        sep:SetPoint("BOTTOMLEFT",row,"BOTTOMLEFT",4,0)
                        sep:SetPoint("BOTTOMRIGHT",row,"BOTTOMRIGHT",-4,0)
                        table.insert(gmRows,row); tot=tot+ROW_H
                    end
                    sc:SetHeight(math.max(tot,1))
                end
                sp.Refresh=RebuildGroup
                sp.forceWidthSync=function()
                    local pw=sp:GetWidth(); if pw and pw>14 then sc:SetWidth(pw-14) end
                end
            end

            -- ─────────────────────────────────────────────────────────────────
            -- SUB: Saved  (roster management — add, remove, invite, sync)
            -- Fixed toolbar at top of sp; scrollable list below.
            -- ─────────────────────────────────────────────────────────────────
            do
                local sp=MkSub("saved")
                local HDR_S = 56  -- toolbar (26px) + add row (22px) + gap (8px)

                -- ── Fixed toolbar (on sp, above scroll) ───────────────────────
                local bSync   =UI:CreateStyledButton(sp,"Sync",   50,22); bSync:SetPoint("TOPLEFT",sp,"TOPLEFT",0,-2)
                local bInvAll =UI:CreateStyledButton(sp,"Inv All",62,22); bInvAll:SetPoint("LEFT",bSync,"RIGHT",4,0)
                local bMacro  =SB(sp,"Macro",  46,22); bMacro:SetPoint("LEFT",bInvAll,"RIGHT",4,0)
                local bConvert=SB(sp,"To Raid",52,22); bConvert:SetPoint("LEFT",bMacro,"RIGHT",4,0)
                bConvert:SetScript("OnClick",function()
                    if ConvertToRaid then ConvertToRaid(); SS:Print("Converted to raid.")
                    else SS:Print("|cffff4444ConvertToRaid not available.|r") end
                end)

                -- Add row
                local ROLES={"warlock","clicker","main"}
                local ROLE_LABELS={warlock="Warlock",clicker="Clicker",main="Main"}
                local ROLE_COLORS={warlock={0.70,0.60,0.90},clicker={0.55,0.85,0.55},main={0.85,0.75,0.45}}
                local selectedRoleIdx=1
                local bSaveP=SB(sp,"Save",42,22); bSaveP:SetPoint("TOPRIGHT",sp,"TOPRIGHT",0,-30)
                local roleCycleBtn=SB(sp,"Warlock",68,22)
                roleCycleBtn:SetPoint("RIGHT",bSaveP,"LEFT",-4,0)
                roleCycleBtn:SetPoint("TOP",bSaveP,"TOP",0,0)
                local function UpdateRoleBtn()
                    local r=ROLES[selectedRoleIdx]; local col=ROLE_COLORS[r]
                    roleCycleBtn.lbl:SetText(ROLE_LABELS[r])
                    roleCycleBtn.lbl:SetTextColor(col[1],col[2],col[3],1)
                end
                UpdateRoleBtn()
                roleCycleBtn:SetScript("OnClick",function()
                    selectedRoleIdx=(selectedRoleIdx%#ROLES)+1; UpdateRoleBtn()
                end)
                local addEB=EB(sp,0,22,"Name to add...")
                addEB:SetPoint("TOPLEFT",sp,"TOPLEFT",0,-30)
                addEB:SetPoint("RIGHT",roleCycleBtn,"LEFT",-4,0)
                local saveFB=FS(sp,10); saveFB:SetPoint("TOPLEFT",sp,"TOPLEFT",4,-54)
                saveFB:SetTextColor(gc.r,gc.g,gc.b,1)

                -- ── Scrollable saved list ─────────────────────────────────────
                local _,srSC=ScrollArea(sp,-HDR_S)
                local srEmpty=FS(srSC,10); srEmpty:SetPoint("TOPLEFT",srSC,"TOPLEFT",6,-6)
                srEmpty:SetText("|cff666666No saved people yet. Click 'Save' on a group member, or type a name above.|r")
                local srRows={}
                local function RebuildSaved()
                    for _,r in ipairs(srRows) do r:Hide(); r:SetParent(nil) end; srRows={}
                    local savedPeople=db.savedPeople; local tot=0
                    for _,p in ipairs(savedPeople) do
                        local row=CreateFrame("Frame",nil,srSC); row:SetHeight(ROW_H)
                        row:SetPoint("TOPLEFT",srSC,"TOPLEFT",0,-tot)
                        row:SetPoint("TOPRIGHT",srSC,"TOPRIGHT",0,-tot)
                        local rbg=Solid(row,"BACKGROUND",0,0,0,0); rbg:SetAllPoints()
                        row:SetScript("OnEnter",function() rbg:SetColorTexture(Cr("ui","rowHover")) end)
                        row:SetScript("OnLeave",function() rbg:SetColorTexture(0,0,0,0) end)
                        local del=UI:CreateXCloseButton(row,18,function()
                            Confirm("Remove","Remove "..p.name.." from roster?","Remove",
                                function() SS:RemoveSavedPerson(p.name) end)
                        end)
                        del:SetPoint("RIGHT",row,"RIGHT",-4,0)
                        local isLock=(p.role=="warlock"); local isMain=(p.role=="main")
                        local badge=CreateFrame("Frame",nil,row,"BackdropTemplate"); badge:SetSize(54,16)
                        badge:SetPoint("RIGHT",del,"LEFT",-4,0)
                        badge:SetBackdrop({bgFile=BT(),edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
                        if isLock then badge:SetBackdropColor(0.13,0.11,0.19,1); badge:SetBackdropBorderColor(0.42,0.36,0.60,1)
                        elseif isMain then badge:SetBackdropColor(0.14,0.10,0.06,1); badge:SetBackdropBorderColor(0.70,0.55,0.20,1)
                        else badge:SetBackdropColor(0.06,0.14,0.06,1); badge:SetBackdropBorderColor(0.25,0.55,0.25,1) end
                        local bt=FS(badge,9); bt:SetAllPoints(); bt:SetJustifyH("CENTER"); bt:SetJustifyV("MIDDLE")
                        bt:SetText(isLock and "Warlock" or isMain and "Main" or "Clicker")
                        if isLock then bt:SetTextColor(0.70,0.60,0.90,1)
                        elseif isMain then bt:SetTextColor(1.0,0.82,0.30,1)
                        else bt:SetTextColor(0.50,1.00,0.50,1) end
                        local inv=SB(row,"Inv",30,16); inv:SetPoint("RIGHT",badge,"LEFT",-4,0)
                        inv:SetScript("OnClick",function() SS:InviteOne(p.name) end)
                        local nl=FS(row,11)
                        nl:SetPoint("LEFT",row,"LEFT",6,0); nl:SetPoint("RIGHT",inv,"LEFT",-6,0)
                        nl:SetWordWrap(false); nl:SetText(p.name)
                        local nc=TC("normal"); nl:SetTextColor(nc.r,nc.g,nc.b,1)
                        local sep=Solid(row,"ARTWORK",Cr("ui","rule")); sep:SetHeight(1)
                        sep:SetPoint("BOTTOMLEFT",row,"BOTTOMLEFT",4,0)
                        sep:SetPoint("BOTTOMRIGHT",row,"BOTTOMRIGHT",-4,0)
                        table.insert(srRows,row); tot=tot+ROW_H
                    end
                    srEmpty:SetShown(#savedPeople==0)
                    srSC:SetHeight(math.max(tot,1))
                end

                bSaveP:SetScript("OnClick",function()
                    local n=addEB:GetText():match("^%s*(.-)%s*$")
                    local role=ROLES[selectedRoleIdx]
                    local ok,err=SS:SavePerson(n,role)
                    if ok then
                        addEB:SetText(""); saveFB:SetText("|cff44bb44Saved!|r")
                        C_Timer.After(2,function() saveFB:SetText("") end)
                    else saveFB:SetText("|cffff4444"..(err or "Error").."|r") end
                end)
                addEB:SetScript("OnEnterPressed",function() bSaveP:GetScript("OnClick")(bSaveP) end)
                bInvAll:SetScript("OnClick",function() SS:StartBulkInvite(db.savedPeople) end)
                bMacro:SetScript("OnClick",function()
                    local savedPeople=db.savedPeople
                    if #savedPeople==0 then SS:Print("No saved people."); return end
                    local cmd="/run SummonAssist.UI:Toggle()"
                    local tip="Paste this into a macro to open/close the SummonAssist window.\n\n"
                           .."To invite all: open SummonAssist -> Roster -> Saved -> 'Inv All'.\n\n"
                           .."Alternatively, use:  /sa"
                    MacroPopup("SummonAssist Macro",cmd.."\n\n-- "..tip)
                end)
                bSync:SetScript("OnClick",function() SS:ManualSync() end)
                bSync:HookScript("OnEnter",function(s)
                    GameTooltip:SetOwner(s,"ANCHOR_TOP")
                    GameTooltip:SetText("Sync Roster",1,0.82,0,1)
                    GameTooltip:AddLine("In a group: broadcasts to party/raid.",0.7,0.7,0.7,1)
                    GameTooltip:AddLine("Not in a group: whispers each saved person.",0.7,0.7,0.7,1)
                    GameTooltip:Show()
                end)
                bSync:HookScript("OnLeave",function() GameTooltip:Hide() end)

                sp.Refresh=RebuildSaved
                sp.forceWidthSync=function()
                    local pw=sp:GetWidth(); if pw and pw>14 then srSC:SetWidth(pw-14) end
                end
            end

            -- ─────────────────────────────────────────────────────────────────
            -- SUB: Sort  (drag-drop group assignment)
            -- Fixed header with Sort Raid button; scrollable list below.
            -- ─────────────────────────────────────────────────────────────────
            do
                local sp=MkSub("sort")
                local HDR_S = 42

                -- ── Fixed header ──────────────────────────────────────────────
                local bSortAll=UI:CreateStyledButton(sp,"Sort Raid",86,22)
                bSortAll:SetPoint("TOPRIGHT",sp,"TOPRIGHT",-CPAD,-2)
                local s3Hint=FS(sp,10)
                s3Hint:SetPoint("TOPLEFT",sp,"TOPLEFT",4,-6)
                s3Hint:SetPoint("RIGHT",bSortAll,"LEFT",-6,0)
                s3Hint:SetTextColor(gc.r,gc.g,gc.b,1)
                s3Hint:SetText("'Sort Raid' auto-groups everyone (alts together, balanced for summoning) and applies it in-game. Drag to tweak.")

                -- ── Scrollable drag-drop list ─────────────────────────────────
                local _,gsSC=ScrollArea(sp,-HDR_S)
                local gsEmpty=FS(gsSC,10); gsEmpty:SetPoint("TOP",gsSC,"TOP",0,-6)
                gsEmpty:SetText("|cff666666Save Warlocks and Clickers in the Saved tab, then assign groups here.|r")
                gsEmpty:SetJustifyH("CENTER")

                -- ── Drag state ────────────────────────────────────────────────
                local dragPerson=nil; local dragGhost=nil; local groupHitBoxes={}
                local function StopDrag()
                    if dragGhost then dragGhost:Hide(); dragGhost=nil end; dragPerson=nil
                end
                local dragTracker=CreateFrame("Frame",nil,UIParent)
                dragTracker:SetScript("OnUpdate",function()
                    if not dragPerson then return end
                    if dragGhost then
                        local mx,my=GetCursorPosition(); local s=UIParent:GetEffectiveScale()
                        dragGhost:ClearAllPoints()
                        dragGhost:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",mx/s-60,my/s+ROW_H)
                    end
                    if not IsMouseButtonDown("LeftButton") then
                        local mx,my=GetCursorPosition(); local s=UIParent:GetEffectiveScale()
                        local cx,cy=mx/s,my/s; local dropped=false
                        for _,hb in ipairs(groupHitBoxes) do
                            local fl,fb,fw,fh=hb.frame:GetLeft(),hb.frame:GetBottom(),
                                              hb.frame:GetWidth(),hb.frame:GetHeight()
                            if fl and fb then
                                if cx>=fl and cx<=fl+fw and cy>=fb and cy<=fb+fh then
                                    dragPerson.group=hb.grpNum; dropped=true; break
                                end
                            end
                        end
                        StopDrag(); if dropped then SS:UIRefresh() end
                    end
                end)

                local gsChildren={}
                local function RebuildGroupSort()
                    for _,c in ipairs(gsChildren) do c:Hide(); c:SetParent(nil) end
                    gsChildren={}; groupHitBoxes={}
                    local savedPeople=db.savedPeople
                    gsEmpty:SetShown(#savedPeople==0)
                    if #savedPeople==0 then gsSC:SetHeight(24); return end
                    for _,p in ipairs(savedPeople) do if not p.group then p.group=1 end end
                    local tot=0
                    local hasBench=false
                    for _,p in ipairs(savedPeople) do local pg=p.group or 1; if pg<1 or pg>8 then hasBench=true; break end end
                    local groupOrder={1,2,3,4,5,6,7,8}
                    if hasBench then groupOrder[#groupOrder+1]=0 end
                    for _,grpNum in ipairs(groupOrder) do
                        local isBench=(grpNum==0)
                        local function inGroup(p) local pg=p.group or 1; return (isBench and (pg<1 or pg>8)) or pg==grpNum end
                        local hasMembers=false
                        for _,p in ipairs(savedPeople) do if inGroup(p) then hasMembers=true; break end end
                        local ghdr=CreateFrame("Frame",nil,gsSC)
                        ghdr:SetHeight(hasMembers and 20 or 18)
                        ghdr:SetPoint("TOPLEFT",gsSC,"TOPLEFT",0,-tot)
                        ghdr:SetPoint("TOPRIGHT",gsSC,"TOPRIGHT",0,-tot)
                        local alpha=hasMembers and 0.07 or 0.03
                        local gbg=Solid(ghdr,"BACKGROUND",1,1,1,alpha); gbg:SetAllPoints()
                        local gl2=FS(ghdr,10); gl2:SetPoint("LEFT",ghdr,"LEFT",6,0)
                        if isBench then gl2:SetText("|cffCC6666Bench  (over the 40-player cap)|r")
                        elseif hasMembers then gl2:SetText("|cffFFFFFFGroup "..grpNum.."|r")
                        else gl2:SetText("|cff443322Group "..grpNum.."  (empty)|r") end
                        table.insert(groupHitBoxes,{grpNum=grpNum,frame=ghdr})
                        table.insert(gsChildren,ghdr); tot=tot+ghdr:GetHeight()
                        for _,p in ipairs(savedPeople) do
                            if inGroup(p) then
                                local row=CreateFrame("Frame",nil,gsSC); row:SetHeight(ROW_H)
                                row:SetPoint("TOPLEFT",gsSC,"TOPLEFT",0,-tot)
                                row:SetPoint("TOPRIGHT",gsSC,"TOPRIGHT",0,-tot)
                                row:EnableMouse(true)
                                local rbg2=Solid(row,"BACKGROUND",0,0,0,0); rbg2:SetAllPoints()
                                local handle=Solid(row,"ARTWORK",Cr("ui","handle"))
                                handle:SetSize(4,ROW_H-6); handle:SetPoint("LEFT",row,"LEFT",4,0)
                                local isLock=(p.role=="warlock")
                                local nl=FS(row,11)
                                nl:SetPoint("LEFT",row,"LEFT",14,0); nl:SetPoint("RIGHT",row,"RIGHT",-4,0)
                                nl:SetText(p.name)
                                if isLock then nl:SetTextColor(0.70,0.60,0.90,1)
                                else           nl:SetTextColor(0.55,0.85,0.55,1) end
                                local sep=Solid(row,"ARTWORK",Cr("ui","rule")); sep:SetHeight(1)
                                sep:SetPoint("BOTTOMLEFT",row,"BOTTOMLEFT",14,0)
                                sep:SetPoint("BOTTOMRIGHT",row,"BOTTOMRIGHT",-4,0)
                                row:SetScript("OnEnter",function()
                                    rbg2:SetColorTexture(Cr("ui","rowHover"))
                                    handle:SetColorTexture(0.85,0.65,0.25,1)
                                end)
                                row:SetScript("OnLeave",function()
                                    rbg2:SetColorTexture(0,0,0,0)
                                    handle:SetColorTexture(Cr("ui","handle"))
                                end)
                                local pref=p
                                row:SetScript("OnMouseDown",function(_,btn)
                                    if btn~="LeftButton" then return end
                                    dragPerson=pref
                                    if dragGhost then dragGhost:Hide() end
                                    dragGhost=CreateFrame("Frame",nil,UIParent,"BackdropTemplate")
                                    dragGhost:SetSize(180,ROW_H); dragGhost:SetFrameStrata("TOOLTIP")
                                    dragGhost:SetBackdrop({bgFile=BT(),edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
                                    dragGhost:SetBackdropColor(0.16,0.16,0.16,0.95)
                                    dragGhost:SetBackdropBorderColor(0.85,0.65,0.25,1)
                                    local gl=FS(dragGhost,11); gl:SetPoint("LEFT",dragGhost,"LEFT",8,0)
                                    gl:SetText(pref.name)
                                    if isLock then gl:SetTextColor(0.70,0.60,0.90,1)
                                    else           gl:SetTextColor(0.55,0.85,0.55,1) end
                                    dragGhost:Show()
                                end)
                                table.insert(groupHitBoxes,{grpNum=grpNum,frame=row})
                                table.insert(gsChildren,row); tot=tot+ROW_H
                            end
                        end
                    end
                    gsSC:SetHeight(math.max(tot,1))
                end

                bSortAll:SetScript("OnClick",function()
                    local moved,errs=SS:SortByRoster()
                    RebuildGroupSort()   -- reflect the new auto-grouping in the list
                    SS:Print(moved.." member(s) moved.")
                    for _,e in ipairs(errs) do SS:Print("|cffff4444"..e.."|r") end
                    if moved==0 and #errs==0 then SS:Print("|cffaaaaaa(no saved people to sort)|r") end
                end)

                sp.Refresh=RebuildGroupSort
                sp.forceWidthSync=function()
                    local pw=sp:GetWidth(); if pw and pw>14 then gsSC:SetWidth(pw-14) end
                end
            end

            -- ── Wire up panel-level Refresh and forceWidthSync ────────────────
            panel.forceWidthSync=function()
                for _,p in pairs(sSubPanels) do if p.forceWidthSync then p.forceWidthSync() end end
            end
            panel.Refresh=function()
                for _,p in pairs(sSubPanels) do if p:IsShown() and p.Refresh then p:Refresh() end end
            end

            -- Initialise sub-tabs
            C_Timer.After(0.05,function() sBar:Layout(); sBar:Select("group", true) end)
        end

        -- ══════════════════════════════════════════════════════════════════
        -- SETTINGS TAB
        -- Two sub-tabs: Appearance | Sync
        -- ══════════════════════════════════════════════════════════════════
        do
            local panel=MkPanel("settings")
            local gc=TC("gray"); local gl=TC("green")

            -- ── Sub-tab bar — routes through the framework's tab bar ──────────
            local STAB_H=22
            local sTabs={{id="appearance",l="Appearance"},{id="sync",l="Sync"}}
            local sSubPanels={}
            local sBar = UI:CreateTabBar(panel, sTabs, STAB_H, 10, function(id)
                for pid,p in pairs(sSubPanels) do if pid==id then p:Show() else p:Hide() end end
                if sSubPanels[id] and sSubPanels[id].Refresh then sSubPanels[id]:Refresh() end
            end)
            sBar:SetPoint("TOPLEFT", panel,"TOPLEFT",  0,0)
            sBar:SetPoint("TOPRIGHT",panel,"TOPRIGHT", 0,0)
            local sTabSep=Solid(panel,"ARTWORK",Cr("ui","accentGold")); sTabSep:SetHeight(1)
            sTabSep:SetPoint("TOPLEFT", panel,"TOPLEFT",  0,-STAB_H)
            sTabSep:SetPoint("TOPRIGHT",panel,"TOPRIGHT", 0,-STAB_H)
            local SP_TOP=-(STAB_H+2)
            local function MkSub(id)
                local p=CreateFrame("Frame",nil,panel)
                p:SetPoint("TOPLEFT",     panel,"TOPLEFT",     0,SP_TOP)
                p:SetPoint("BOTTOMRIGHT", panel,"BOTTOMRIGHT", 0,0)
                p:Hide(); sSubPanels[id]=p; return p
            end

            -- ── SUB: Appearance  (Font, Texture, Window) ─────────────────────
            do
                local sp=MkSub("appearance")
                local sf,sc,sb=ScrollArea(sp,0)
                sp.forceWidthSync=function()
                    local pw=sp:GetWidth(); if pw and pw>14 then sc:SetWidth(pw-14) end
                end

                local lsmSub = SS.LSM and ("LibSharedMedia active - "..#SS:GetAvailableFonts().." fonts")
                                       or "Install LibSharedMedia-3.0 for more fonts/textures"
                local _,yPos=PageHdr(sc,-6,"Appearance",lsmSub)

                -- Font card
                local fontCard=Card(sc,yPos,"Font"); local cy=-28
                local cfl=FS(fontCard,13); cfl:SetPoint("TOPLEFT",fontCard,"TOPLEFT",10,cy)
                cfl:SetText(db.appearance.font or "Default"); cfl:SetTextColor(gl.r,gl.g,gl.b,1); cy=cy-20
                local fL=FS(fontCard,10); fL:SetPoint("TOPLEFT",fontCard,"TOPLEFT",10,cy)
                fL:SetText("Font Family"); fL:SetTextColor(gc.r,gc.g,gc.b,1); cy=cy-18
                local fDD=UI:CreateScrollableDropdown(fontCard,200,db.appearance.font or "Default",7)
                fDD:SetPoint("TOPLEFT",fontCard,"TOPLEFT",10,cy)
                local fi={}; for _,fn in ipairs(SS:GetAvailableFonts()) do table.insert(fi,{text=fn,value=fn}) end
                fDD:SetItems(fi,function(v,dt) SS:SetFont(v); cfl:SetText(dt); db.appearance.font=v end,{fontPreview=true})
                if db.appearance.font then fDD:SetSelectedValue(db.appearance.font,db.appearance.font) end; cy=cy-34
                local szL=FS(fontCard,10); szL:SetPoint("TOPLEFT",fontCard,"TOPLEFT",10,cy)
                szL:SetText("Size: "..db.appearance.fontSize.." pt"); szL:SetTextColor(gc.r,gc.g,gc.b,1); cy=cy-18
                local szSl=UI:CreateSlider(fontCard,8,24,db.appearance.fontSize,1)
                szSl:SetPoint("TOPLEFT",fontCard,"TOPLEFT",10,cy)
                szSl:SetScript("OnValueChanged",function(_,v)
                    v=math.floor(v); db.appearance.fontSize=v; szL:SetText("Size: "..v.." pt"); SS:UpdateAllFonts()
                end); cy=cy-38
                local flL=FS(fontCard,10); flL:SetPoint("TOPLEFT",fontCard,"TOPLEFT",10,cy)
                flL:SetText("Style"); flL:SetTextColor(gc.r,gc.g,gc.b,1); cy=cy-18
                local flags={{text="Outline",value="OUTLINE"},{text="Thick Outline",value="THICKOUTLINE"},
                             {text="Monochrome",value="MONOCHROME"},{text="None",value=""}}
                local cf=db.appearance.fontFlags or "OUTLINE"; local cfn="Outline"
                for _,fi2 in ipairs(flags) do if fi2.value==cf then cfn=fi2.text; break end end
                local flDD=UI:CreateScrollableDropdown(fontCard,160,cfn,4); flDD:SetPoint("TOPLEFT",fontCard,"TOPLEFT",10,cy)
                flDD:SetItems(flags,function(v) db.appearance.fontFlags=v; SS:UpdateAllFonts() end)
                flDD:SetSelectedValue(cf,cfn); cy=cy-8
                fontCard:SetCH(math.abs(cy)+8); yPos=yPos-fontCard:GetHeight()-10

                -- Texture card
                local texCard=Card(sc,yPos,"Texture"); local ty=-28
                local ctl=FS(texCard,12); ctl:SetPoint("TOPLEFT",texCard,"TOPLEFT",10,ty)
                ctl:SetText(db.appearance.texture or "Default"); ctl:SetTextColor(gl.r,gl.g,gl.b,1); ty=ty-20
                local txL=FS(texCard,10); txL:SetPoint("TOPLEFT",texCard,"TOPLEFT",10,ty)
                txL:SetText("Texture"); txL:SetTextColor(gc.r,gc.g,gc.b,1); ty=ty-18
                local tDD=UI:CreateScrollableDropdown(texCard,200,db.appearance.texture or "Default",6)
                tDD:SetPoint("TOPLEFT",texCard,"TOPLEFT",10,ty)
                local ti={}; for _,tn in ipairs(SS:GetAvailableTextures()) do table.insert(ti,{text=tn,value=tn}) end
                tDD:SetItems(ti,function(v,dt) SS:SetTexture(v); ctl:SetText(dt); db.appearance.texture=v end)
                if db.appearance.texture then tDD:SetSelectedValue(db.appearance.texture,db.appearance.texture) end
                ty=ty-34
                local pF=CreateFrame("Frame",nil,texCard,"BackdropTemplate"); pF:SetSize(200,16)
                pF:SetPoint("TOPLEFT",texCard,"TOPLEFT",10,ty)
                pF:SetBackdrop({bgFile=BT(),edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
                pF:SetBackdropColor(0.85,0.65,0.25,0.6); pF:SetBackdropBorderColor(0,0,0,1)
                ty=ty-10; texCard:SetCH(math.abs(ty)+8); yPos=yPos-texCard:GetHeight()-10

                -- Window card
                local winCard=Card(sc,yPos,"Window"); local wy=-28
                local sn=FS(winCard,10); sn:SetPoint("TOPLEFT",winCard,"TOPLEFT",10,wy)
                sn:SetText("Drag the bottom-right corner to resize. Size saves on release.")
                sn:SetTextColor(gc.r,gc.g,gc.b,1); wy=wy-22
                local rb=SB(winCard,"Reset Position",110,22); rb:SetPoint("TOPLEFT",winCard,"TOPLEFT",10,wy)
                rb:SetScript("OnClick",function()
                    f:ClearAllPoints()
                    local uw=UIParent:GetWidth(); local uh=UIParent:GetHeight()
                    f:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",(uw-f:GetWidth())/2,(uh+f:GetHeight())/2)
                end)
                wy=wy-8; winCard:SetCH(math.abs(wy)+8); yPos=yPos-winCard:GetHeight()-10

                sc:SetHeight(math.max(math.abs(yPos)+20,200))
                sp.Refresh=function() end
            end

            -- ── SUB: Sync  (Invite keyword, Trusted chars, Auto-sync) ─────────
            do
                local sp=MkSub("sync")
                local sf,sc,sb=ScrollArea(sp,0)
                sp.forceWidthSync=function()
                    local pw=sp:GetWidth(); if pw and pw>14 then sc:SetWidth(pw-14) end
                end
                local _,yPos=PageHdr(sc,-6,"Invite & Sync",nil)

                local invCard=Card(sc,yPos,"Invite keyword"); local iy=-28
                -- Keyword field
                local kwL=FS(invCard,10); kwL:SetPoint("TOPLEFT",invCard,"TOPLEFT",10,iy)
                kwL:SetText("Keyword"); kwL:SetTextColor(gc.r,gc.g,gc.b,1); iy=iy-18
                local kwEB=EB(invCard,0,22,"Leave blank to accept any SS signal")
                kwEB:SetPoint("TOPLEFT",  invCard,"TOPLEFT",  10, iy)
                kwEB:SetPoint("TOPRIGHT", invCard,"TOPRIGHT", -10,iy)
                kwEB:SetText(db.inviteKeyword or "")
                kwEB:SetScript("OnTextChanged",function(s)
                    db.inviteKeyword=s:GetText():match("^%s*(.-)%s*$") or ""
                end)
                local function SyncKwEB()
                    local saved=db.inviteKeyword or ""
                    if kwEB:GetText()~=saved then
                        kwEB:SetScript("OnTextChanged",nil)
                        kwEB:SetText(saved)
                        kwEB:SetScript("OnTextChanged",function(s)
                            db.inviteKeyword=s:GetText():match("^%s*(.-)%s*$") or ""
                        end)
                    end
                    if kwEB._ph then kwEB._ph:SetShown(saved=="") end
                end
                kwEB:HookScript("OnShow",SyncKwEB)
                SS.UpdateKeywordUI=SyncKwEB; SyncKwEB()
                iy=iy-28
                local kwHint=FS(invCard,9); kwHint:SetPoint("TOPLEFT",invCard,"TOPLEFT",10,iy)
                kwHint:SetText("Empty = auto-accept ALL invites.\nSet a word = only accept when 'Inv All' sends that keyword.")
                kwHint:SetTextColor(gc.r,gc.g,gc.b,0.85); iy=iy-32
                invCard:SetCH(math.abs(iy)+8); yPos=yPos-invCard:GetHeight()-10

                local trustCard=Card(sc,yPos,"Trusted characters"); local ty=-28
                local tcL=FS(trustCard,10); tcL:SetPoint("TOPLEFT",trustCard,"TOPLEFT",10,ty)
                tcL:SetText("Character names"); tcL:SetTextColor(gc.r,gc.g,gc.b,1); ty=ty-18
                local tcEB=EB(trustCard,0,22,"Char1, Char2, ...")
                tcEB:SetPoint("TOPLEFT",  trustCard,"TOPLEFT",  10, ty)
                tcEB:SetPoint("TOPRIGHT", trustCard,"TOPRIGHT", -10,ty)
                local function TrustListToString()
                    return table.concat(db.trustedCharacters or {}," , ")
                end
                local function StringToTrustList(s)
                    local t={}
                    for name in s:gmatch("[^,]+") do
                        local n=name:match("^%s*(.-)%s*$")
                        if n and n~="" then table.insert(t,n) end
                    end
                    return t
                end
                tcEB:SetText(TrustListToString())
                tcEB:SetScript("OnTextChanged",function(s)
                    db.trustedCharacters=StringToTrustList(s:GetText())
                    if tcEB._ph then tcEB._ph:SetShown(s:GetText()=="") end
                end)
                if tcEB._ph then tcEB._ph:SetShown(TrustListToString()=="") end
                ty=ty-28
                local tcHint=FS(trustCard,9); tcHint:SetPoint("TOPLEFT",trustCard,"TOPLEFT",10,ty)
                tcHint:SetText("Your own alts that are allowed to push their roster to you via Sync.")
                tcHint:SetTextColor(gc.r,gc.g,gc.b,0.85); ty=ty-28
                trustCard:SetCH(math.abs(ty)+8); yPos=yPos-trustCard:GetHeight()-10

                local syncCard=Card(sc,yPos,"Auto-sync"); local sy=-28
                local asCB=UI:CreateCheckbox(syncCard,"Auto-sync roster when joining a group", db.autoSync~=false)
                asCB:SetPoint("TOPLEFT",syncCard,"TOPLEFT",8,sy)
                asCB:SetScript("OnClick",function() db.autoSync=not (db.autoSync~=false); asCB:SetChecked(db.autoSync) end)
                sy=sy-26
                local arCB=UI:CreateCheckbox(syncCard,"Auto-invite from mains on login (clickers/summoners)", db.autoRequestInvite~=false)
                arCB:SetPoint("TOPLEFT",syncCard,"TOPLEFT",8,sy)
                arCB:SetScript("OnClick",function() db.autoRequestInvite=not (db.autoRequestInvite~=false); arCB:SetChecked(db.autoRequestInvite) end)
                sy=sy-26
                local aaCB=UI:CreateCheckbox(syncCard,"Accept ALL group invites (not just from this roster)", db.acceptAllInvites==true)
                aaCB:SetPoint("TOPLEFT",syncCard,"TOPLEFT",8,sy)
                aaCB:SetScript("OnClick",function() db.acceptAllInvites=not db.acceptAllInvites; aaCB:SetChecked(db.acceptAllInvites) end)
                sy=sy-26
                syncCard:SetCH(math.abs(sy)+6); yPos=yPos-syncCard:GetHeight()-10

                sc:SetHeight(math.max(math.abs(yPos)+20,200))
                sp.Refresh=function() end
            end

            -- Wire up panel refs
            panel.forceWidthSync=function()
                for _,p in pairs(sSubPanels) do if p.forceWidthSync then p.forceWidthSync() end end
            end
            panel.Refresh=function() end
            C_Timer.After(0.05,function() sBar:Layout(); sBar:Select("appearance", true) end)
        end

        -- ══════════════════════════════════════════════════════════════════
        -- RESIZE GRIP
        -- Frame is anchored TOPLEFT from creation — StartSizing only moves
        -- the bottom-right corner. isSizing completely blocks OnSizeChanged.
        -- ══════════════════════════════════════════════════════════════════
        local grip=CreateFrame("Button",nil,f)
        grip:SetSize(GRIP,GRIP); grip:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",-1,1)
        grip:SetFrameLevel(f:GetFrameLevel()+10)
        grip.dots={}
        for i,pos in ipairs({{2,2},{5,2},{8,2},{5,5},{8,5},{8,8}}) do
            local d=grip:CreateTexture(nil,"ARTWORK"); d:SetSize(2,2)
            d:SetPoint("BOTTOMLEFT",grip,"BOTTOMLEFT",pos[1],pos[2])
            d:SetColorTexture(Cr("ui","handle")); grip.dots[i]=d
        end
        grip:SetScript("OnEnter",function() for _,d in ipairs(grip.dots) do d:SetColorTexture(0.85,0.65,0.25,1) end end)
        grip:SetScript("OnLeave",function() for _,d in ipairs(grip.dots) do d:SetColorTexture(Cr("ui","handle")) end end)
        grip:SetScript("OnMouseDown",function(_,btn)
            if btn~="LeftButton" then return end
            isResizing=true; isSizing=true; f:StartSizing("BOTTOMRIGHT")
        end)
        grip:SetScript("OnMouseUp",function()
            f:StopMovingOrSizing(); isSizing=false; isResizing=false
            db.windowWidth=math.floor(f:GetWidth()); db.windowHeight=math.floor(f:GetHeight())
            tabBar:Layout()
            -- Force scroll child widths to sync now that resize is done
            for _,p in pairs(panels) do
                if p.forceWidthSync then p.forceWidthSync() end
            end
        end)
        f:SetScript("OnSizeChanged",function()
            if isSizing then return end; tabBar:Layout()
        end)

        -- ── Glue ──────────────────────────────────────────────────────────────
        SS.UI.mainFrame=f
        function SS.UI:Refresh()
            if not f:IsShown() then return end
            for _,p in pairs(panels) do if p:IsShown() and p.Refresh then p:Refresh() end end
        end
        function SS.UI:Toggle()
            if f:IsShown() then f:Hide()
            else
                if SS.FadeIn then SS.FadeIn(f) else f:Show() end
                C_Timer.After(0.02,function()
                    tabBar:Layout()
                    local tab=tabBar.active or (isWarlock and "queue" or "roster")
                    tabBar:Select(tab, true)
                end)
            end
        end
        C_Timer.After(0.06,function()
            if f:IsShown() then tabBar:Layout() end
            tabBar:Select(isWarlock and "queue" or "roster", true)
        end)
    end

    Build()
end

C_Timer.After(0.35, InitSummonAssistUI)
