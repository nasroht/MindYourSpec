-- MindYourSpec: Core runtime logic
-- Triggers spec-aware Solo & Group reminders on login, dual-spec swap, and group join.

local ADDON_NAME, ns = ...

local DEFAULT_DB = {
    chat = true,
    banner = true,
    bannerDuration = 8,
    notifyOnLeaveGroup = false,
    position = nil, -- { point, relativePoint, x, y }
    custom = {},    -- custom[classFile][specName][mode] = "text"
    muted = {},     -- muted[charKey][specName] = true
    snoozedToday = {}, -- snoozedToday[charKey] = "YYYY-MM-DD"
}

local state = {
    initialized = false,
    wasInGroup = false,
    lastSpecKey = nil,
    lastLoginShown = false,
}

local function ensureTable(tbl, key)
    if type(tbl[key]) ~= "table" then
        tbl[key] = {}
    end
    return tbl[key]
end

local function initDB()
    if type(MindYourSpecDB) ~= "table" then
        MindYourSpecDB = {}
    end
    for k, v in pairs(DEFAULT_DB) do
        if MindYourSpecDB[k] == nil then
            if type(v) == "table" then
                MindYourSpecDB[k] = {}
            else
                MindYourSpecDB[k] = v
            end
        end
    end
end

local function getPlayerClass()
    local _, classFile = UnitClass("player")
    return classFile or "UNKNOWN"
end

local function getCharacterKey()
    local name = (type(UnitName) == "function" and UnitName("player")) or "Unknown"
    local realm = (type(GetRealmName) == "function" and GetRealmName()) or "Unknown"
    return name .. "-" .. realm
end

local function getTodayKey()
    if type(date) == "function" then
        return date("%Y-%m-%d")
    end
    return os.date("%Y-%m-%d")
end

local function isSnoozedToday()
    if not MindYourSpecDB or type(MindYourSpecDB.snoozedToday) ~= "table" then
        return false
    end
    return MindYourSpecDB.snoozedToday[getCharacterKey()] == getTodayKey()
end

local function setSnoozedToday(snoozed)
    initDB()
    local charKey = getCharacterKey()
    if snoozed then
        MindYourSpecDB.snoozedToday[charKey] = getTodayKey()
    else
        MindYourSpecDB.snoozedToday[charKey] = nil
    end
end

local function isSpecMuted(specName)
    if not MindYourSpecDB or type(MindYourSpecDB.muted) ~= "table" then
        return false
    end
    local charMuted = MindYourSpecDB.muted[getCharacterKey()]
    return (type(charMuted) == "table" and charMuted[specName]) and true or false
end

local function shouldSuppressAuto(specName)
    return isSnoozedToday() or isSpecMuted(specName)
end

local function setSpecMuted(specName, muted)
    initDB()
    local charKey = getCharacterKey()
    if muted then
        local charMuted = ensureTable(MindYourSpecDB.muted, charKey)
        charMuted[specName] = true
    elseif type(MindYourSpecDB.muted[charKey]) == "table" then
        MindYourSpecDB.muted[charKey][specName] = nil
        if next(MindYourSpecDB.muted[charKey]) == nil then
            MindYourSpecDB.muted[charKey] = nil
        end
    end
end

local function isPlayerInGroup()
    if type(IsInGroup) == "function" then
        return IsInGroup()
    end
    if type(GetNumGroupMembers) == "function" then
        return (GetNumGroupMembers() or 0) > 0
    end
    if type(GetNumPartyMembers) == "function" and (GetNumPartyMembers() or 0) > 0 then
        return true
    end
    if type(GetNumRaidMembers) == "function" and (GetNumRaidMembers() or 0) > 0 then
        return true
    end
    return false
end

-- Detects active spec by counting points spent across the 3 talent trees.
-- Works cleanly for WoW: Forever dual-spec swaps without relying on Retail-only APIs.
local function getActiveSpec(classFile)
    classFile = classFile or getPlayerClass()
    local bestTab, bestPoints = nil, 0

    if type(GetNumTalentTabs) == "function" and type(GetTalentTabInfo) == "function" then
        local numTabs = GetNumTalentTabs() or 0
        for i = 1, numTabs do
            local name, _, pointsSpent, _, _, _, _ = GetTalentTabInfo(i)
            -- In some clients pointsSpent is the 3rd return (Classic/Forever); guard non-number.
            if type(pointsSpent) ~= "number" then
                pointsSpent = 0
            end
            if pointsSpent > bestPoints then
                bestPoints = pointsSpent
                bestTab = i
            end
        end
    end

    if bestTab and bestPoints > 0 then
        local specTable = ns.SpecNames[classFile]
        if specTable and specTable[bestTab] then
            return specTable[bestTab], bestTab, bestPoints
        end
    end

    return "General", nil, 0
end

local function getHint(classFile, specName, mode)
    -- Check user custom override first
    if MindYourSpecDB and MindYourSpecDB.custom
        and MindYourSpecDB.custom[classFile]
        and MindYourSpecDB.custom[classFile][specName]
        and MindYourSpecDB.custom[classFile][specName][mode]
    then
        return MindYourSpecDB.custom[classFile][specName][mode], true
    end

    local classHints = ns.Hints[classFile]
    if classHints and classHints[specName] and classHints[specName][mode] then
        return classHints[specName][mode], false
    end

    local defaultClass = ns.DefaultHints[classFile]
    if defaultClass and defaultClass[mode] then
        return defaultClass[mode], false
    end

    return "No hint configured for this spec yet. Set one with /mys set " .. mode .. " <text>.", false
end

local function formatModeLabel(mode)
    return (mode == "group") and "Group" or "Solo"
end

local function printMsg(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cff00ccff[MindYourSpec]|r " .. msg)
end

-- Build movable, click-to-dismiss, auto-fading banner frame.
local bannerFrame = nil
local hideTimer = 0
local currentBannerSpec = nil

local function createBanner()
    if bannerFrame then return bannerFrame end

    local f = CreateFrame("Frame", "MindYourSpecBanner", UIParent, "BackdropTemplate")
    f:SetSize(520, 96)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetClampedToScreen(true)
    f:SetFrameStrata("HIGH")
    f:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true,
        tileSize = 16,
        edgeSize = 14,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    f:SetBackdropColor(0.06, 0.06, 0.09, 0.92)
    f:SetBackdropBorderColor(0.45, 0.45, 0.55, 0.95)

    local pos = MindYourSpecDB and MindYourSpecDB.position
    if pos and pos.point then
        f:SetPoint(pos.point, UIParent, pos.relativePoint or pos.point, pos.x or 0, pos.y or -120)
    else
        f:SetPoint("TOP", UIParent, "TOP", 0, -120)
    end

    f:SetScript("OnDragStart", function(self)
        self:StartMoving()
    end)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relativePoint, x, y = self:GetPoint()
        MindYourSpecDB.position = {
            point = point,
            relativePoint = relativePoint,
            x = x,
            y = y,
        }
    end)
    f:SetScript("OnMouseUp", function(self, button)
        if button == "RightButton" then
            self:Hide()
        end
    end)

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -12)
    title:SetPoint("TOPRIGHT", f, "TOPRIGHT", -32, -12)
    title:SetJustifyH("LEFT")
    f.title = title

    local body = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    body:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
    body:SetPoint("RIGHT", f, "RIGHT", -14, 0)
    body:SetJustifyH("LEFT")
    body:SetJustifyV("TOP")
    body:SetWordWrap(true)
    f.body = body

    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetSize(22, 22)
    close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -4, -4)
    close:SetScript("OnClick", function() f:Hide() end)

    local snoozeBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    snoozeBtn:SetSize(180, 22)
    snoozeBtn:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 12, 10)
    if type(snoozeBtn.SetText) == "function" then
        snoozeBtn:SetText("Do not show again today")
    end
    if type(snoozeBtn.GetTextWidth) == "function" then
        local w = snoozeBtn:GetTextWidth()
        if type(w) == "number" and w > 0 then
            snoozeBtn:SetSize(math.max(150, math.min(240, w + 24)), 22)
        end
    end
    snoozeBtn:SetScript("OnClick", function()
        setSnoozedToday(true)
        printMsg("Snoozed automatic reminders for today on this character. Re-enable with /mys unmute.")
        f:Hide()
    end)
    f.snoozeBtn = snoozeBtn

    local muteBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    muteBtn:SetSize(300, 22)
    muteBtn:SetPoint("LEFT", snoozeBtn, "RIGHT", 8, 0)
    if type(muteBtn.SetText) == "function" then
        muteBtn:SetText("Do not show for this spec and character again")
    end
    if type(muteBtn.GetTextWidth) == "function" then
        local w = muteBtn:GetTextWidth()
        if type(w) == "number" and w > 0 then
            muteBtn:SetSize(math.max(220, math.min(340, w + 24)), 22)
        end
    end
    muteBtn:SetScript("OnClick", function()
        if currentBannerSpec then
            setSpecMuted(currentBannerSpec, true)
            printMsg(string.format("Muted reminders for %s on this character. Re-enable with /mys unmute.", currentBannerSpec))
        end
        f:Hide()
    end)
    f.muteBtn = muteBtn

    f:SetScript("OnUpdate", function(self, elapsed)
        if not self:IsShown() then return end
        hideTimer = hideTimer + elapsed
        local duration = (MindYourSpecDB and MindYourSpecDB.bannerDuration) or 8
        if hideTimer >= duration then
            local fadeElapsed = hideTimer - duration
            local alpha = 1 - (fadeElapsed / 1.0)
            if alpha <= 0 then
                self:Hide()
                self:SetAlpha(1)
            else
                self:SetAlpha(alpha)
            end
        end
    end)

    f:Hide()
    bannerFrame = f
    return f
end

local function displayBanner(header, bodyText, specName)
    if MindYourSpecDB.banner and type(CreateFrame) == "function" then
        local f = createBanner()
        currentBannerSpec = specName
        f.title:SetText(header)
        f.body:SetText(bodyText)
        local textHeight = f.body:GetStringHeight() or 32
        f:SetHeight(math.max(106, math.min(290, textHeight + 80)))
        hideTimer = 0
        f:SetAlpha(1)
        f:Show()
    end
end

local function showHint(mode)
    initDB()
    local classFile = getPlayerClass()
    local specName = getActiveSpec(classFile)
    mode = mode or (isPlayerInGroup() and "group" or "solo")

    local hintText, isCustom = getHint(classFile, specName, mode)
    local hex = ns.ClassColors[classFile] or "FFFFFF"
    local modeLabel = formatModeLabel(mode)
    local customTag = isCustom and " |cff88ff88(custom)|r" or ""
    local header = string.format("|cff%s%s|r — %s: Remember this:%s", hex, specName, modeLabel, customTag)

    if MindYourSpecDB.chat then
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ccff[MindYourSpec]|r " .. header)
        DEFAULT_CHAT_FRAME:AddMessage("  " .. hintText)
    end

    displayBanner(header, hintText, specName)

    return specName, mode, hintText
end

local function showAllHints()
    initDB()
    local classFile = getPlayerClass()
    local specName = getActiveSpec(classFile)
    local hex = ns.ClassColors[classFile] or "FFFFFF"

    local soloText, soloCustom = getHint(classFile, specName, "solo")
    local groupText, groupCustom = getHint(classFile, specName, "group")
    local soloTag = soloCustom and " |cff88ff88(custom)|r" or ""
    local groupTag = groupCustom and " |cff88ff88(custom)|r" or ""

    if MindYourSpecDB.chat then
        DEFAULT_CHAT_FRAME:AddMessage(string.format("|cff00ccff[MindYourSpec]|r |cff%s%s|r — Solo: Remember this:%s", hex, specName, soloTag))
        DEFAULT_CHAT_FRAME:AddMessage("  " .. soloText)
        DEFAULT_CHAT_FRAME:AddMessage(string.format("|cff00ccff[MindYourSpec]|r |cff%s%s|r — Group: Remember this:%s", hex, specName, groupTag))
        DEFAULT_CHAT_FRAME:AddMessage("  " .. groupText)
    end

    local header = string.format("|cff%s%s|r — Solo & Group:", hex, specName)
    local body = string.format("|cffffd100Solo%s:|r %s\n\n|cffffd100Group%s:|r %s", soloTag, soloText, groupTag, groupText)
    displayBanner(header, body, specName)

    return specName, soloText, groupText
end

-- Simple delayed call helper compatible with Classic/Forever clients
local function afterDelay(seconds, fn)
    if C_Timer and type(C_Timer.After) == "function" then
        C_Timer.After(seconds, fn)
    else
        fn()
    end
end

-- Slash commands
local function handleSlash(input)
    initDB()
    input = (input or ""):gsub("^%s+", ""):gsub("%s+$", "")
    local cmd, rest = input:match("^(%S+)%s*(.*)$")
    cmd = cmd and cmd:lower() or ""

    if cmd == "" or cmd == "show" then
        showHint(isPlayerInGroup() and "group" or "solo")
    elseif cmd == "solo" then
        showHint("solo")
    elseif cmd == "group" then
        showHint("group")
    elseif cmd == "all" then
        showAllHints()
    elseif cmd == "set" then
        local mode, text = rest:match("^(%S+)%s+(.+)$")
        mode = mode and mode:lower() or ""
        if (mode ~= "solo" and mode ~= "group") or not text or text == "" then
            printMsg("Usage: /mys set solo <text>  OR  /mys set group <text>")
            return
        end
        local classFile = getPlayerClass()
        local specName = getActiveSpec(classFile)
        local c = ensureTable(MindYourSpecDB.custom, classFile)
        local s = ensureTable(c, specName)
        s[mode] = text
        printMsg(string.format("Saved custom %s hint for %s (%s).", mode, specName, classFile))
        showHint(mode)
    elseif cmd == "reset" then
        if rest:lower() == "all" then
            MindYourSpecDB.custom = {}
            printMsg("Cleared all custom hints.")
        else
            local classFile = getPlayerClass()
            local specName = getActiveSpec(classFile)
            if MindYourSpecDB.custom[classFile] then
                MindYourSpecDB.custom[classFile][specName] = nil
            end
            printMsg(string.format("Reset custom hints for %s (%s) back to defaults.", specName, classFile))
        end
    elseif cmd == "chat" then
        MindYourSpecDB.chat = not MindYourSpecDB.chat
        printMsg("Chat output: " .. (MindYourSpecDB.chat and "ON" or "OFF"))
    elseif cmd == "banner" then
        MindYourSpecDB.banner = not MindYourSpecDB.banner
        printMsg("Popup banner: " .. (MindYourSpecDB.banner and "ON" or "OFF"))
    elseif cmd == "unmute" then
        setSnoozedToday(false)
        if rest:lower() == "all" then
            MindYourSpecDB.muted[getCharacterKey()] = nil
            printMsg("Re-enabled automatic reminders for all specs on this character.")
        else
            local specName = getActiveSpec(getPlayerClass())
            setSpecMuted(specName, false)
            printMsg(string.format("Re-enabled automatic reminders for %s on this character.", specName))
        end
    elseif cmd == "leave" then
        MindYourSpecDB.notifyOnLeaveGroup = not MindYourSpecDB.notifyOnLeaveGroup
        printMsg("Show Solo hint when leaving group: " .. (MindYourSpecDB.notifyOnLeaveGroup and "ON" or "OFF"))
    elseif cmd == "help" then
        printMsg("Commands:")
        printMsg("  /mys              — Show hint for current spec & mode (Solo/Group)")
        printMsg("  /mys solo | group — Preview Solo or Group hint")
        printMsg("  /mys all          — Show both Solo and Group hints")
        printMsg("  /mys set solo|group <text> — Save custom hint for current spec")
        printMsg("  /mys reset [all]  — Reset current spec (or all) to defaults")
        printMsg("  /mys unmute [all] — Re-enable muted reminders on this character")
        printMsg("  /mys chat         — Toggle chat output")
        printMsg("  /mys banner       — Toggle fading popup banner (drag to move, right-click to close)")
        printMsg("  /mys leave        — Toggle showing Solo hint when leaving a group")
    else
        printMsg("Unknown command. Type /mys help for options.")
    end
end

SLASH_MINDYOURSPEC1 = "/mys"
SLASH_MINDYOURSPEC2 = "/mindyourspec"
SlashCmdList["MINDYOURSPEC"] = handleSlash

-- Expose small API table for testing / external macros
ns.GetActiveSpec = getActiveSpec
ns.GetHint = getHint
ns.ShowHint = showHint
ns.HandleSlash = handleSlash
ns.IsSpecMuted = isSpecMuted
ns.SetSpecMuted = setSpecMuted
ns.IsSnoozedToday = isSnoozedToday
ns.SetSnoozedToday = setSnoozedToday

-- Event frame
local events = CreateFrame("Frame", "MindYourSpecEvents")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("GROUP_ROSTER_UPDATE")
events:RegisterEvent("PLAYER_TALENT_UPDATE")
pcall(function()
    events:RegisterEvent("ACTIVE_TALENT_GROUP_CHANGED")
end)

events:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" and arg1 == ADDON_NAME then
        initDB()
        state.initialized = true
    elseif event == "PLAYER_ENTERING_WORLD" then
        initDB()
        -- Delay slightly so talent points & group state settle on login
        if not state.lastLoginShown then
            state.lastLoginShown = true
            afterDelay(1.5, function()
                local classFile = getPlayerClass()
                local specName = getActiveSpec(classFile)
                state.lastSpecKey = classFile .. ":" .. specName
                state.wasInGroup = isPlayerInGroup()
                if not shouldSuppressAuto(specName) then
                    showHint(state.wasInGroup and "group" or "solo")
                end
            end)
        end
    elseif event == "GROUP_ROSTER_UPDATE" then
        if not state.lastLoginShown then return end
        local inGroup = isPlayerInGroup()
        local specName = getActiveSpec(getPlayerClass())
        if not shouldSuppressAuto(specName) then
            if inGroup and not state.wasInGroup then
                showHint("group")
            elseif (not inGroup) and state.wasInGroup and MindYourSpecDB and MindYourSpecDB.notifyOnLeaveGroup then
                showHint("solo")
            end
        end
        state.wasInGroup = inGroup
    elseif event == "ACTIVE_TALENT_GROUP_CHANGED" or event == "PLAYER_TALENT_UPDATE" then
        if not state.lastLoginShown then return end
        local classFile = getPlayerClass()
        local specName = getActiveSpec(classFile)
        local key = classFile .. ":" .. specName
        if state.lastSpecKey and key ~= state.lastSpecKey then
            state.lastSpecKey = key
            if not shouldSuppressAuto(specName) then
                showHint(isPlayerInGroup() and "group" or "solo")
            end
        else
            state.lastSpecKey = key
        end
    end
end)
