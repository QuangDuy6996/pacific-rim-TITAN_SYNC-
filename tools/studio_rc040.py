"""Studio fixture for the 0.4.0 release candidate. Writes build/RC040QA.rbxlx, a copy that must never be published.

python -X utf8 tools/studio_rc040.py      after tools/build.py. Needs luau-compile and lune.
Open the file in Studio, press Play, touch nothing for about 110 seconds. The chassis is driven through nine scenes, first
in Cinema, then in Lite. The label on top says what to look at. The Output window gets TS_RC_ lines: frame times of
the real engine per scene, one line per check, TS_RC_RESULT at the end.
The same scripts are first run over the stand-in engine of the tests, so a broken fixture is never written.
"""
from pathlib import Path
import shutil, subprocess, sys, tempfile
import xml.etree.ElementTree as ET

root = Path(__file__).resolve().parents[1]
tree = ET.parse(root/'build/TitanSync.rbxlx')
scripts = {i.find("Properties/*[@name='Name']").text: i.find("Properties/*[@name='Source']")
           for i in tree.iter('Item') if i.get('class') in ('Script', 'LocalScript')}
host, play = scripts['Host'], scripts['Play']

def once(element, old, new):
    assert element.text.count(old) == 1, 'patch point moved: '+old
    element.text = element.text.replace(old, new)

# Server: sets the stage at fixed match times. The client below knows the same times.
once(host, '        B.step(match, dt)\n', '''        do
            local s, m, e = match, match.mechs[1], match.enemy
            local function cue(n, when, run)
                if (s.qa or 0) == n and s.t >= when then
                    s.qa = n + 1
                    run()
                end
            end
            local function place(x, z, ex, ez)
                m.x, m.z, m.vx, m.vz, e.x, e.z = x, z, 0, 0, ex, ez
            end
            cue(0, 0, function()
                s.nextCrisis, s.convoy.state, e.stun = 1e9, "Idle", 1e9
            end)
            cue(1, 4, function()
                place(-45, 60, 0, -90)
            end)
            cue(2, 16.5, function()
                place(0, 0, 0, -22)
                e.max, e.hp = 9000, 9000
            end)
            cue(3, 20.6, function()
                place(0, 20, 0, -16)
                e.stun, e.immune, e.ready, e.retreated, m.cover = 0, 0, s.t + 1.2, true, true
            end)
            cue(4, 28, function()
                m.hp, e.stun, s.flood = m.max, 1e9, true
                place(88, 0, 88, -90)
            end)
            cue(5, 32, function()
                s.flood = false
                place(0, 40, 0, -60)
            end)
            cue(6, 35, function()
                m.heat, m.energy, m.used, m.hot, m.retry = 100, 30, false, false, 0
            end)
            cue(7, 40.5, function()
                m.hp = 0
            end)
            cue(8, 45, function()
                s.loss = s.t
            end)
        end
        B.step(match, dt)
''')
host.text = 'assert(game.PlaceId == 0 and game:GetService("RunService"):IsStudio(), "QA copy, Studio only")\n' + host.text

# Client: presses what a pilot would press.
once(play, '''local function key(k: Enum.KeyCode): number
    return if UIS:IsKeyDown(k) then 1 else 0
''', '''local qaKeys: any = {}
local function key(k: Enum.KeyCode): number
    return if UIS:IsKeyDown(k) or qaKeys[k] then 1 else 0
''')
play.text += '''
task.spawn(function()
    assert(game.PlaceId == 0 and Run:IsStudio(), "QA copy, Studio only")
    local failed, errors, dts = {}, 0, {}
    game:GetService("LogService").MessageOut:Connect(function(text, kind)
        if kind == Enum.MessageType.MessageError and string.find(text, "Bridge") then
            errors += 1
        end
    end)
    Run.RenderStepped:Connect(function(dt)
        table.insert(dts, dt)
    end)
    local gui = Instance.new("ScreenGui")
    gui.Name, gui.DisplayOrder = "TS_RC", 100
    gui.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
    local label = Instance.new("TextLabel")
    label.Size, label.Position = UDim2.fromScale(0.7, 0.045), UDim2.fromScale(0.15, 0.005)
    label.BackgroundColor3, label.BackgroundTransparency = Color3.new(0, 0, 0), 0.35
    label.TextColor3, label.TextScaled = Color3.new(1, 1, 1), true
    label.Parent = gui

    local tour = ""
    local function check(name, ok, detail)
        print("TS_RC_" .. (if ok then "OK" else "BAD"), tour, name, detail or "")
        if not ok then
            table.insert(failed, tour .. " " .. name)
        end
    end
    local function mech()
        return latest.s.mechs[latest.index]
    end
    -- Runs until the match reaches a time, then reports how long the engine took per frame.
    local function scene(name, till, note, each)
        label.Text = "TS_RC " .. tour .. " • " .. note
        table.clear(dts)
        while latest.s and latest.s.status == "Play" and latest.s.t < till do
            if each then
                each(latest.s.t)
            end
            task.wait()
        end
        local sum, n = 0, #dts
        for _, dt in dts do
            sum += dt
        end
        table.sort(dts)
        if n > 0 then
            print(("TS_RC_FRAME %s %s: %d frames, average %.1f ms, 95%% under %.1f ms, worst %.1f ms"):format(
                tour, name, n, sum / n * 1000, dts[math.ceil(n * 0.95)] * 1000, dts[n] * 1000))
        end
    end
    local function lamps()
        local n = 0
        for _, x in team[latest.index].root:GetDescendants() do
            if (x:IsA("SpotLight") or x:IsA("PointLight")) and x.Enabled then
                n += 1
            end
        end
        return n
    end
    local function water()
        local n = 0
        for _, p in workspace:FindFirstChild("WaterInteractionPool"):GetChildren() do
            if p.Transparency < 1 and p.CFrame.Y > -50 then
                n += 1
            end
        end
        return n
    end
    local function press(list, from, t)
        -- list: key, seconds, key, seconds
        for _, k in { "W", "A", "S", "D" } do
            qaKeys[Enum.KeyCode[k]] = nil
        end
        for i = 1, #list, 2 do
            if t >= from and t < from + list[i + 1] then
                qaKeys[Enum.KeyCode[list[i]]] = true
            end
            from += list[i + 1]
        end
    end

    local function run(name, lite)
        tour = name
        if state.lite ~= lite then
            act("Lite")
        end
        while not (latest.s and latest.s.status == "Play" and latest.s.t < 2) do
            task.wait()
        end
        local film, over = false, 0
        scene("launch", 4.2, "Nhả khóa bến: đủ hai chân và quái trong khung, khóa dạt ra", function(t)
            film = film or cin.kind == "Intro"
            if cin.kind == "Intro" then
                over = t
            end
        end)
        check("launch", film and over < 2, ("film ends at %.2f s, first blow is announced at 2.00 s"):format(over))
        if not lite then
            check("lamps lit", lamps() > 0, lamps())
        end
        local x0 = team[latest.index].x
        local far = 0
        scene("sideways", 10.4, "Đi ngang: bàn chân đứng yên khi chạm đất, tay vung ngược chân", function(t)
            press({ "D", 3, "A", 3 }, 4.4, t)
            far = math.max(far, math.abs(team[latest.index].x - x0))
        end)
        check("sideways", far > 60, ("%.0f studs"):format(far))
        scene("ahead", 16.4, "Tiến rồi lùi: hông xoay theo hướng đi, thân vẫn nhìn quái", function(t)
            press({ "W", 3, "S", 2.8 }, 10.5, t)
        end)
        press({}, 0, 0)
        local hp, right, left = nil, false, false
        scene("strikes", 20.5, "Đấm phải, thu tay, đấm trái: tay về vị trí nghỉ", function(t)
            hp = if t < 16.9 then latest.s.enemy.hp else hp
            if t >= 17 and not right then
                right = true
                act("Right")
            elseif t >= 18.6 and not left then
                left = true
                act("Left")
            end
        end)
        check("strikes", hp and latest.s.enemy.hp < hp - 20, ("%s to %s"):format(tostring(hp), tostring(latest.s.enemy.hp)))
        while not state.cockpit do
            act("Cockpit")
        end
        local answered, asked, parry, inside = 0, 0, 0, 1e9
        scene("cockpit", 27.9, "Buồng lái: thấy trọn vòng báo đòn, khung và chùm đèn không che thân quái", function(t)
            local e, m, me = latest.s.enemy, mech(), team[latest.index]
            if t > 21.5 then
                inside = math.min(inside, (cam.CFrame.Position - V(me.x, 14, me.z)).Magnitude)
            end
            if e.state == "Wind" and not e.unblockable and e.untilAt ~= answered and e.untilAt - timeline.t < 0.22 then
                answered = e.untilAt
                asked += 1
                act("Guard")
            end
            if m.counter > t and parry < asked then
                parry = asked
            end
        end)
        check("cockpit", inside < 14, ("camera %.1f studs from the chest"):format(inside))
        check("parry", parry > 0, ("%d blows answered"):format(asked))
        while state.camMode ~= "Standard" do
            act("Cockpit")
        end
        local wet = 0
        scene("water", 31.9, "Vùng ngập: sóng và bọt chỉ quanh bàn chân", function(t)
            press({ "D", 1.7, "A", 1.7 }, 28.3, t)
            wet = math.max(wet, water())
        end)
        press({}, 0, 0)
        scene("dry", 34.9, "Nền khô: không còn nước")
        if not lite then
            check("water", wet > 0 and water() == 0, ("%d pieces in the flood, %d on dry ground"):format(wet, water()))
        end
        local g, down, up, power = {}, false, false, false
        scene("reactor", 40.4, "Giữ rồi nhả G: lõi sang Critical", function(t)
            local m = mech()
            if not down and m.window > t then
                down = true
                beginHold(g, 0)
            elseif down and not up and m.stableAt and t >= m.stableAt + 0.05 then
                up = true
                endHold(g, false)
            end
            power = power or m.mode == "Critical"
        end)
        check("reactor", power, mech().mode)
        scene("wreck", 44.6, "Xác robot: nằm trên sàn, mọi đèn tắt")
        check("wreck lamps off", lamps() == 0, lamps())
        while latest.s and latest.s.status == "Play" do
            task.wait()
        end
    end

    while not latest do
        task.wait()
    end
    act("Join")
    run("Cinema", false)
    print("TS_RC_HERO", team[1].hero, "true only when the imported hero meshes stand in ReplicatedStorage")
    local parts = #workspace:GetDescendants()
    label.Text = "TS_RC • Báo cáo, rồi xem lại"
    for _ = 1, 90 do
        task.wait()
    end
    act("Replay")
    check("replay", state.watch)
    for _ = 1, 240 do
        task.wait()
    end
    state.watch = false
    while latest.s and latest.s.status ~= "Play" do
        act("Again")
        for _ = 1, 30 do
            task.wait()
        end
    end
    run("Lite", true)
    check("no new parts in the second match", #workspace:GetDescendants() <= parts, ("%d, then %d"):format(parts, #workspace:GetDescendants()))
    check("no script errors", errors == 0, errors)
    local text = if #failed == 0 then "PASS" else "FAIL " .. table.concat(failed, ", ")
    label.Text = "TS_RC_RESULT " .. text
    print("TS_RC_RESULT " .. text)
end)
'''

DRY = '''
-- Runs the patched scripts over the stand-in engine. Written by tools/studio_rc040.py into a temporary folder.
local Stage = require("./rc_stage")
local server, waiting, over = Stage.server(), {}, false
local function go(co, ...)
    local ok, why = coroutine.resume(co, ...)
    assert(ok, why)
end
local W = Stage.play(server, 1, nil, function(w)
    local real = w.env.game
    local log = { MessageOut = Stage.signal() }
    w.env.game = setmetatable({ PlaceId = 0, GetService = function(_, k)
        return if k == "LogService" then log else real:GetService(k)
    end }, { __index = real })
    w.env.task = { spawn = function(f, ...)
        go(coroutine.create(f), ...)
    end, wait = function()
        table.insert(waiting, coroutine.running())
        coroutine.yield()
    end }
    w.env.print = function(...)
        local list = table.pack(...)
        for i = 1, list.n do
            list[i] = tostring(list[i])
        end
        local text = table.concat(list, " ")
        over = over or string.find(text, "TS_RC_RESULT") ~= nil
        print(text)
    end
end)
for _ = 1, 60 * 200 do
    server.beat(1 / 60)
    W.run.render(1 / 60)
    W.run.RenderStepped.fire(1 / 60)
    local list = waiting
    waiting = {}
    for _, co in list do
        go(co)
    end
    if over then
        return
    end
end
print("the tour never ended, match time " .. tostring(server.s and server.s.t))
'''
with tempfile.TemporaryDirectory() as folder:
    tmp = Path(folder)
    shutil.copytree(root/'src', tmp/'src')
    (tmp/'tests').mkdir()
    shutil.copy(root/'tests/rc_stage.luau', tmp/'tests')
    for element, name in ((host, 'src/server/Host.server.luau'), (play, 'src/client/Play.client.luau')):
        (tmp/name).write_text(element.text, encoding='utf8')
        subprocess.run(['luau-compile', '--null', str(tmp/name)], check=True)
    (tmp/'tests/dry.luau').write_text(DRY, encoding='utf8')
    dry = subprocess.run(['lune', 'run', 'tests/dry'], cwd=tmp, capture_output=True, encoding='utf8')
    print(dry.stdout+dry.stderr)
    if 'TS_RC_RESULT PASS' not in dry.stdout:
        sys.exit('The fixture fails over the stand-in engine. No place written.')
target = root/'build/RC040QA.rbxlx'
tree.write(target, encoding='utf-8', xml_declaration=True)
print('Written', target)
