--!strict
-- The order of a repair, told by the server's clock. Pure: jobs and seconds in, what happens now out. HangarLive draws it.
-- Six steps for each job: the platform goes there, somebody looks, the hull is opened, the work, the hull is closed, the test.
local P = {}
P.steps = { { "Approach", 0.17 }, { "Inspect", 0.27 }, { "Open", 0.41 }, { "Work", 0.74 }, { "Close", 0.87 }, { "Test", 1.0 } } :: { { any } }
-- What each kind of work needs. tool: what the machine arm does; crew: who comes; crane: a plate or a part hangs on the hook; act: what the people do while it is worked on
P.work = {
    ChestArmor = { title = "GIÁP NGỰC", tool = "Weld", crew = { "Welder", "Hydraulic" }, act = { "Weld", "Wrench" }, open = "Chest", steps = { "Hạ sàn treo trước ngực", "Đo vết lõm", "Mở vỏ giáp", "Nắn khung và hàn", "Siết bu lông", "Gõ thử khóa giáp" } },
    Shoulder = { title = "GIÁP VAI", tool = "Weld", crew = { "Welder", "Hydraulic" }, act = { "Weld", "Wrench" }, open = "Plate", steps = { "Đưa sàn tới vai", "Kiểm tra khớp vai", "Nhả chốt tấm vai", "Hàn gân và thay chốt", "Hạ tấm vai, khóa lại", "Xoay thử vai" } },
    Arm = { title = "CÁNH TAY", tool = "Weld", crew = { "Hydraulic", "Electric" }, act = { "Wrench", "Wrench" }, open = "Panels", steps = { "Đưa sàn tới cánh tay", "Đo áp suất ống", "Mở nắp cẳng tay", "Thay pít tông và cáp", "Đóng nắp cẳng tay", "Thử từng ngón" } },
    Leg = { title = "CHÂN", tool = "Weld", crew = { "Hydraulic", "Welder" }, act = { "Kneel", "Weld" }, open = "None", floor = true, steps = { "Chống đỡ thân máy", "Đo độ rơ khớp", "Tháo vòng chắn", "Thay ống thủy lực", "Bơm dầu, siết vòng", "Dồn thử trọng lượng" } },
    Reactor = { title = "LÒ PHẢN ỨNG", tool = "Cut", crew = { "Reactor", "Reactor" }, act = { "Lever", "Tablet" }, open = "Vent", steps = { "Hạ sàn cách nhiệt", "Đo nhiệt và rò rỉ", "Xả hơi, giảm công suất", "Nối ống làm mát, cân lõi", "Khóa vòng lõi", "Nâng công suất thử" } },
    Cooling = { title = "LÀM MÁT", tool = "Weld", crew = { "Reactor", "Hydraulic" }, act = { "Lever", "Wrench" }, open = "Vent", steps = { "Đưa sàn ra sau lưng", "Tìm chỗ rò", "Xả áp", "Vá ống, thay phin", "Nối ống bơm", "Chạy thử dòng lạnh" } },
    Weapon = { title = "VŨ KHÍ", tool = "Grind", crew = { "Electric", "Welder" }, act = { "Wrench", "Grind" }, open = "Weapon", steps = { "Đưa sàn tới bệ vũ khí", "Quét nòng và ray", "Bung cơ cấu", "Mài nòng, căn đốt kiếm", "Thu cơ cấu", "Thử nạp không tải" } },
    Head = { title = "ĐẦU / KÍNH", tool = "Weld", crew = { "Electric", "Lead" }, act = { "Wrench", "Tablet" }, open = "Visor", steps = { "Nâng sàn lên cổ", "Đọc cảm biến", "Ngắt kính", "Thay cảm biến, dán kính", "Khóa viền kính", "Quét thử hai bên" } },
    Limb = { title = "THAY CẢ CÁNH TAY", tool = "Weld", crew = { "Hydraulic", "Welder" }, act = { "Wrench", "Weld" }, open = "None", steps = { "Cẩu tay mới từ kho", "Làm sạch khớp gãy", "Đưa tay vào ổ vai", "Siết chốt, nối ống và cáp", "Nhả móc cẩu", "Thử nắm tay" } },
    Blade = { title = "KIẾM ĐỐT", tool = "Grind", crew = { "Electric", "Welder" }, act = { "Wrench", "Grind" }, open = "Blade", steps = { "Đưa sàn tới cẳng tay", "Đếm đốt gãy", "Bung từng đốt kiếm", "Thay đốt, mài lưỡi", "Thu kiếm", "Căng cáp, thử khóa" } },
    Plasma = { title = "MÔ-ĐUN PLASMA", tool = "Weld", crew = { "Electric", "Reactor" }, act = { "Wrench", "Tablet" }, open = "Plasma", steps = { "Đưa sàn tới cẳng tay", "Đo cuộn từ", "Mở nòng plasma", "Thay cuộn, nối ống lạnh", "Khép nòng", "Nạp thử một nhịp" } },
    MissingPart = { title = "THAY TẤM GIÁP", tool = "Weld", crew = { "Welder", "Crane" }, act = { "Weld", "Signal" }, open = "None", crane = true, steps = { "Cẩu tấm mới từ kho", "Dọn mép gãy", "Đưa tấm vào vị trí", "Hàn chân đế", "Bắt khóa từ", "Giật thử tấm" } },
    Light = { title = "XÂY XÁT", tool = "Wipe", crew = { "Loader", "Lead" }, act = { "Wipe", "Tablet" }, open = "None", steps = { "Đưa sàn tới vết xước", "Soi bề mặt", "Rửa bụi", "Mài phẳng, sơn dặm", "Lau khô", "Nghiệm thu" } },
} :: { [string]: any }

local function smooth(x: number): number
    x = math.clamp(x, 0, 1)
    return x * x * (3 - 2 * x)
end
-- Where a job stands. u: 0..1 of its own time.
function P.step(u: number): (string, number, number)
    local from = 0
    for i, s in P.steps do
        if u < s[2] or i == #P.steps then
            return s[1], math.clamp((u - from) / (s[2] - from), 0, 1), i
        end
        from = s[2]
    end
    return "Test", 1, 6
end
-- The procedure of a job. A weapon is opened as what it is: the caster if this arm has one, else the blade, else what the machine carries there.
function P.of(job: any, has: ((string) -> boolean)?): any
    if job.Work == "Weapon" and has then
        if job.Part == "WeaponRight" and has("Plasma") then return P.work.Plasma end
        if has("Blade") then return P.work.Blade end
        if has("Plasma") then return P.work.Plasma end
    end
    return P.work[job.Work] or P.work.Light
end
-- How much of the wound is mended: it begins when the hull is open and is over before the test.
function P.heal(u: number): number
    return smooth((u - 0.38) / 0.46)
end
-- bay: { at, long }, snap: the server's report. t: seconds since the crew began.
-- Returns { done, current = job, index, u, step, k, stepIndex, heal = { [part] = 0..1 }, left }
function P.at(snap: any, t: number): any
    local need = snap.RepairRequirements
    local out: any = { heal = {}, done = t >= need.Seconds, left = math.max(0, need.Seconds - t), total = need.Seconds }
    for i, j in need.Jobs do
        local long = math.max(0.5, j.Seconds)
        local u = math.clamp((t - j.Start) / long, 0, 1)
        if out.done then u = 1 end
        out.heal[j.Part] = P.heal(u)
        if not j.Aside and not out.done and t >= j.Start and t < j.Start + long and not out.current then
            out.current, out.index, out.u = j, i, u
            out.step, out.k, out.stepIndex = P.step(u)
        end
    end
    if t < 0 then
        out.heal = {}
    end
    return out
end
-- Does the machine have to be brought in and held up? Badly hurt, or a leg that does not carry any more.
function P.held(snap: any): boolean
    for _, part in { "LeftLeg", "RightLeg", "LeftKnee", "RightKnee", "LeftFoot", "RightFoot" } do
        local d = snap.PartDamage[part]
        if d and d.Integrity / math.max(1, d.MaximumIntegrity) <= 0.2 then return true end
    end
    return snap.Overall < 72 or #snap.MissingParts > 0
end
-- Condition of a part during the repair, 0..1.
function P.health(snap: any, part: string, heal: number): number
    local d = snap.PartDamage[part]
    local was = if d then d.Integrity / math.max(1, d.MaximumIntegrity) else 1
    return was + (1 - was) * heal
end
return P
