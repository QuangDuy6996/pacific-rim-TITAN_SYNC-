--!strict
-- All clocks are simulation seconds. A shared reactor belongs to a chassis, never a seat.
return function(C: any)
    local R: any = {}
    local T = C.tune
    function R.sync(m: any, n: number)
        m.sync = math.clamp(m.sync + n, 0, 100)
    end
    local function clearHold(m: any)
        m.stabilizer, m.releasePilot = nil, nil
        m.stableAt, m.rightAt = nil, nil
        if m.ask == "Emergency" then
            m.ask, m.deadline = "", 0
        end
    end
    function R.detach(m: any, id: number)
        if m.stabilizer == id then m.stabilizer, m.stableAt = nil, nil end
        if m.releasePilot == id then m.releasePilot, m.rightAt = nil, nil end
        if not m.stabilizer and not m.releasePilot then clearHold(m) end
    end
    function R.stop(m: any)
        clearHold(m)
        m.od = 0
        m.mode = "Normal"
        m.untilAt = 0
        m.ask = ""
        m.window = 0
        m.guard = 0
        m.action = ""
    end
    function R.check(m: any, t: number)
        m.heat = math.clamp(m.heat, 0, 100)
        m.energy = math.clamp(m.energy, 0, 100)
        if m.hp <= 0 then
            R.stop(m)
            return
        end
        local hp = m.hp <= m.max * 0.2
        local hot = m.heat >= 100
        if m.window > 0 and t >= m.window then
            m.retry = m.window + T.emergencyRetry
            m.window = 0
            clearHold(m)
        end
        local crossed = (hp and not m.low) or (hot and not m.hot)
        if not m.used and m.window == 0 and t >= m.retry and crossed then
            m.attempt = (m.attempt or 0) + 1
            m.window = t + T.emergencyWindow
        end
        m.low = hp
        m.hot = hot
        if hot and m.mode == "Normal" then
            m.mode = "Hot"
        end
    end
    function R.spend(m: any, t: number, cost: number, heat: number): boolean
        if m.energy < cost then
            return false
        end
        if cost > 0 then
            m.energy -= cost
            m.nextEnergy = t + 0.8
        end
        if heat > 0 then
            m.heat += heat
            m.nextCool = t + 1
        end
        R.check(m, t)
        return true
    end
    function R.tick(m: any, t: number, dt: number)
        R.check(m, t)
        if m.hp <= 0 then
            R.stop(m)
            return
        end
        if m.ask ~= "" and t > m.deadline then
            if m.ask == "Drive" then
                m.driveWait = t + 5
            elseif m.ask == "Burst" then
                R.sync(m, -5)
            end
            m.ask = ""
        end
        if t >= m.nextEnergy then
            m.energy += dt * (T.recharge + (C.alt(m.kit, 5) and 5 or 0))
        end
        if m.mode == "Critical" then
            if t >= m.untilAt then
                m.mode = "Lock"
                m.untilAt = t + T.lock
                m.startHeat = m.heat
            end
        elseif m.mode == "Lock" then
            m.heat = 40 + (m.startHeat - 40) * math.max(0, (m.untilAt - t) / T.lock)
            if t >= m.untilAt then
                m.mode = "Normal"
            end
        elseif m.mode == "Hot" then
            m.heat -= 20 * dt
            if m.heat <= 50 then
                m.mode = "Normal"
            end
        elseif m.mode == "Vent" then
            m.heat -= T.vent * dt / 1.5
            if t >= m.untilAt then
                m.mode = "Normal"
            end
        elseif t >= m.nextCool then
            m.heat -= dt * (T.cooling + (C.alt(m.kit, 5) and -2 or 0)) * (m.chest < 30 and 0.62 or 1)
        end
        R.check(m, t)
    end
    function R.emergency(m: any, t: number, id: number, seat: string, key: string, token: number?, dir: number?): string
        if m.hp <= 0 or m.used or m.window <= t or token ~= m.attempt then
            return "Hết cơ hội khẩn cấp"
        end
        if key == "Drop" then
            R.detach(m, id)
            return ""
        end
        if key == "Hold" then
            if seat == "Right" then
                if not m.releasePilot then m.releasePilot, m.rightAt = id, t + T.emergencyHold end
            elseif seat == "Left" or seat == "Solo" then
                if not m.stabilizer then m.stabilizer, m.stableAt = id, t + T.emergencyHold end
            else
                return "Sai ghế"
            end
            m.ask, m.deadline = "Emergency", m.window
            return ""
        end
        local left = m.stabilizer == id
        local right = m.releasePilot == id
        local ready = m.stableAt and t >= m.stableAt
        local soloReady = (left and ready) or (right and t >= m.rightAt)
        local paired = seat == "Right" and right and not left and ready
        R.detach(m, id)
        if seat == "Left" then return "Giữ cho tới khi ghế phải nhả" end
        if key ~= "Release" or not (paired or (seat == "Solo" and soloReady)) then
            return "Chưa ổn định • giữ lại"
        end
        if paired then
            if dir ~= -1 and dir ~= 1 then return "Chọn hướng trái hoặc phải" end
            m.target = if dir == -1 then 2 else 3
        end
        clearHold(m)
        m.used, m.window, m.od = true, 0, 0
        m.mode, m.untilAt = "Critical", t + T.critical
        m.energy = math.min(100, m.energy + 30)
        return "OK"
    end
    function R.request(m: any, t: number, id: number, key: string, solo: boolean, open: boolean): string
        if key ~= "Drive" and key ~= "Burst" then return "" end
        if m.mode ~= "Normal" then
            return "Lò đang bận"
        elseif key == "Drive" and (m.sync < 100 or t < m.driveWait or m.od > t) then
            return "Cần 100 Sync"
        elseif key == "Burst" and (not open or m.energy < 40) then
            return "Cần lõi mở và 40 pin"
        end
        if m.ask ~= "" and m.ask ~= key then
            return "Đang chờ đồng lái"
        end
        if not solo and (m.ask ~= key or m.deadline < t) then
            m.ask = key
            m.askedBy = id
            m.deadline = t + (if key == "Burst" then 2 else 3)
            return "Đã gửi tín hiệu"
        end
        if not solo and m.askedBy == id then
            return "Chờ ghế kia"
        end
        m.ask = ""
        if key == "Drive" then
            m.sync = 0
            m.od = t + T.overdrive
        else
            R.spend(m, t, 40, 30)
        end
        return "OK"
    end
    return R
end
