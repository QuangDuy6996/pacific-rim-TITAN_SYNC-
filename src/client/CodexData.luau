--!strict
-- Dữ liệu Codex (lịch sử Bến 07 + hồ sơ 3 quái vật mở dần theo tiến trình) và cố vấn Loadout chiến thuật.
local CodexData = {}

export type Entry = {
    id: string,
    unlockCodex: number, -- 0: luôn mở, 1..3: mở theo số lượng codex đã ghi nhận
    code: string,
    titleVi: string,
    titleEn: string,
    threatVi: string,
    threatEn: string,
    summaryVi: string,
    summaryEn: string,
    weaknessVi: string,
    weaknessEn: string,
    counterVi: string,
    counterEn: string,
}

local ENTRIES: { Entry } = {
    {
        id = "dock07",
        unlockCodex = 0,
        code = "LOG-00 // BẾN 07",
        titleVi = "CẢNG ĐÔNG HẢI • TRẠM 07",
        titleEn = "DONG HAI HARBOR • DOCK 07",
        threatVi = "KHU VỰC TRỌNG YẾU • LÕI ĐIỆN CẢNG",
        threatEn = "CRITICAL ZONE • HARBOR POWER CORE",
        summaryVi = "Tuyến đê biển cuối cùng bảo vệ hành lang sơ tán khi khe nứt ngoài khơi mở rộng. Bốn trụ neo thép chịu lực và trạm bơm ngập là điểm tựa chiến thuật của đội Vanguard.",
        summaryEn = "The final seawall protecting the evacuation corridor as the offshore rift widens. Four mooring pylons and the flood pump station anchor the Vanguard defense.",
        weaknessVi = "Đợt 3 chỉ đủ điện cho 1 công trình: Trạm Bơm giữ đường khô + vùng hồi máu; Pháo Ray phá giáp Leviathan nhưng làm ngập hai mép cảng.",
        weaknessEn = "Wave 3 powers only one structure: Pump keeps dry ground + repair zone; Rail Cannon breaks Leviathan armor but floods both harbor flanks.",
        counterVi = "Đẩy quái va vào 4 trụ neo gây +75 sát thương & làm choáng. Đừng để quái áp sát lõi cảng ở phía Nam (Z = +144).",
        counterEn = "Knock kaiju into the 4 mooring pylons for +75 damage and stun. Keep hostiles away from the southern Harbor Core (Z = +144).",
    },
    {
        id = "razorback",
        unlockCodex = 1,
        code = "KAIJU-01 // CẤP II",
        titleVi = "RAZORBACK • THÚ HÚC BỐN CHÂN",
        titleEn = "RAZORBACK • QUADRUPE CHARGER",
        threatVi = "TỐC ĐỘ CAO • HÚC TRỰC DIỆN & SÓNG XUNG KÍCH",
        threatEn = "HIGH SPEED • LINEAR CHARGE & SHOCKWAVE",
        summaryVi = "Quái vật bốn chân bọc giáp lưng dày, chuyên lao thẳng phá vỡ đội hình và xe sơ tán. Dễ bị trượt đà nếu bị né hoặc chặn đúng nhịp.",
        summaryEn = "Armored quadruped built to smash convoys with straight-line charges. Vulnerable to staggering when parried or sidestepped.",
        weaknessVi = "• NGỰC (130 giáp): Vỡ giáp mở lõi 7s.\n• CHÂN (110 giáp): Phá chân giảm 48% tốc độ lao.\n• ĐUÔI (105 giáp): Giảm thăng bằng.",
        weaknessEn = "• CHEST (130 armor): Breaking exposes core for 7s.\n• LEG (110 armor): Shattering cuts rush speed by 48%.\n• TAIL (105 armor): Disrupts balance.",
        counterVi = "Chờ vòng báo vàng khép dưới 0,45s rồi nhấn ĐỠ để Parry → nối ngay F Kéo ngược (Counter Launch) hoặc E Pháo phá giáp. Khi nó đổi sang SHOCK (tím), bắt buộc LƯỚT né!",
        counterEn = "Guard under 0.45s to Parry → chain F Pull (Counter Launch) or E Cannon. When it shifts to purple SHOCK after repeated guards, you must Dash!",
    },
    {
        id = "venomjaw",
        unlockCodex = 2,
        code = "KAIJU-02 // CẤP III",
        titleVi = "VENOMJAW • PHUN AXIT TẦM XA",
        titleEn = "VENOMJAW • ACID SPITTER",
        threatVi = "KIỂM SOÁT VÙNG • BỂ AXIT ĂN MÒN 5 GIÂY",
        threatEn = "AREA DENIAL • 5s CORROSIVE ACID POOL",
        summaryVi = "Giữ khoảng cách trung bình và phun axit phủ rộng mặt cầu cảng, ép robot phải di chuyển liên tục và bào mòn độ bền chân nếu đứng lì.",
        summaryEn = "Maintains mid-range pressure and blankets the dock with corrosive pools that melt armor if pilots stay stationary.",
        weaknessVi = "• NGỰC: Phá giáp ngực ngắt nhịp phun và lộ lõi.\n• CHÂN: Phá chân dễ áp sát bằng Lướt.\n• Túi độc phát sáng xanh lục rõ khi lấy đà.",
        weaknessEn = "• CHEST: Breaking exposes core and disrupts stance.\n• LEG: Slows kiting.\n• Acid sacs glow bright green during wind-up.",
        counterVi = "Luôn giữ ít nhất 20 PIN để LƯỚT thoát vùng axit ngay. Dùng Ghế Phải / Pháo E áp chế từ xa hoặc F Kéo kéo nó ra khỏi vùng axit để cận chiến.",
        counterEn = "Keep 20+ Power reserved to Dash out of acid immediately. Suppress with Cannon or use F Pull to drag it clear of hazards.",
    },
    {
        id = "leviathan",
        unlockCodex = 3,
        code = "KAIJU-03 // BOSS CẤP V",
        titleVi = "LEVIATHAN • THỦY QUÁI BA PHA",
        titleEn = "LEVIATHAN • THREE-PHASE APEX",
        threatVi = "BA PHA (100% / 70% / 35%) • LẶN, QUÉT ĐUÔI & KHE NỨT NGHIỀN",
        threatEn = "THREE PHASES (100% / 70% / 35%) • DIVE, TAIL SWEEP & RIFT CRUSH",
        summaryVi = "Siêu quái vật đầu đàn tại Khe Nứt Đông Hải. Tái tạo giáp khi sang Pha 02 (70% HP) và Pha 03 (35% HP), gọi viện binh đe dọa lõi cảng và lặn miễn thương tạm thời.",
        summaryEn = "Apex threat emerging from the Dong Hai Rift. Regenerates armor plates at 70% and 35% HP, summons flank adds, and dives underwater.",
        weaknessVi = "• PHA 01: Phá ĐUÔI để khóa đòn quét 54 studs.\n• PHA 02 (≤70%): Tránh vòng sóng khi lặn/trồi. Đòn Nghiền: một tay giữ khiên trong vòng đỏ, một tay bắn lõi vừa lộ.\n• PHA 03 (≤35%): Lộ lõi sau mỗi đợt công kích — xả Reactor Burst [J]!",
        weaknessEn = "• PHASE 01: Break TAIL to curb 54-stud sweeps.\n• PHASE 02 (≤70%): Evade Dive splash ring. Rift Crush: one arm shields inside the red ring, the other shoots the exposed core.\n• PHASE 03 (≤35%): Core opens after attacks — fire Reactor Burst [J]!",
        counterVi = "Nếu chọn Pháo Ray ở Đợt 3, nhấn [Y] để thổi bay giáp ngay. Diệt viện binh nhanh bằng Pháo E trong tầm 110 studs. Giữ Emergency [G] cho Pha 03.",
        counterEn = "If Rail Cannon was powered in Wave 3, press [Y] to shatter armor. Clear adds quickly with Cannon within 110 studs. Save Emergency [G] for Phase 03.",
    },
}

function CodexData.entries(): { Entry }
    return ENTRIES
end

function CodexData.count(): number
    return #ENTRIES
end

function CodexData.isUnlocked(entry: Entry, codexLevel: number): boolean
    return codexLevel >= entry.unlockCodex
end

-- Cố vấn Loadout chiến thuật theo Nhiệm vụ & Khung máy (Mục 06.03 MASTER_PROMPT)
function CodexData.recommendLoadout(contract: number, frameId: number, lang: string): string
    local en = lang == "en"
    if contract == 1 then
        if frameId == 2 or frameId == 5 then
            return if en
                then "Loadout Tip (Leviathan): Piercing Gun + Thruster + Cold Core to kite Dive & Acid."
                else "Gợi ý Cảng Đêm: Pháo Xuyên + Lướt + Lò Lạnh để giữ nhịp né Leviathan & axit."
        end
        return if en
            then "Loadout Tip (Leviathan): Shield + Piercing Gun + Cold Core for sustained 3-phase break."
            else "Gợi ý Leviathan: Khiên + Pháo Xuyên + Lò Lạnh để trụ vững và phá giáp 3 pha."
    elseif contract == 7 then
        return if en
            then "Loadout Tip (Hunt): Grapple + Piercing Gun + Radar to shatter 3 armor plates fast."
            else "Gợi ý Hunt: Móc + Pháo Xuyên + Radar (+8% sát thương) để phá đủ 3 mảng giáp nhanh."
    elseif contract == 3 or contract == 8 then
        return if en
            then "Loadout Tip (Core Guard): Shockwave + Anchor + Repair Kit to hold ground near the Core."
            else "Gợi ý Bảo vệ Lõi: Chấn động + Neo + Bộ Sửa để ghìm quái xa khu vực Lõi cảng."
    elseif contract == 4 or contract == 5 then
        return if en
            then "Loadout Tip (Mobile Ops): Thruster + Radar + Repair Kit for rapid rescue & escort."
            else "Gợi ý Cơ động: Lướt + Radar + Bộ Sửa để theo sát đoàn xe và cứu hộ kịp thời."
    elseif contract == 6 then
        return if en
            then "Loadout Tip (Survival): Shield + Cold Core + Repair Kit to endure 330s safely."
            else "Gợi ý Sinh tồn 330s: Khiên + Lò Lạnh + Bộ Sửa để quản nhiệt và trụ lâu dài."
    elseif contract == 9 then
        return if en
            then "Training Tip: Try Counter Shield + Cold Core; press T to toggle 0.5x slow-motion."
            else "Gợi ý Phòng tập: Thử Khiên Phản lực + nhấn T để giảm tốc 0,5× luyện nhịp Parry."
    end
    return if en
        then "Loadout Tip (Elimination): Scatter Gun + Power Core for high DPS before timer ends."
        else "Gợi ý Elimination: Pháo Tản xạ + Lò Pin để tối đa hóa sát thương trước khi hết giờ."
end

return CodexData
