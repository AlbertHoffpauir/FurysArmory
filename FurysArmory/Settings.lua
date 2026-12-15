-- Fury's Armory: its settings page (Settings > Addons > Fury's Armory).
--   Intro and Start here on top, the main switch, then More from Fury at the bottom.
--   Fury's Armory starts turned off: nothing runs until you turn it on here.
local A = FurysArmory
local panel

function A.IsOn() return A.SV().on == true end

function A.SetOn(on)
    A.SV().on = on
    A.Listen(on)
    if on then
        A.Msg("Fury's Armory is on. Type /farmory to open it.")
    elseif SCENE_MANAGER:IsShowing(A.SCENE) then
        SCENE_MANAGER:Hide(A.SCENE)
    end
end

-- Start here opens the first-time guide (2026.12.15.27); its first step turns Fury's Armory on.
function A.StartHere()
    A.ShowWalkthrough()
end

function A.InitSettings()
    local LAM = LibAddonMenu2
    panel = LAM:RegisterAddonPanel("FurysArmory_Settings", {
        type = "panel",
        name = "Fury's Armory",
        displayName = "|cA08CFFFury's Armory|r",
        author = "Furyous",
        version = A.version,
        registerForRefresh = true,
    })
    local options = {
        { type = "description",
          text = "More builds than the armory has slots. Your armory keeps your curse and mundus (your base); Fury's Armory keeps everything else as variations: skills and morphs, both bars, attributes, gear and champion bar. Load one with one click, using the game's free respec.\n\nAlpha: please report anything odd." },
        { type = "button", name = "Start here", width = "half",
          func = function() A.StartHere() end,
          tooltip = "A short guide to get you started. Its first step turns Fury's Armory on." },
        { type = "header", name = "Fury's Armory", fixed = true },
        { type = "checkbox", name = "Turn on Fury's Armory",
          getFunc = function() return A.IsOn() end,
          setFunc = function(v) A.SetOn(v) end,
          default = false,
          tooltip = "Turns Fury's Armory on. Off, it does nothing at all: no window, no chat lines." },
        { type = "button", name = "Open window", width = "half",
          func = function() A.ToggleWindow() end, disabled = function() return not A.IsOn() end,
          tooltip = "Opens the Fury's Armory window (also /farmory)." },
        { type = "button", name = "Back up armory", width = "half",
          func = function() A.BackupArmory() end, disabled = function() return not A.IsOn() end,
          tooltip = "Saves a written copy of every armory build and shows it in the window. Your first copy is always kept (/farmory first)." },
        { type = "button", name = "Armory builds to variations", width = "half",
          func = function() A.ConfirmArmoryToVariations() end, disabled = function() return not A.IsOn() end,
          tooltip = "Makes one variation from each armory build: both bars with morphs, attributes, champion bar, gear and base. The armory doesn't tell which passives a build bought, so those stay as you have them when you load one. For a full copy, load the slot at the armory and press Save new in the window." },
        { type = "button", name = "Copy latest backup", width = "half",
          func = function() A.ShowCopy("latest") end, disabled = function() return not A.IsOn() end,
          tooltip = "Shows your latest armory backup in a window you can copy from (Select all, then Ctrl+C). One line per detail with tabs between the columns, so it pastes into a spreadsheet." },
        { type = "button", name = "Copy first backup", width = "half",
          func = function() A.ShowCopy("first") end, disabled = function() return not A.IsOn() end,
          tooltip = "The same for your very first backup, kept for good even after later backups." },
    }
    options = A.Theme.Boxes(options, true)
    A.Theme.MoreOptions(options)
    LAM:RegisterOptionControls("FurysArmory_Settings", options)
    A.Theme.StylePanel(panel)
end

function A.OpenSettings()
    LibAddonMenu2:OpenToPanel(panel)
end
