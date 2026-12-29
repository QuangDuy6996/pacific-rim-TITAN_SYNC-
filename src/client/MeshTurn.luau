--!strict
-- The engine charges a mesh that is being made for the largest size there is, and has room for one of those beside the machine in the bay.
-- So whoever makes one waits for the one before: two at the same moment and the second would not come at all.
-- First come, first served: the pilots ask before the foe does.
local busy, first, last = false, 1, 0
return function(make: () -> any, stop: (() -> boolean)?): any
    last += 1
    local mine = last
    while busy or first ~= mine do task.wait() end
    first += 1
    if stop and stop() then return nil end
    busy = true
    local ok, what = false, nil :: any
    for try = 1, 5 do
        ok, what = pcall(make)
        if ok or try == 5 or (stop and stop()) then break end
        task.wait(0.25) -- what was thrown away a moment ago is not given back at once
    end
    busy = false
    if not ok then error(what, 0) end
    return what
end
