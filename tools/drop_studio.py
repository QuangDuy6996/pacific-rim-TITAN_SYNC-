"""Studio only. Four simulated players form two pairs. Disconnect a different seat in each."""
from pathlib import Path
import subprocess
import tempfile
import xml.etree.ElementTree as ET

root = Path(__file__).resolve().parents[1]
tree = ET.parse(root/'build/TitanSync.rbxlx')
scripts = {i.find("Properties/*[@name='Name']").text:i.find("Properties/*[@name='Source']")
           for i in tree.iter('Item') if i.get('class') in ('Script','LocalScript')}
host, play = scripts['Host'], scripts['Play']
assert host.text.count('B.step(match, dt)') == 1
host.text = '''assert(game:GetService("RunService"):IsStudio() and game.PlaceId == 0)
''' + host.text.replace('B.step(match, dt)', '''
        -- Allow all four Studio clients to finish loading before arming.
        if not match.qaStart then match.enemy.ready = 60 end
        if match.t >= 12 and not match.qaStart then
            match.qaStart = true
            match.enemy.ready = 60
            assert(#match.mechs == 2, "TS_DROP expected two Dual pairs")
            for _, machine in ipairs(match.mechs) do
                machine.heat, machine.energy = 100, 30
            end
        end
        B.step(match, dt)
        if match.qaStart then
            for index, machine in ipairs(match.mechs) do
                if machine.stabilizer and machine.releasePilot and not machine.qaCut then
                    local id = if index == 1 then machine.stabilizer else machine.releasePilot
                    local user = users[id]
                    machine.qaCut = true
                    print("TS_DROP_CUT", index, user.seat, match.t, machine.window, machine.attempt)
                    user.player:Kick("TITAN QA disconnect while holding G")
                end
                if machine.qaMode ~= machine.mode then
                    machine.qaMode = machine.mode
                    print("TS_DROP_MODE",index,match.t,machine.mode,machine.heat,machine.attempt)
                end
            end
        end''').replace('u.away = elapsed + C.tune.seat',
    'print("TS_DROP_REMOVED",u.index,u.seat,users[u.partner] and users[u.partner].controls)\n        u.away = elapsed + C.tune.seat')
host.text = host.text.replace('local function start()', '''local function start()
    local readyCount = 0
    for _, pilot in pairs(users) do
        if pilot.ready and pilot.player and pilot.loaded then readyCount += 1 end
    end
    if readyCount ~= 4 then
        launch = elapsed + 0.5
        return
    end
    print("TS_DROP_READY",readyCount)''')
# Invoke the same keyboard callbacks with synthetic G objects in the isolated test copy.
for event, end in [('InputBegan','UIS.InputChanged'), ('InputEnded','UIS.WindowFocusReleased')]:
    start = 'UIS.'+event+':Connect('
    assert play.text.count(start)==1
    i = play.text.index(start)
    j = play.text.index('end)\n'+end,i)
    name = 'qa'+event
    play.text = play.text[:i]+'local '+name+' = '+play.text[i+len(start):j]+'end\n'+start+name+')\n'+play.text[j+5:]
play.text += """
task.spawn(function()
    assert(Run:IsStudio())
    local players = game:GetService("Players")
    repeat task.wait(0.1) until latest and #latest.team == 4 and #players:GetPlayers() == 4
    local list = players:GetPlayers()
    table.sort(list,function(a,b) return a.UserId < b.UserId end)
    local n = table.find(list, players.LocalPlayer)
    local right = n % 2 == 0
    local seat = if right then "Right" else "Left"
    if n > 2 then act("Frame") end
    act("Seat")
    if right then act("Seat") end
    repeat task.wait(0.1) until latest.pref == seat and latest.frame == math.ceil(n/2)
    print("TS_DROP_JOIN",n,seat,latest.frame)
    act("Join")
    repeat task.wait() until latest.s
    local i = latest.index
    assert(latest.seat == seat and latest.dual and i == math.ceil(n/2), "TS_DROP pairing")
    local function mech() return latest.s.mechs[i] end
    repeat task.wait() until mech().window > latest.s.t
    local deadline, token = mech().window, mech().attempt
    local g = { KeyCode=Enum.KeyCode.G, UserInputType=Enum.UserInputType.Keyboard, UserInputState=Enum.UserInputState.Begin }
    qaInputBegan(g,false)
    print("TS_DROP_HELD",i,seat,latest.s.t,deadline,token)
    repeat task.wait() until latest.seat == "Solo" or latest.s.t >= deadline
    assert(latest.seat == "Solo" and not latest.dual and mech().window == deadline and mech().attempt == token,"TS_DROP takeover")
    local at = if right then mech().rightAt else mech().stableAt
    assert(at and held and not (mech().stabilizer and mech().releasePilot), "TS_DROP hold lost")
    print("TS_DROP_SOLO",i,seat,latest.s.t,at,deadline)
    repeat task.wait() until latest.s.t >= at
    g.UserInputState = Enum.UserInputState.End
    qaInputEnded(g)
    repeat task.wait() until mech().mode == "Critical" or latest.s.t >= deadline
    assert(mech().used and mech().mode == "Critical" and not mech().stabilizer and not mech().releasePilot,"TS_DROP activation")
    repeat task.wait() until mech().mode == "Lock" or latest.s.t > deadline + 8
    assert(mech().mode == "Lock","TS_DROP lock")
    repeat task.wait() until mech().mode == "Normal" or latest.s.t > deadline + 12
    assert(mech().mode == "Normal" and mech().heat <= 40.1,"TS_DROP cooling")
    print("TS_DROP_PASS", i, seat, latest.seat, latest.s.t, mech().heat)
end)
"""
with tempfile.TemporaryDirectory() as tmp:
    for name in ('Host','Play'):
        source = Path(tmp)/(name+'.luau')
        source.write_text(scripts[name].text, encoding='utf8')
        subprocess.run(['luau-compile','--null',str(source)], check=True)
tree.write(root/'build/DropWarmQA.rbxlx', encoding='utf-8', xml_declaration=True)
