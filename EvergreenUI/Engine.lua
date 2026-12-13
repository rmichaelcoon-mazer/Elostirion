local _, E = ...
E.modules, E.order, E.pending = {}, {}, {}
function E:Register(name, module)
    assert(not self.modules[name], "Duplicate UI module: "..name)
    self.modules[name] = module
    self.order[#self.order+1] = name
end

function E:OutOfCombat(key, callback)
    if InCombatLockdown() then self.pending[key] = callback; return end
    self.pending[key] = nil
    callback()
end

function E:Run(method)
    for _, name in ipairs(self.order) do
        local module = self.modules[name]
        if not module.failed and module[method] then
            local ok, err = pcall(module[method], module, self)
            if not ok then
                module.failed = true
                if module.Shutdown then pcall(module.Shutdown, module) end
                local restored, reason = pcall(self.Ownership.Restore, self.Ownership, module)
                print("Evergreen UI: "..name.." disabled. "..tostring(err))
                if not restored then print("Evergreen UI: "..tostring(reason)) end
                if name == "Layout" then return false end
            end
        end
    end
    return true
end

local function layout()
    if E.ready then E:Run("Layout") end
end

local events = CreateFrame("Frame")
for _, event in ipairs({"PLAYER_LOGIN","PLAYER_REGEN_ENABLED","DISPLAY_SIZE_CHANGED","UI_SCALE_CHANGED"}) do
    events:RegisterEvent(event)
end
events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        EvergreenUILayoutDB = EvergreenUILayoutDB or {}
        E.db = EvergreenUILayoutDB
        SLASH_EVERGREENREPLACEMENT1 = "/egui"
        SlashCmdList.EVERGREENREPLACEMENT = function(msg)
            if msg == "check" then
                print("Evergreen UI: "..E.modules.ActionBars:Check())
                return
            end
            if InCombatLockdown() then print("Evergreen UI: leave combat first."); return end
            if msg == "compare" then
                E.db.compare = not E.db.compare
            elseif msg == "bars" then
                if not E.db.enabled then print("Enable Evergreen UI with /egui first."); return end
                E.db.previewBars = not E.db.previewBars
            elseif not msg or msg == "" then
                E.db.enabled = not E.db.enabled
            else
                print("/egui toggles the UI. /egui bars toggles the action preview. /egui check compares slots.")
                return
            end
            ReloadUI()
        end
        if E.db.enabled then
            E:OutOfCombat("start", function()
                E.ready = E:Run("Initialize")
                layout()
            end)
        end
    elseif event == "PLAYER_REGEN_ENABLED" then
        local pending = E.pending
        E.pending = {}
        for _, callback in pairs(pending) do callback() end
    elseif E.ready then
        E:OutOfCombat("layout", layout)
    end
end)
