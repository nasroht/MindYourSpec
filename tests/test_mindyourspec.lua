-- Standalone Lua test suite for MindYourSpec

local messages = {}
local mockInGroup = false
local mockClass = "PALADIN"
local mockTalentPoints = { 0, 0, 31 } -- Retribution
local mockPlayerName = "Testpal"
local mockRealmName = "Forever"
local mockToday = "2026-12-21"
local mockEventHandler = nil
local createdFrames = {}

-- Minimal WoW API mocks
UIParent = {}
SlashCmdList = {}
DEFAULT_CHAT_FRAME = {
    AddMessage = function(_, msg)
        table.insert(messages, msg)
    end,
}

C_Timer = {
    After = function(_, fn) fn() end,
}

function UnitClass()
    return mockClass:sub(1, 1) .. mockClass:sub(2):lower(), mockClass
end

function UnitName()
    return mockPlayerName
end

function GetRealmName()
    return mockRealmName
end

function date()
    return mockToday
end

function IsInGroup()
    return mockInGroup
end

function GetNumTalentTabs()
    return 3
end

function GetTalentTabInfo(i)
    return "Tab" .. i, "", mockTalentPoints[i] or 0
end

local function makeMockFrame(frameType, name)
    local f = {
        frameType = frameType,
        name = name,
        scripts = {},
        shown = false,
        showCount = 0,
        alpha = 1,
        height = 80,
        width = 0,
        text = "",
        title = { SetText = function(self, t) self.text = t end },
        body = {
            SetText = function(self, t) self.text = t end,
            GetStringHeight = function() return 40 end,
        },
    }
    function f:SetSize(w, h)
        self.width = w
        self.height = h
    end
    function f:SetHeight(h) self.height = h end
    function f:SetMovable() end
    function f:EnableMouse() end
    function f:RegisterForDrag() end
    function f:SetClampedToScreen() end
    function f:SetFrameStrata() end
    function f:SetBackdrop() end
    function f:SetBackdropColor() end
    function f:SetBackdropBorderColor() end
    function f:SetPoint() end
    function f:GetPoint() return "TOP", UIParent, "TOP", 0, -120 end
    function f:StartMoving() end
    function f:StopMovingOrSizing() end
    function f:SetAlpha(a) self.alpha = a end
    function f:GetAlpha() return self.alpha end
    function f:SetText(t) self.text = t end
    function f:GetTextWidth() return #(self.text or "") * 6 end
    function f:Show()
        self.shown = true
        self.showCount = self.showCount + 1
    end
    function f:Hide() self.shown = false end
    function f:IsShown() return self.shown end
    function f:CreateFontString()
        return {
            SetPoint = function() end,
            SetJustifyH = function() end,
            SetJustifyV = function() end,
            SetWordWrap = function() end,
            SetText = function(self, t) self.text = t end,
            GetStringHeight = function() return 40 end,
        }
    end
    function f:RegisterEvent() end
    function f:SetScript(ev, fn)
        self.scripts[ev] = fn
        if ev == "OnEvent" then mockEventHandler = fn end
    end
    table.insert(createdFrames, f)
    return f
end

function CreateFrame(frameType, name)
    return makeMockFrame(frameType, name)
end

local function getBanner()
    for _, f in ipairs(createdFrames) do
        if f.name == "MindYourSpecBanner" then
            return f
        end
    end
    return nil
end

-- Load addon files sharing namespace table
local ns = {}
local base = arg[1] or "."

local f1 = assert(loadfile(base .. "/HintsData.lua"))
f1("MindYourSpec", ns)

local f2 = assert(loadfile(base .. "/Core.lua"))
f2("MindYourSpec", ns)

-- 1. Verify all 9 classes x 3 specs have non-empty solo & group hints
local expectedClasses = {
    "DRUID", "HUNTER", "MAGE", "PALADIN", "PRIEST",
    "ROGUE", "SHAMAN", "WARLOCK", "WARRIOR",
}
local specCount = 0
for _, cls in ipairs(expectedClasses) do
    assert(ns.DefaultHints[cls] and ns.DefaultHints[cls].solo ~= "", "Missing default solo for " .. cls)
    assert(ns.DefaultHints[cls] and ns.DefaultHints[cls].group ~= "", "Missing default group for " .. cls)
    assert(ns.ClassColors[cls], "Missing color for " .. cls)
    for tab = 1, 3 do
        local specName = ns.SpecNames[cls][tab]
        assert(specName, "Missing specName for " .. cls .. " tab " .. tab)
        local h = ns.Hints[cls][specName]
        assert(h and type(h.solo) == "string" and #h.solo > 10, "Bad solo hint for " .. cls .. "/" .. specName)
        assert(h and type(h.group) == "string" and #h.group > 10, "Bad group hint for " .. cls .. "/" .. specName)
        specCount = specCount + 1
    end
end
assert(specCount == 27, "Expected 27 specs, got " .. specCount)

-- 2. Simulate login as Solo Retribution Paladin
mockEventHandler(nil, "ADDON_LOADED", "MindYourSpec")
mockEventHandler(nil, "PLAYER_ENTERING_WORLD")
assert(#messages >= 2, "Expected login message")
assert(messages[1]:find("Retribution") and messages[1]:find("Solo"), "Expected Retribution Solo on login, got: " .. messages[1])

local banner = assert(getBanner(), "Expected MindYourSpecBanner frame to be created")
assert(banner.shown, "Expected banner to be shown on login")
assert(banner.muteBtn, "Expected mute button on banner")
assert(banner.muteBtn.text == "Do not show for this spec and character again", "Unexpected mute button text")

-- 3. Simulate joining a group (solo -> group)
messages = {}
mockInGroup = true
mockEventHandler(nil, "GROUP_ROSTER_UPDATE")
assert(#messages >= 2, "Expected group join message")
assert(messages[1]:find("Retribution") and messages[1]:find("Group"), "Expected Retribution Group on join, got: " .. messages[1])

-- 4. Duplicate GROUP_ROSTER_UPDATE while already in group should NOT spam
messages = {}
mockEventHandler(nil, "GROUP_ROSTER_UPDATE")
assert(#messages == 0, "Should not spam while already in group")

-- 5. Dual-spec swap: Retribution -> Protection
messages = {}
mockTalentPoints = { 0, 31, 0 }
mockEventHandler(nil, "ACTIVE_TALENT_GROUP_CHANGED")
assert(#messages >= 2, "Expected spec swap message")
assert(messages[1]:find("Protection") and messages[1]:find("Group"), "Expected Protection Group on swap, got: " .. messages[1])

-- 6. Custom override via /mys set solo
messages = {}
mockInGroup = false
ns.HandleSlash("set solo Remember Righteous Fury OFF!")
local text, isCustom = ns.GetHint("PALADIN", "Protection", "solo")
assert(isCustom and text == "Remember Righteous Fury OFF!", "Custom override failed")

-- 7. Reset custom override via /mys reset and /mys reset all
ns.HandleSlash("reset")
local _, isCustomAfter = ns.GetHint("PALADIN", "Protection", "solo")
assert(not isCustomAfter, "Reset failed")

ns.HandleSlash("set group Test group override")
ns.HandleSlash("reset all")
local _, isCustomAllAfter = ns.GetHint("PALADIN", "Protection", "group")
assert(not isCustomAllAfter, "Reset all failed")

-- 8. General fallback when 0 talent points spent
mockTalentPoints = { 0, 0, 0 }
local genSpec = ns.GetActiveSpec("PALADIN")
assert(genSpec == "General", "Expected General with 0 talent points, got: " .. tostring(genSpec))
local genText, genCustom = ns.GetHint("PALADIN", "General", "solo")
assert(not genCustom and genText == ns.DefaultHints.PALADIN.solo, "General fallback mismatch")

-- 9. /mys all shows both Solo and Group in chat and in a single combined banner
mockTalentPoints = { 0, 0, 31 } -- Retribution
messages = {}
local showsBefore = banner.showCount
ns.HandleSlash("all")
assert(banner.showCount == showsBefore + 1, "/mys all should update the banner once, not overwrite twice")
assert(banner.body.text:find("Solo") and banner.body.text:find("Group"), "/mys all banner missing Solo or Group")
assert(#messages == 4, "Expected 4 chat lines for /mys all, got " .. #messages)

-- 10. Mute button mutes spec for current character only, manual still works, /mys unmute restores
assert(not ns.IsSpecMuted("Retribution"), "Retribution should not start muted")
banner.muteBtn.scripts["OnClick"]()
assert(not banner.shown, "Expected banner to hide after clicking mute button")
assert(ns.IsSpecMuted("Retribution"), "Expected Retribution to be muted after click")

-- Automatic swap to muted spec stays silent
mockTalentPoints = { 0, 31, 0 } -- Protection
mockEventHandler(nil, "PLAYER_TALENT_UPDATE")
messages = {}
banner:Hide()
mockTalentPoints = { 0, 0, 31 } -- back to muted Retribution
mockEventHandler(nil, "PLAYER_TALENT_UPDATE")
assert(#messages == 0, "Muted spec should not emit automatic chat alerts")
assert(not banner.shown, "Muted spec should not show automatic banner")

-- Alt character is NOT muted
mockPlayerName = "Altpal"
assert(not ns.IsSpecMuted("Retribution"), "Mute must be scoped per character")

-- Back on original character, manual /mys solo still displays
mockPlayerName = "Testpal"
messages = {}
ns.HandleSlash("solo")
assert(#messages >= 2 and banner.shown, "Manual /mys solo should still show when muted")

-- /mys unmute restores current spec; /mys unmute all clears all mutes on this character
ns.HandleSlash("unmute")
assert(not ns.IsSpecMuted("Retribution"), "/mys unmute failed")
ns.SetSpecMuted("Retribution", true)
ns.SetSpecMuted("Protection", true)
ns.HandleSlash("unmute all")
assert(not ns.IsSpecMuted("Retribution") and not ns.IsSpecMuted("Protection"), "/mys unmute all failed")

-- 11. notifyOnLeaveGroup toggle (/mys leave)
mockInGroup = true
mockEventHandler(nil, "GROUP_ROSTER_UPDATE")
messages = {}
mockInGroup = false
mockEventHandler(nil, "GROUP_ROSTER_UPDATE")
assert(#messages == 0, "Should not notify on leave when disabled")

ns.HandleSlash("leave")
mockInGroup = true
mockEventHandler(nil, "GROUP_ROSTER_UPDATE")
messages = {}
mockInGroup = false
mockEventHandler(nil, "GROUP_ROSTER_UPDATE")
assert(#messages >= 2 and messages[1]:find("Solo"), "Expected Solo hint on leave when enabled")
ns.HandleSlash("leave") -- restore default off

-- 12. Chat / banner toggles and help command
ns.HandleSlash("chat")
assert(MindYourSpecDB.chat == false, "Expected chat toggled OFF")
ns.HandleSlash("chat")
assert(MindYourSpecDB.chat == true, "Expected chat toggled ON")

ns.HandleSlash("banner")
assert(MindYourSpecDB.banner == false, "Expected banner toggled OFF")
ns.HandleSlash("banner")
assert(MindYourSpecDB.banner == true, "Expected banner toggled ON")

messages = {}
ns.HandleSlash("help")
assert(#messages >= 5, "Expected help output")

-- 13. Banner auto-fade and hide after bannerDuration
ns.HandleSlash("solo")
assert(banner.shown and banner.alpha == 1, "Expected visible opaque banner before fade")
banner.scripts["OnUpdate"](banner, 8.5)
assert(banner.shown and banner.alpha < 1 and banner.alpha > 0, "Expected banner fading at 8.5s")
banner.scripts["OnUpdate"](banner, 1.0)
assert(not banner.shown and banner.alpha == 1, "Expected banner hidden and alpha reset after fade")

-- 14. Snooze-today button ("Do not show again today")
assert(banner.snoozeBtn and banner.snoozeBtn.text == "Do not show again today", "Missing snooze button")
assert(not ns.IsSnoozedToday(), "Should not start snoozed today")
banner:Show()
banner.snoozeBtn.scripts["OnClick"]()
assert(not banner.shown, "Expected banner to hide after clicking snooze button")
assert(ns.IsSnoozedToday(), "Expected character to be snoozed today")

-- Automatic triggers stay silent while snoozed
messages = {}
mockInGroup = true
mockEventHandler(nil, "GROUP_ROSTER_UPDATE")
assert(#messages == 0 and not banner.shown, "Group join should stay silent while snoozed today")

mockTalentPoints = { 0, 31, 0 }
mockEventHandler(nil, "PLAYER_TALENT_UPDATE")
assert(#messages == 0 and not banner.shown, "Spec swap should stay silent while snoozed today")

-- Alt character is not snoozed
mockPlayerName = "Altpal"
assert(not ns.IsSnoozedToday(), "Snooze must be scoped per character")
mockPlayerName = "Testpal"

-- Manual /mys solo still works while snoozed
messages = {}
ns.HandleSlash("solo")
assert(#messages >= 2 and banner.shown, "Manual /mys solo should still show while snoozed")

-- Next calendar day automatically clears snooze
mockToday = "2026-12-22"
assert(not ns.IsSnoozedToday(), "Snooze should expire on the next day")

-- /mys unmute clears active snooze
ns.SetSnoozedToday(true)
assert(ns.IsSnoozedToday(), "Expected snooze set before unmute")
ns.HandleSlash("unmute")
assert(not ns.IsSnoozedToday(), "/mys unmute should clear today's snooze")

print("ALL TESTS PASSED (27 specs verified across 9 classes + banner/mute/snooze/slash/fade)")
