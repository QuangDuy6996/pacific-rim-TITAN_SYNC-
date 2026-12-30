--!strict
-- The pad shakes in the pilot's hands with what the machine takes. big, small: 0..1 for the two motors, worked out without the engine.
local R = {}
function R.new(motor: ((boolean, number) -> ())?): any
    return { left = 0, last = -1, motor = motor }
end
-- strength: the jolt of the camera, 0..1
function R.hit(self: any, strength: number)
    self.left = math.clamp(math.max(self.left, strength), 0, 1)
end
-- on: the pilot wants it and holds a pad. The motors stop by themselves, and at once when it is switched off.
function R.step(self: any, dt: number, on: boolean): (number, number)
    self.left = if on then math.max(0, self.left - dt * 2.4) else 0
    local big, small = math.min(1, self.left * 1.2), math.min(1, math.sqrt(self.left) * 0.6)
    if self.left < 0.02 then big, small = 0, 0 end
    if self.motor and math.abs(big - self.last) > 0.04 or self.motor and big == 0 and self.last ~= 0 then
        self.last = big
        self.motor(true, big)
        self.motor(false, small)
    end
    return big, small
end
return R
