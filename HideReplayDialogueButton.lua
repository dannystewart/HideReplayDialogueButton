HideReplayDialogueButton = HideReplayDialogueButton or {}

local ADDON_NAME = "HideReplayDialogueButton"

local DEFAULTS = {
    debug = false,
}

local function toLower(str)
    if type(str) ~= "string" then
        return ""
    end
    if zo_strlower then
        return zo_strlower(str)
    end
    return string.lower(str)
end

local function logf(fmt, ...)
    local savedVars = HideReplayDialogueButton.savedVars
    if not (savedVars and savedVars.debug) then
        return
    end
    if select("#", ...) == 0 then
        d(ADDON_NAME .. ": " .. tostring(fmt))
        return
    end
    d(ADDON_NAME .. ": " .. string.format(fmt, ...))
end

local function hideControl(control, reason)
    if not control then
        return false
    end

    local wasHidden = control.IsHidden and control:IsHidden()

    if control.SetHidden then
        control:SetHidden(true)
    end
    if control.SetMouseEnabled then
        control:SetMouseEnabled(false)
    end
    if control.SetAlpha then
        control:SetAlpha(0)
    end

    -- Some UI layouts still reserve space for hidden controls. If this control supports sizing,
    -- collapsing it helps eliminate the empty gap under the dialogue window.
    if control.SetHeight then
        control:SetHeight(0)
    end
    if control.SetWidth then
        control:SetWidth(0)
    end

    local nowHidden = control.IsHidden and control:IsHidden()
    if not wasHidden and nowHidden then
        logf("Hid %s", reason or (control.GetName and control:GetName() or "<unnamed>"))
    end
    return (not wasHidden) and nowHidden
end

local function findAndHideReplayControls(root)
    if not root then
        return 0
    end

    local hiddenCount = 0
    local queue = { root }
    local queueIndex = 1
    local guard = 0

    while queueIndex <= #queue do
        guard = guard + 1
        if guard > 5000 then
            logf("Bailing out of scan after %d nodes (unexpected UI tree size)", guard)
            break
        end

        local control = queue[queueIndex]
        queueIndex = queueIndex + 1

        local name = ""
        if control and control.GetName then
            name = control:GetName() or ""
        end

        local matched = false
        local loweredName = toLower(name)
        if loweredName ~= "" and string.find(loweredName, "replay", 1, true) then
            matched = true
        end

        if not matched and control and control.GetText then
            local text = control:GetText()
            local loweredText = toLower(text)
            if loweredText ~= "" and string.find(loweredText, "replay", 1, true) then
                matched = true
            end
        end

        if matched then
            if hideControl(control, name ~= "" and name or "matched replay heuristics") then
                hiddenCount = hiddenCount + 1
            end
        end

        if control and control.GetNumChildren and control.GetChild then
            local numChildren = control:GetNumChildren() or 0
            for i = 1, numChildren do
                queue[#queue + 1] = control:GetChild(i)
            end
        end
    end

    return hiddenCount
end

local function hideReplayDialogueButtonNow()
    logf("Scanning for replay controls")
    local hidden = 0

    -- First try a few plausible global names in case ZOS uses a stable convention.
    local knownNames = {
        "ZO_InteractWindowReplayDialogueButton",
        "ZO_InteractWindowReplayButton",
        "ZO_InteractWindowReplayDialogue",
        "ZO_DialogueReplayDialogueButton",
        "ZO_DialogueReplayButton",
    }

    for _, controlName in ipairs(knownNames) do
        if _G[controlName] then
            if hideControl(_G[controlName], controlName) then
                hidden = hidden + 1
            end
        end
    end

    -- Then do a resilient scan of likely roots (keyboard + gamepad variants).
    hidden = hidden + findAndHideReplayControls(_G["ZO_InteractWindow"])
    hidden = hidden + findAndHideReplayControls(_G["ZO_InteractWindowGamepad"])
    hidden = hidden + findAndHideReplayControls(_G["ZO_DialogueWindow"])

    logf("Hidden controls total: %d", hidden)
end

local function scheduleHideReplayDialogueButton()
    -- Delay by a frame so the control exists even if ZOS creates it late.
    if zo_callLater then
        zo_callLater(hideReplayDialogueButtonNow, 0)
    else
        hideReplayDialogueButtonNow()
    end
end

local function hookInteraction()
    if not (INTERACTION and ZO_PostHook) then
        return
    end

    ZO_PostHook(INTERACTION, "InitializeInteractWindow", function()
        scheduleHideReplayDialogueButton()
    end)

    -- Extra coverage for patches where the replay control is inserted after init.
    if INTERACTION.UpdateChatterOptions then
        ZO_PostHook(INTERACTION, "UpdateChatterOptions", function()
            scheduleHideReplayDialogueButton()
        end)
    end
end

local function registerEvents()
    if not EVENT_MANAGER then
        return
    end

    if EVENT_CHATTER_BEGIN then
        EVENT_MANAGER:RegisterForEvent(ADDON_NAME, EVENT_CHATTER_BEGIN, scheduleHideReplayDialogueButton)
    end
    if EVENT_OPEN_INTERACT_WINDOW then
        EVENT_MANAGER:RegisterForEvent(ADDON_NAME, EVENT_OPEN_INTERACT_WINDOW, scheduleHideReplayDialogueButton)
    end
end

local function registerSlashCommands()
    if not SLASH_COMMANDS then
        return
    end

    SLASH_COMMANDS["/hrdbdebug"] = function()
        local savedVars = HideReplayDialogueButton.savedVars
        if not savedVars then
            d(ADDON_NAME .. ": saved vars not ready yet")
            return
        end
        savedVars.debug = not savedVars.debug
        d(ADDON_NAME .. ": debug " .. (savedVars.debug and "ON" or "OFF"))
        scheduleHideReplayDialogueButton()
    end
end

local function onAddOnLoaded(_, addonName)
    if addonName ~= ADDON_NAME then
        return
    end

    HideReplayDialogueButton.savedVars = ZO_SavedVars:New("HideReplayDialogueButton_SavedVariables", 1, nil, DEFAULTS)

    hookInteraction()
    registerEvents()
    registerSlashCommands()

    scheduleHideReplayDialogueButton()
end

EVENT_MANAGER:RegisterForEvent(ADDON_NAME, EVENT_ADD_ON_LOADED, onAddOnLoaded)
