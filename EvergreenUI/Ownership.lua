local _, E = ...
-- Explicit ownership prevents two replacement modules from managing one frame.
local O = { claims = {}, originals = {} }
E.Ownership = O
function O:Claim(key, owner)
    local existing = self.claims[key]
    assert(not existing or existing == owner, "UI ownership conflict: "..key)
    self.claims[key] = owner
end
function O:Capture(frame, owner)
    assert(not InCombatLockdown())
    local old = self.originals[frame]
    assert(not old or old.owner == owner, "Native frame already owned")
    if old then return end
    local state = {owner=owner, parent=frame:GetParent(), shown=frame:IsShown(), points={},
                   width=frame:GetWidth(), height=frame:GetHeight()}
    for i=1,frame:GetNumPoints() do state.points[i] = {frame:GetPoint(i)} end
    self.originals[frame] = state
    return state
end
function O:Suppress(frame, owner)
    assert(frame and not InCombatLockdown(), "Frame suppression requires an out-of-combat frame")
    if not self:Capture(frame, owner) then return end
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
            frame:ClearAllPoints()
            frame:SetParent(state.parent)
            frame:SetSize(state.width,state.height)
            for _, point in ipairs(state.points) do frame:SetPoint(unpack(point,1,5)) end
            if state.mask then frame:SetMaskTexture(state.mask) end
            if state.shown then frame:Show() else frame:Hide() end
            self.originals[frame] = nil
        end
    end
    for key, value in pairs(self.claims) do
        if value == owner then self.claims[key] = nil end
    end
end
