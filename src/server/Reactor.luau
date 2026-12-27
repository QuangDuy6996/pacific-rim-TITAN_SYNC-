--!strict
-- All clocks are simulation seconds. A shared reactor belongs to a chassis, never a seat.
return function(C: any)
    local R: any = {}
    local T = C.tune
    function R.sync(m: any, n: number)
        m.sync = math.clamp(m.sync + n, 0, 100)
    end
    function R.stop(m: any)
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
            if m.ask == "Emergency" then
                m.ask = ""
                m.deadline = 0
            end
        end
        local crossed = (hp and not m.low) or (hot and not m.hot)
        if not m.used and m.window == 0 and t >= m.retry and crossed then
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
    function R.request(m: any, t: number, id: number, key: string, solo: boolean, open: boolean): string
        local emergency = key == "Emergency"
        if emergency then
            if m.used or m.window <= t then
                return "Chưa ở ngưỡng khẩn cấp"
            end
        elseif m.mode ~= "Normal" then
            return "Lò đang bận"
        elseif key == "Drive" and (m.sync < 100 or t < m.driveWait or m.od > t) then
            return "Cần 100 Sync"
        elseif key == "Burst" and (not open or m.energy < 40) then
            return "Cần lõi mở và 40 pin"
        end
        if m.ask ~= "" and m.ask ~= key and not emergency then
            return "Đang chờ đồng lái"
        end
        if not solo and (m.ask ~= key or m.deadline < t) then
            m.ask = key
            m.askedBy = id
            m.deadline = if emergency then m.window else t + (if key == "Burst" then 2 else 3)
            return "Đã gửi tín hiệu"
        end
        if not solo and m.askedBy == id then
            return "Chờ ghế kia"
        end
        m.ask = ""
        if emergency then
            m.used = true
            m.window = 0
            m.od = 0
            m.mode = "Critical"
            m.untilAt = t + T.critical
            m.energy = math.min(100, m.energy + 30)
        elseif key == "Drive" then
            m.sync = 0
            m.od = t + T.overdrive
        else
            R.spend(m, t, 40, 30)
        end
        return "OK"
    end
    return R
end
