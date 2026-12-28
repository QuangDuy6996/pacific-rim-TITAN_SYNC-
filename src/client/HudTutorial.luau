--!strict
-- Hướng dẫn tương tác 90 giây đầu trận theo tình huống thực tế và thiết bị, có thể bỏ qua.
local HudTutorial = {}

export type Progress = {
    epoch: number,
    skipped: boolean,
    moved: boolean,
    attacked: boolean,
    blocked: boolean,
    pinnedOrBroke: boolean,
    vented: boolean,
    rescued: boolean,
    startX: number?,
    startZ: number?,
}

export type StepView = {
    visible: boolean,
    phase: string,
    title: string,
    body: string,
    progressText: string,
    ratio: number,
    remaining: number,
    urgent: boolean,
}

function HudTutorial.new(): Progress
    return {
        epoch = -1,
        skipped = false,
        moved = false,
        attacked = false,
        blocked = false,
        pinnedOrBroke = false,
        vented = false,
        rescued = false,
        startX = nil,
        startZ = nil,
    }
end

function HudTutorial.resetForEpoch(p: Progress, epoch: number)
    if p.epoch == epoch then
        return
    end
    p.epoch = epoch
    p.moved = false
    p.attacked = false
    p.blocked = false
    p.pinnedOrBroke = false
    p.vented = false
    p.rescued = false
    p.startX = nil
    p.startZ = nil
end

function HudTutorial.skip(p: Progress)
    p.skipped = true
end

function HudTutorial.crush(en: boolean, seat: string, device: string, exposed: boolean?, struck: boolean?, keyFor: ((string) -> string)?): string
    local guard = if device == "touch" then (if en then "GUARD" else "ĐỠ") elseif device == "gamepad" then "LT" elseif keyFor then keyFor("Guard") else "Q"
    local gun = if device == "touch" then (if en then "GUN" else "PHÁO") elseif device == "gamepad" then "RB" elseif keyFor then keyFor("Gun") else "E"
    local shield = (if en then "Hold " else "Giữ ") .. guard
    if seat == "Left" then return shield end
    if struck then return if seat == "Right" then (if en then "Core hit" else "Đã trúng lõi") else shield end
    local fire = if exposed then (if en then "Fire " else "Bắn ") .. gun else (if en then "Wait for core" else "Chờ lõi")
    return if seat == "Right" then fire else fire .. " + " .. shield
end

function HudTutorial.evaluate(
    p: Progress,
    lang: string,
    device: string,
    d: any,
    watch: boolean,
    keyFor: ((string) -> string)?
): StepView
    local hidden: StepView = {
        visible = false,
        phase = "",
        title = "",
        body = "",
        progressText = "",
        ratio = 0,
        remaining = 0,
        urgent = false,
    }
    if p.skipped or watch or not d or not d.s then
        return hidden
    end
    local s = d.s
    if s.status ~= "Play" or s.mode == 9 or s.t >= 90 then
        return hidden
    end
    HudTutorial.resetForEpoch(p, d.epoch or 0)
    local m = s.mechs[d.index]
    local e = s.enemy
    local st = d.stat
    if not m or not e then
        return hidden
    end

    if not p.startX then
        p.startX, p.startZ = m.x, m.z
    elseif ((m.x - p.startX) ^ 2 + (m.z - (p.startZ or 0)) ^ 2) > 49 then
        p.moved = true
    end
    if st then
        if st.damage > 0 then
            p.attacked = true
        end
        if st.block > 0 then
            p.blocked = true
        end
        if st.breaks > 0 or st.combo > 0 then
            p.pinnedOrBroke = true
        end
    end
    if m.mode == "Vent" then
        p.vented = true
    end
    if s.saved > 0 then
        p.rescued = true
    end

    local isEn = lang == "en"
    local t = s.t
    local seat = d.seat
    local dist = math.sqrt((e.x - m.x) ^ 2 + (e.z - m.z) ^ 2)
    local threat = e.hp > 0 and (e.state == "Wind" or e.state == "Dive")
    local remaining = math.max(0, math.ceil(90 - t))

    local moveKey = if device == "touch"
        then (if isEn then "Left Joystick" else "Cần trái")
        elseif device == "gamepad" then "LS"
        else "WASD"
    local guardKey = if device == "touch"
        then (if isEn then "GUARD button" else "nút ĐỠ")
        elseif device == "gamepad" then "LT"
        elseif keyFor then keyFor("Guard") else "Q"
    local dashKey = if device == "touch"
        then (if isEn then "DASH" else "LƯỚT")
        elseif device == "gamepad" then "LB"
        elseif keyFor then keyFor("Dash") else "Shift"
    local gunKey = if device == "touch"
        then (if isEn then "CANNON" else "PHÁO")
        elseif device == "gamepad" then "RB"
        elseif keyFor then keyFor("Gun") else "E"
    local pinKey = if device == "touch"
        then (if isEn then "PIN / PULL" else "GHÌM / KÉO")
        elseif device == "gamepad" then "X"
        elseif keyFor then keyFor("Pin") else "F"
    local targetKey = if device == "touch"
        then (if isEn then "TARGET" else "ĐIỂM YẾU")
        elseif device == "gamepad" then "D-Pad →"
        elseif keyFor then keyFor("Target") else "B"
    local ventKey = if device == "touch"
        then (if isEn then "CMD → Vent" else "LỆNH → Tản nhiệt")
        elseif device == "gamepad" then "D-Pad ←"
        elseif keyFor then keyFor("Vent") else "X"
    local repairKey = if device == "touch"
        then (if isEn then "CMD → Repair" else "LỆNH → Sửa")
        elseif device == "gamepad" then "B"
        elseif keyFor then keyFor("Repair") else "H"

    local doneCount = (if p.moved then 1 else 0)
        + (if p.attacked then 1 else 0)
        + (if p.blocked then 1 else 0)
        + (if p.pinnedOrBroke then 1 else 0)

    local phase, title, body = "", "", ""
    local urgent = false

    -- Ưu tiên tình huống khẩn cấp theo thời gian thực (một gợi ý mỗi lúc)
    local convoy = s.convoy
    local convoyState = if convoy then convoy.state else nil
    if threat and e.attack == "Crush" then
        urgent = true
        phase = if isEn then "RIFT CRUSH" else "NGHIỀN"
        title = HudTutorial.crush(isEn, seat, device, e.exposed, e.struck, keyFor)
        body = if isEn then "Hit the exposed core and guard inside the ring, or dodge out." else "Bắn lõi khi mở và giữ khiên trong vòng, hoặc né ra ngoài."
    elseif m.counter > t and seat ~= "Left" then
        urgent = true
        phase = if isEn then "COUNTER WINDOW" else "CƠ HỘI PHẢN CÔNG"
        title = if isEn then "Strike back now!" else "Phản đòn ngay!"
        body = if isEn
            then string.format("Press %s to launch or %s to pierce armor.", pinKey, gunKey)
            else string.format("Nhấn %s để móc ngược hoặc %s để bắn xuyên giáp.", pinKey, gunKey)
    elseif threat and seat ~= "Right" then
        urgent = true
        local unblockable = e.attack == "Shock" or e.unblockable == true
        phase = if isEn then "INCOMING ATTACK" else "CẢNH BÁO ĐÒN ĐÁNH"
        title = if unblockable
            then (if isEn then "Unblockable — Dash!" else "Không thể đỡ — Lướt né!")
            else (if isEn then "Guard the charge!" else "Đỡ cú húc đúng nhịp!")
        body = if unblockable
            then string.format(
                if isEn then "Press %s to dash out of the red danger zone." else "Nhấn %s để lướt thoát khỏi vùng đỏ.",
                dashKey
            )
            else string.format(
                if isEn
                    then "Press %s right before impact to Parry and stun the kaiju."
                    else "Nhấn %s ngay trước khi chạm để Đỡ chuẩn (Parry) làm choáng quái.",
                guardKey
            )
    elseif convoyState == "Threat" or convoyState == "Come" then
        urgent = true
        phase = if isEn then "CONVOY ALERT" else "CẢNH BÁO ĐOÀN XE"
        if convoyState == "Come" then
            title = if isEn then "Intercept at convoy lane!" else "Chặn quái ở làn xe vàng!"
            body = if seat == "Right"
                then string.format(
                    if isEn
                        then "Hostile heading for convoy (▰). Pull with %s or hit weak points with %s."
                        else "Quái đang lao tới đoàn xe (▰). Dùng %s kéo lại hoặc bắn điểm yếu bằng %s.",
                    pinKey,
                    gunKey
                )
                else string.format(
                    if isEn
                        then "Follow %s to the yellow road (▰) before the kaiju blocks the convoy."
                        else "Dùng %s chạy ra làn đường xe vàng (▰) chặn trước khi quái cản đường.",
                    moveKey
                )
        else
            title = if isEn then "Clear the convoy or hit pylon!" else "Đẩy khỏi đoàn xe hoặc vào trụ neo!"
            body = if seat == "Right"
                then string.format(
                    if isEn
                        then "Pull with %s or fire %s to shove the foe clear of the convoy (+45 HP, +25 PWR)."
                        else "Dùng %s kéo hoặc %s bắn phụ trợ để đẩy quái khỏi đoàn xe (+45 HP, +25 PIN).",
                    pinKey,
                    gunKey
                )
                else (if isEn
                    then "Punch to knock the kaiju off the convoy (+45 HP, +25 PWR) or into a yellow pylon (+75 dmg)."
                    else "Đấm đẩy quái ra khỏi đoàn xe vàng (+45 HP, +25 PIN) hoặc dồn vào trụ neo (+75 sát thương).")
        end
    elseif m.heat >= 70 then
        urgent = true
        phase = if isEn then "THERMAL WARNING" else "CẢNH BÁO NHIỆT"
        title = if isEn then "Vent reactor heat" else "Xả nhiệt lò phản ứng"
        body = string.format(
            if isEn
                then "Heat is high (%d/100). Press %s to vent safely before hitting 100."
                else "Nhiệt đã lên %d/100. Nhấn %s để xả nhiệt chủ động, tránh khóa quá nhiệt ở 100.",
            math.ceil(m.heat),
            ventKey
        )
    elseif t < 15 then
        phase = if isEn then "01 / 03 • DEPLOYMENT" else "01 / 03 • XUẤT KÍCH"
        if seat == "Right" then
            title = if isEn then "Lock target & fire" else "Khóa mục tiêu & khai hỏa"
            body = string.format(
                if isEn
                    then "Press %s to fire cannon and %s to switch weak points (Chest/Leg/Tail)."
                    else "Nhấn %s bắn pháo tầm xa và %s đổi điểm ngắm (Ngực / Chân / Đuôi).",
                gunKey,
                targetKey
            )
        elseif seat == "Left" then
            title = if isEn then "Close in & anchor" else "Áp sát & giữ thế"
            body = if dist > 42
                then string.format(
                    if isEn
                        then "Use %s to close within 38 studs so melee strikes land."
                        else "Dùng %s áp sát dưới 38 studs để đánh cận chiến.",
                    moveKey
                )
                else string.format(
                    if isEn
                        then "In melee range! Strike and keep %s ready to guard."
                        else "Đã vào tầm cận chiến! Tung đòn và sẵn sàng %s để đỡ cú húc.",
                    guardKey
                )
        else
            title = if isEn then "Close in on the kaiju" else "Áp sát & khai hỏa"
            body = if dist > 42
                then string.format(
                    if isEn
                        then "Use %s to close within 38 studs, or fire %s at range."
                        else "Dùng %s áp sát dưới 38 studs để cận chiến, hoặc bắn %s từ xa.",
                    moveKey,
                    gunKey
                )
                else string.format(
                    if isEn
                        then "In melee range! Strike now and keep %s ready to guard."
                        else "Đã vào tầm cận chiến! Tung đòn và sẵn sàng %s để đỡ cú húc.",
                    guardKey
                )
        end
    elseif t < 45 then
        phase = if isEn then "02 / 03 • GUARD & BREAK" else "02 / 03 • ĐỠ & PHÁ GIÁP"
        if seat == "Right" then
            title = if isEn then "Target weak points & pull" else "Đánh điểm yếu & kéo quái"
            body = string.format(
                if isEn
                    then "Switch parts with %s, fire %s, or press %s when Left parries to launch."
                    else "Đổi mục tiêu bằng %s, bắn %s hoặc nhấn %s khi ghế Trái đỡ chuẩn để móc ngược.",
                targetKey,
                gunKey,
                pinKey
            )
        elseif not p.blocked then
            title = if isEn then "Time your Guard" else "Đọc đòn & đỡ chuẩn"
            body = string.format(
                if isEn
                    then "Watch the boss timer at top. Press %s under 0.45s to Parry."
                    else "Quan sát đồng hồ đòn ở trên. Nhấn %s khi còn dưới 0,45s để Parry.",
                guardKey
            )
        elseif seat == "Left" then
            title = if isEn then "Pin for Right seat" else "Ghìm mở góc phá giáp"
            body = string.format(
                if isEn
                    then "Press %s to Pin the kaiju so Right can shatter its armor (+12 Sync)."
                    else "Nhấn %s ghìm quái để ghế Phải phá giáp ngay (+12 Sync).",
                pinKey
            )
        else
            title = if isEn then "Break armor with combos" else "Phối hợp phá giáp"
            body = string.format(
                if isEn
                    then "Press %s to Pin, then punch to shatter armor and gain +12 Sync."
                    else "Nhấn %s để Ghìm rồi đấm ngay để phá giáp và cộng +12 Sync.",
                pinKey
            )
        end
    else
        phase = if isEn then "03 / 03 • TACTICAL HARBOR" else "03 / 03 • CHIẾN THUẬT CẢNG"
        -- Chỉ báo kết quả xác thực từ s.convoy.state của server (không suy diễn s.pins thay cho cứu đoàn xe)
        if convoyState == "Saved" then
            title = if isEn then "Convoy saved! (+45 HP, +25 PWR)" else "Đã cứu đoàn xe! (+45 HP, +25 PIN)"
            body = string.format(
                if isEn
                    then "Road clear. Follow ✚ on radar to rescue civilians and press %s to repair."
                    else "Đoàn xe an toàn. Theo dấu ✚ trên radar để cứu hộ và nhấn %s sửa máy.",
                repairKey
            )
        elseif convoyState == "Pin" then
            title = if isEn then "Pylon struck (+75 dmg)" else "Trụ neo trúng đích (+75 sát thương)"
            body = string.format(
                if isEn
                    then "Great hit! Watch remaining pylons, follow ✚ to rescue and press %s to repair."
                    else "Pha dồn trụ chuẩn! Theo dõi các trụ neo còn lại, ✚ cứu hộ và %s sửa máy.",
                repairKey
            )
        elseif convoyState == "Hit" then
            title = if isEn then "Convoy hit — hold the line" else "Đoàn xe trúng đòn — tiếp tục chiến đấu"
            body = string.format(
                if isEn
                    then "The match continues. Regroup, follow ✚ for rescues and press %s to repair."
                    else "Trận vẫn tiếp tục. Giữ đội hình, theo ✚ cứu hộ và nhấn %s để sửa máy.",
                repairKey
            )
        elseif seat == "Right" then
            title = if isEn then "Cover convoy & break parts" else "Yểm trợ đoàn xe & phá giáp"
            body = string.format(
                if isEn
                    then "Use %s to pull kaiju off the yellow convoy or into pylons (+75 dmg); %s to repair."
                    else "Dùng %s kéo quái khỏi đoàn xe vàng hoặc vào trụ neo (+75 sát thương); %s để sửa máy.",
                pinKey,
                repairKey
            )
        else
            title = if isEn then "Mooring pylons & convoy" else "Trụ neo & đoàn xe sơ tán"
            body = string.format(
                if isEn
                    then "Knock kaiju into yellow pylons (+75 dmg) or away from the convoy; follow ✚ and press %s to repair."
                    else "Đẩy quái va vào 4 trụ neo (+75 sát thương) hoặc tách khỏi đoàn xe vàng; theo ✚ cứu hộ, %s để sửa máy.",
                repairKey
            )
        end
    end

    local progressText = if isEn
        then string.format("CHECKLIST %d/4  •  %ds", doneCount, remaining)
        else string.format("TIẾN ĐỘ %d/4  •  %ds", doneCount, remaining)

    return {
        visible = true,
        phase = phase,
        title = title,
        body = body,
        progressText = progressText,
        ratio = math.clamp(t / 90, 0, 1),
        remaining = remaining,
        urgent = urgent,
    }
end

return HudTutorial
