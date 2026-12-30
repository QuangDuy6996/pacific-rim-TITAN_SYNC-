"""Studio only: a place in which two real clients pair up, hold G together and lose one seat.
python -X utf8 tools/dual_studio050.py left|right     which seat is cut. Writes build/DualQA050.rbxlx from build/TitanSync.rbxlx; the game's own files stay as they are.
After TITAN_CODEX/tools/drop_studio.py (Codex), which did it with four clients on 0.4.0. Results are printed as TS_DUAL lines."""
from pathlib import Path
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET

cut = sys.argv[1] if len(sys.argv) > 1 else 'left'
assert cut in ('left', 'right')
root = Path(__file__).resolve().parents[1]
tree = ET.parse(root/'build/TitanSync.rbxlx')
scripts = {i.find("Properties/*[@name='Name']").text: i.find("Properties/*[@name='Source']")
           for i in tree.iter('Item') if i.get('class') in ('Script', 'LocalScript')}
host, play = scripts['Host'], scripts['Play']


def put(text, old, new):
    assert text.count(old) == 1, old
    return text.replace(old, new)


host.text = 'assert(game:GetService("RunService"):IsStudio() and game.PlaceId == 0)\n' + put(host.text, 'B.step(match, dt)', '''
        if not match.qaStart then match.enemy.ready = 60 end
        if match.t >= 25 and not match.qaStart then -- both clients have the city loaded by then, also on a PC short of memory
            match.qaStart = true
            match.enemy.ready = 60
            for _, u in pairs(users) do u.last = elapsed end -- a pair in a fight: a pilot idle for 18 s hands the machine over, which is another rule
            assert(#match.mechs == 1, "TS_DUAL expected one pair")
            match.mechs[1].heat, match.mechs[1].energy = 100, 30
        end
        B.step(match, dt)
        if match.qaStart then
            local machine = match.mechs[1]
            if machine.stabilizer and machine.releasePilot and not machine.qaCut then
                local id = if WHICH == "left" then machine.stabilizer else machine.releasePilot
                local user = users[id]
                machine.qaCut = true
                print("TS_DUAL_CUT", user.seat, match.t, machine.window, machine.attempt)
                user.player:Kick("TITAN QA disconnect while holding G")
            end
            if machine.qaMode ~= machine.mode then
                machine.qaMode = machine.mode
                print("TS_DUAL_MODE", match.t, machine.mode, machine.heat, machine.attempt)
                if machine.qaCut and machine.mode == "Normal" then
                    task.delay(5, function() game:GetService("StudioTestService"):EndTest("TS_DUAL_DONE") end) -- closes the test's own windows
                end
            end
        end'''.replace('WHICH', '"' + cut + '"'))
host.text = put(host.text, '\nlocal function start()', '''
local function start()
    local n = 0
    for _, pilot in pairs(users) do
        if pilot.ready and pilot.player and pilot.loaded then n += 1 end
    end
    if n ~= 2 then
        launch = elapsed + 0.5
        return
    end
    print("TS_DUAL_READY", n)''')
for event in ('InputBegan', 'InputEnded'):  # the first of each is the one that knows the keys
    start = 'UIS.' + event + ':Connect('
    i = play.text.index(start)
    j = play.text.index('\nend)\n', i) + 1
    name = 'qa' + event
    play.text = play.text[:i] + 'local ' + name + ' = ' + play.text[i + len(start):j] + 'end\n' + start + name + ')\n' + play.text[j + 5:]
play.text += '''
task.spawn(function()
    assert(Run:IsStudio())
    local players = game:GetService("Players")
    repeat task.wait(0.1) until latest and #latest.team == 2 and #players:GetPlayers() == 2
    local list = players:GetPlayers()
    table.sort(list, function(a, b) return a.UserId < b.UserId end)
    local right = table.find(list, players.LocalPlayer) == 2
    local seat = if right then "Right" else "Left"
    act("Seat")
    if right then act("Seat") end
    repeat task.wait(0.1) until latest.pref == seat
    print("TS_DUAL_JOIN", seat)
    act("Join")
    repeat task.wait() until latest.s
    assert(latest.seat == seat and latest.dual, "TS_DUAL pairing")
    local function mech() return latest.s.mechs[latest.index] end
    repeat task.wait() until mech().window > latest.s.t
    local deadline, token = mech().window, mech().attempt
    local g = { KeyCode = Enum.KeyCode.G, UserInputType = Enum.UserInputType.Keyboard, UserInputState = Enum.UserInputState.Begin }
    qaInputBegan(g, false)
    print("TS_DUAL_HELD", seat, latest.s.t, deadline, token)
    repeat task.wait() until latest.seat == "Solo" or latest.s.t >= deadline
    assert(latest.seat == "Solo" and not latest.dual and mech().window == deadline and mech().attempt == token, "TS_DUAL takeover")
    local at = if right then mech().rightAt else mech().stableAt
    assert(at and held, "TS_DUAL hold lost")
    print("TS_DUAL_SOLO", seat, latest.s.t, at, deadline)
    repeat task.wait() until latest.s.t >= at
    g.UserInputState = Enum.UserInputState.End
    qaInputEnded(g)
    repeat task.wait() until mech().mode == "Critical" or latest.s.t >= deadline
    assert(mech().used and mech().mode == "Critical", "TS_DUAL activation")
    repeat task.wait() until mech().mode == "Lock" or latest.s.t > deadline + 8
    assert(mech().mode == "Lock", "TS_DUAL lock")
    repeat task.wait() until mech().mode == "Normal" or latest.s.t > deadline + 12
    assert(mech().mode == "Normal" and mech().heat <= 40.1, "TS_DUAL cooling")
    print("TS_DUAL_PASS", seat, latest.seat, latest.s.t, mech().heat)
end)
'''
with tempfile.TemporaryDirectory() as tmp:
    for name in ('Host', 'Play'):
        source = Path(tmp)/(name + '.luau')
        source.write_text(scripts[name].text, encoding='utf8')
        subprocess.run(['luau-compile', '--null', str(source)], check=True)
tree.write(root/'build/DualQA050.rbxlx', encoding='utf-8', xml_declaration=True)
print('DualQA050', cut)
