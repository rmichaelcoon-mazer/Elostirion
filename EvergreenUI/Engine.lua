local _, E = ...
E.modules = {}
E.order = {}
E.pending = {}
function E:Register(name, module)
    assert(not self.modules[name], "Duplicate UI module: "..name)
    self.modules[name] = module
    self.order[#self.order+1] = name
end
function E:OutOfCombat(key, callback)
    if InCombatLockdown() then self.pending[key] = callback; return end
    callback()
end
function E:Run(method)
    for _, name in ipairs(self.order) do
        local module = self.modules[name]
        if module[method] then
            local ok, err = pcall(module[method], module, self)
            if not ok then geterrorhandler()(err) end
        end
    end
end
local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("DISPLAY_SIZE_CHANGED")
events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        EvergreenUILayoutDB = EvergreenUILayoutDB or {}
        E.db = EvergreenUILayoutDB
        if E.db.enabled then E:Run("Initialize"); E:Run("Layout") end
        SLASH_EVERGREENREPLACEMENT1 = "/egui"
        SlashCmdList.EVERGREENREPLACEMENT = function()
            if InCombatLockdown() then print("Evergreen UI: leave combat first."); return end
            E.db.enabled = not E.db.enabled
            ReloadUI()
        end
    elseif event == "PLAYER_REGEN_ENABLED" then
        local pending = E.pending
        E.pending = {}
        for _, callback in pairs(pending) do callback() end
    elseif E.db and E.db.enabled then
        E:OutOfCombat("layout", function() E:Run("Layout") end)
    end
end)
