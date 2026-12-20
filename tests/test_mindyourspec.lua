-- Standalone Lua test suite for MindYourSpec

local messages = {}
local mockInGroup = false
local mockClass = "PALADIN"
local mockTalentPoints = { 0, 0, 31 } -- Retribution
local mockEventHandler = nil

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

function IsInGroup()
    return mockInGroup
end

function GetNumTalentTabs()
    return 3
end

function GetTalentTabInfo(i)
    return "Tab" .. i, "", mockTalentPoints[i] or 0
end

local function makeMockFrame()
    local f = {
        scripts = {},
        shown = false,
        alpha = 1,
        height = 80,
        title = { SetText = function(self, t) self.text = t end },
        body = {
            SetText = function(self, t) self.text = t end,
            GetStringHeight = function() return 40 end,
        },
    }
    function f:SetSize() end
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
    function f:SetAlpha(a) self.alpha = a end
    function f:Show() self.shown = true end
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
    return f
end

function CreateFrame()
    return makeMockFrame()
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

-- 7. Reset custom override via /mys reset
ns.HandleSlash("reset")
local _, isCustomAfter = ns.GetHint("PALADIN", "Protection", "solo")
assert(not isCustomAfter, "Reset failed")

print("ALL TESTS PASSED (" .. specCount .. " specs verified across 9 classes)")
