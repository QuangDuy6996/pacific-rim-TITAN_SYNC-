"""Generate an isolated Studio-only two-client fixture. Never publish this file."""
from pathlib import Path
import xml.etree.ElementTree as ET

root = Path(__file__).resolve().parents[1]
tree = ET.parse(root/'build/TitanSync.rbxlx')
scripts = {i.find("Properties/*[@name='Name']").text:i.find("Properties/*[@name='Source']")
           for i in tree.iter('Item') if i.get('class') in ('Script','LocalScript')}
server = scripts['Host']
assert server.text.count('B.step(match, dt)') == 1
server.text = server.text.replace('B.step(match, dt)', '''
        local m = match.mechs[1]
        if match.t >= 3 and not match.qaStarted then
            match.qaStarted = true
            m.heat = 100
            m.energy = 30
            match.enemy.ready = 30
        end
        B.step(match, dt)
        if match.qaStarted and match.qaMode ~= m.mode then
            match.qaMode = m.mode
            print("TS_DUAL_SERVER", match.t, m.mode, m.energy, m.heat, m.target, m.attempt)
        end''')
server.text = 'assert(game:GetService("RunService"):IsStudio())\n' + server.text
scripts['Play'].text += """
task.spawn(function()
    assert(Run:IsStudio())
    local players = game:GetService("Players")
    repeat task.wait(0.1) until latest and #latest.team == 2
    local pilots = players:GetPlayers()
    assert(#pilots == 2)
    local right = players.LocalPlayer.UserId > (if pilots[1] == players.LocalPlayer then pilots[2] else pilots[1]).UserId
    local seat = if right then "Right" else "Left"
    act("Seat")
    if right then act("Seat") end
    repeat task.wait(0.1) until latest.pref == seat
    act("Join")
    repeat task.wait(0.1) until latest.s
    print("TS_DUAL_CLIENT",seat,latest.seat,latest.index)
    assert(latest.seat == seat and latest.dual and #latest.s.mechs == 1)
    local function mech() return latest.s.mechs[1] end
    repeat task.wait() until mech().window > latest.s.t
    local key = {}
    beginHold(key, if right then -1 else 0)
    if right then
        repeat task.wait() until (mech().stableAt and latest.s.t >= mech().stableAt + 0.15) or latest.s.t > 6
        endHold(key, false)
    end
    repeat task.wait() until mech().mode == "Critical" or latest.s.t > 7
    assert(mech().mode == "Critical" and mech().used and mech().target == 2, "TS_DUAL_FAIL activation")
    if not right then endHold(key, false) end
    repeat task.wait() until mech().mode == "Lock" or latest.s.t > 14
    assert(mech().mode == "Lock")
    repeat task.wait() until mech().mode == "Normal" or latest.s.t > 18
    assert(mech().mode == "Normal" and mech().heat <= 40.1)
    print("TS_DUAL_PASS",seat,latest.s.t,mech().heat)
    local gui = Instance.new("ScreenGui", players.LocalPlayer.PlayerGui)
    gui.DisplayOrder = 100
    local label = Instance.new("TextLabel",gui)
    label.Size = UDim2.fromScale(1,0.12)
    label.Position = UDim2.fromScale(0,0.4)
    label.TextScaled = true
    label.Text = "TS_DUAL_PASS " .. seat .. " / Critical > Lock > Normal"
end)
"""
import subprocess, tempfile
with tempfile.TemporaryDirectory() as tmp:
    for name in ('Host','Play'):
        source = Path(tmp)/(name+'.luau')
        source.write_text(scripts[name].text, encoding='utf8')
        subprocess.run(['luau-compile','--null',str(source)], check=True)
tree.write(root/'build/DualQA.rbxlx', encoding='utf-8', xml_declaration=True)
