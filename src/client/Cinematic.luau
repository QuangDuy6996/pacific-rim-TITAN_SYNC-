--!strict
-- Điều phối khoảnh khắc điện ảnh cục bộ (Mục 06.07 MASTER_PROMPT):
-- Xuất kích (Intro), Lần đầu phá giáp (FirstBreak), Kết liễu (Finish), Chiến thắng (Victory).
-- Luôn có thể bỏ qua tức thì và tự hủy ngay khi quái báo đòn để không bao giờ che dấu báo đòn.
local Cinematic = {}

-- The foe winds up for the first time 2.0 s into a match and that ends any shot, so the launch is over by then.
Cinematic.INTRO = 1.8
local FIRST_BLOW = 1.95

export type Kind = "None" | "Intro" | "FirstBreak" | "Finish" | "Victory"

export type State = {
    epoch: number,
    kind: Kind,
    elapsed: number,
    duration: number,
    introDone: boolean,
    breakDone: boolean,
    victoryDone: boolean,
    lastBreaks: number,
    lastAction: string,
    seen: boolean, -- false until the first frame of a match, which only sets the starting point
    titleVi: string,
    titleEn: string,
    subVi: string,
    subEn: string,
}

export type ShotName = "DarkHangar" | "ReactorIgnition" | "PilotSync" | "Release" | "Awakening" | "FirstStep" | "Deployment"

export type ShotInfo = {
    index: number,
    name: ShotName,
    localU: number,
    titleVi: string,
    titleEn: string,
    subVi: string,
    subEn: string,
}

local SHOTS: { { name: ShotName, w: number, tVi: string, tEn: string, sVi: string, sEn: string } } = {
    { name = "DarkHangar", w = 0.14, tVi = "BẾN 07 • NHÀ CHỨA", tEn = "DOCK 07 • HANGAR", sVi = "Áp suất thủy lực đạt chuẩn — Hơi nước xả khỏi giàn khóa", sEn = "Hydraulic pressure nominal — Steam venting from bay clamps" },
    { name = "ReactorIgnition", w = 0.15, tVi = "KHỞI ĐỘNG LÒ PHẢN ỨNG", tEn = "REACTOR IGNITION", sVi = "Lõi năng lượng kích hoạt — Tản nhiệt lưng mở khóa", sEn = "Core output climbing — Dorsal heat vents opening" },
    { name = "PilotSync", w = 0.14, tVi = "ĐỒNG BỘ PHI CÔNG", tEn = "PILOT NEURAL SYNC", sVi = "Buồng lái trực tuyến — Hệ thống điều khiển sẵn sàng", sEn = "Cockpit online — Control systems locked in" },
    { name = "Release", w = 0.15, tVi = "NHẢ KHÓA CƠ KHÍ", tEn = "CLAMP RELEASE", sVi = "Giàn đỡ vai và khóa chân mở hoàn toàn", sEn = "Shoulder gantries and ankle locks disengaged" },
    { name = "Awakening", w = 0.14, tVi = "KÍCH HOẠT ĐÈN PHA", tEn = "SYSTEMS AWAKENING", sVi = "Đèn pha xuyên màn mưa đêm — Khóa mục tiêu phía trước", sEn = "Headlights cutting the storm — Forward target acquired" },
    { name = "FirstStep", w = 0.14, tVi = "BƯỚC CHÂN XUẤT KÍCH", tEn = "FIRST STEP", sVi = "Rời bệ phóng Bến 07 — Giảm chấn chịu tải ổn định", sEn = "Stepping off Dock 07 pad — Shock absorbers loaded" },
    { name = "Deployment", w = 0.14, tVi = "TRIỂN KHAI CẢNG ĐÊM", tEn = "NIGHT HARBOR DEPLOY", sVi = "Cửa cảng mở — Bước vào tuyến phòng thủ Đông Hải", sEn = "Bay doors open — Entering Dong Hai defense line" },
}

-- Ánh xạ tiến trình u ∈ [0..1] sang đúng shot trong kịch bản 7-shot (bản đầy đủ 9.6s để dựng phim, trong trận dùng caption)
function Cinematic.shotAt(u: number): ShotInfo
    local clamped = math.clamp(u, 0, 0.9999)
    local acc = 0
    for i, item in ipairs(SHOTS) do
        local nextAcc = acc + item.w
        if clamped < nextAcc or i == #SHOTS then
            local loc = math.clamp((clamped - acc) / math.max(0.01, item.w), 0, 1)
            return {
                index = i,
                name = item.name,
                localU = loc,
                titleVi = item.tVi,
                titleEn = item.tEn,
                subVi = item.sVi,
                subEn = item.sEn,
            }
        end
        acc = nextAcc
    end
    local last = SHOTS[#SHOTS]
    return { index = #SHOTS, name = last.name, localU = 1, titleVi = last.tVi, titleEn = last.tEn, subVi = last.sVi, subEn = last.sEn }
end

-- The launch in a match is short: two captions, each on screen long enough to read. Halfway the locks are open.
function Cinematic.caption(u: number): (string, string, string, string)
    if u < 0.46 then
        return "BẾN 07 • NHẢ KHÓA", "DOCK 07 • CLAMP RELEASE", "Khóa chân và giàn vai đang mở", "Ankle jaws and shoulder arms opening"
    end
    return "XUẤT KÍCH • ĐÔNG HẢI", "LAUNCH • DONG HAI", "Quái vật đang tiến qua màn mưa", "Hostile coming through the storm"
end

function Cinematic.shotCount(): number
    return #SHOTS
end

function Cinematic.new(): State
    return {
        epoch = -1,
        kind = "None",
        elapsed = 0,
        duration = 0,
        introDone = false,
        breakDone = false,
        victoryDone = false,
        lastBreaks = 0,
        lastAction = "",
        seen = false,
        titleVi = "",
        titleEn = "",
        subVi = "",
        subEn = "",
    }
end

function Cinematic.reset(st: State, epoch: number)
    st.epoch = epoch
    st.kind = "None"
    st.elapsed = 0
    st.duration = 0
    st.introDone = false
    st.breakDone = false
    st.victoryDone = false
    st.lastBreaks = 0
    st.lastAction = ""
    st.seen = false
    st.titleVi = ""
    st.titleEn = ""
    st.subVi = ""
    st.subEn = ""
end

function Cinematic.skip(st: State)
    st.kind = "None"
    st.elapsed = 0
    st.duration = 0
end

local function startScene(st: State, kind: Kind, dur: number, tVi: string, tEn: string, sVi: string, sEn: string)
    st.kind = kind
    st.elapsed = 0
    st.duration = dur
    st.titleVi = tVi
    st.titleEn = tEn
    st.subVi = sVi
    st.subEn = sEn
end

-- Cập nhật máy trạng thái điện ảnh mỗi khung hình, trả về trạng thái active hiện tại.
function Cinematic.step(
    st: State,
    dt: number,
    epoch: number,
    s: any?,
    m: any?,
    e: any?,
    watch: boolean
): (Kind, number)
    if watch or not s or not m or not e then
        if st.kind ~= "None" then
            Cinematic.skip(st)
        end
        return "None", 0
    end

    if st.epoch ~= epoch then
        Cinematic.reset(st, epoch)
    end
    if not st.seen then
        -- Vào lại giữa trận: giáp đã vỡ, đòn kết liễu đang tung và trận đã thắng từ trước không phải khoảnh khắc mới
        st.seen = true
        st.lastBreaks = s.breaks or 0
        st.lastAction = m.action or ""
        st.victoryDone = s.status == "Win"
    end

    -- Quy tắc an toàn tuyệt đối: hủy ngay nếu quái sắp tung đòn (Wind/Dive) hoặc đang bỏ phiếu / khẩn cấp
    local threat = e.hp > 0 and (e.state == "Wind" or e.state == "Dive")
    local urgentUi = (s.voting or 0) > s.t or (m.window or 0) > s.t
    if s.status == "Play" and (threat or urgentUi) then
        st.introDone = true
        st.lastAction = m.action or ""
        st.lastBreaks = s.breaks or 0
        Cinematic.skip(st)
        return "None", 0
    elseif s.status == "Loss" then
        Cinematic.skip(st)
    end

    -- Kích hoạt các khoảnh khắc điện ảnh (mỗi loại tối đa 1 lần hợp lệ)
    if s.status == "Win" and not st.victoryDone then
        st.victoryDone = true
        startScene(
            st,
            "Victory",
            2.4,
            "CẢNG ĐÔNG HẢI AN TOÀN",
            "DONG HAI HARBOR SECURED",
            "Khe nứt đã bị đẩy lùi • Tất cả đơn vị giữ vững đội hình",
            "Rift repelled • All units hold formation"
        )
    elseif s.status == "Play" then
        local room = math.min(Cinematic.INTRO, FIRST_BLOW - s.t)
        if not st.introDone and s.t < 1.2 and room < 0.9 then
            st.introDone = true -- joined too late for a whole shot
        elseif not st.introDone and s.t < 1.2 and s.mode ~= 9 and not threat then
            st.introDone = true
            startScene(
                st,
                "Intro",
                room,
                Cinematic.caption(0)
            )
        elseif not st.breakDone and (s.breaks or 0) > st.lastBreaks and not threat and not urgentUi then
            st.breakDone = true
            startScene(
                st,
                "FirstBreak",
                1.05,
                "GIÁP QUÁI VỠ NÁT",
                "ARMOR SHATTERED",
                "Điểm yếu đã lộ — Dồn hỏa lực ngay!",
                "Weak point exposed — Focus fire now!"
            )
        elseif m.action == "Finish" and st.lastAction ~= "Finish" and not threat then
            startScene(
                st,
                "Finish",
                1.25,
                "KẾT LIỄU MỤC TIÊU",
                "EXECUTION STRIKE",
                "Đẩy tối đa công suất lò phản ứng",
                "Maximum reactor output engaged"
            )
        end
    end

    st.lastBreaks = s.breaks or 0
    st.lastAction = m.action or ""

    if st.kind == "None" then
        return "None", 0
    end

    st.elapsed += math.max(0, dt)
    if st.elapsed >= st.duration then
        Cinematic.skip(st)
        return "None", 0
    end

    return st.kind, math.clamp(st.elapsed / math.max(0.05, st.duration), 0, 1)
end

return Cinematic
