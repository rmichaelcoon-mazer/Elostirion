local _, E = ...
-- Explicit ownership prevents two replacement modules from managing one frame.
local O = { claims = {}, originals = {} }
E.Ownership = O
function O:Claim(key, owner)
    local existing = self.claims[key]
    assert(not existing or existing == owner, "UI ownership conflict: "..key)
    self.claims[key] = owner
end
function O:Suppress(frame, owner)
    assert(frame and not InCombatLockdown(), "Frame suppression requires an out-of-combat frame")
    local existing = self.originals[frame]
    assert(not existing or existing.owner == owner, "Native frame already owned")
    if existing then return end
    self.originals[frame] = {owner=owner, parent=frame:GetParent(), shown=frame:IsShown()}
    if not self.hidden then
        self.hidden = CreateFrame("Frame", nil, UIParent)
        self.hidden:Hide()
    end
    frame:SetParent(self.hidden)
    frame:Hide()
end
-- Restoration is for initialization failure, not live toggling of secure UI.
function O:Restore(owner)
    assert(not InCombatLockdown(), "Frame restoration requires leaving combat")
    for frame, state in pairs(self.originals) do
        if state.owner == owner then
            frame:SetParent(state.parent)
            if state.shown then frame:Show() else frame:Hide() end
            self.originals[frame] = nil
        end
    end
    for key, value in pairs(self.claims) do
        if value == owner then self.claims[key] = nil end
    end
end
