--!strict
-- Điều phối khoảnh khắc điện ảnh cục bộ (Mục 06.07 MASTER_PROMPT):
-- Xuất kích (Intro), Lần đầu phá giáp (FirstBreak), Kết liễu (Finish), Chiến thắng (Victory).
-- Luôn có thể bỏ qua tức thì và tự hủy ngay khi quái báo đòn để không bao giờ che dấu báo đòn.
local Cinematic = {}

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
    titleVi: string,
    titleEn: string,
    subVi: string,
    subEn: string,
}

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
        if not st.introDone and s.t < 1.2 and s.mode ~= 9 and not threat then
            st.introDone = true
            startScene(
                st,
                "Intro",
                2.8,
                "BẾN 07 • ĐÔNG HẢI",
                "DOCK 07 • DONG HAI",
                "Còi báo động vang lên — Quái vật xuất hiện qua màn mưa!",
                "Harbor sirens blaring — Hostile emerging through the storm!"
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
