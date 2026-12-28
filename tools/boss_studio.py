"""Build an unpublished Solo place with a forced phase-two boss."""
from pathlib import Path
import xml.etree.ElementTree as ET
root = Path(__file__).resolve().parents[1]
tree = ET.parse(root/'build/TitanSync.rbxlx')
scripts = {i.find("Properties/*[@name='Name']").text:i.find("Properties/*[@name='Source']")
           for i in tree.iter('Item') if i.get('class') in ('Script','LocalScript')}
host=scripts['Host']
host.text='assert(game.PlaceId==0 and game:GetService("RunService"):IsStudio())\n'+host.text.replace('B.step(match, dt)',"""
        local s,m,e=match,match.mechs[1],match.enemy
        if s.t>=2 and not s.qa then
            s.qa=true
            s.wave,s.remaining,s.serial=5,1,8
            e.kind,e.hp,e.max,e.poiseMax=3,2000,3400,C.boss.poise[2]
            m.cover,m.x,m.z=true,0,40
            e.x,e.z,e.ready=0,10,s.t
            e.phase,e.since,e.lastAttack,e.state=2,2,s.t,"Chase"
        end
        B.step(match, dt)
        if s.qa and s.t>5 and not s.checked then
            s.checked=true
            print("TS_BOSS_RESULT",e.state,e.attack,e.hp,e.stun,s.t)
            assert(e.stun>s.t and e.hp<2000)
            print("TS_BOSS_PASS")
        end""")
scripts['Play'].text+="""
task.spawn(function()
    repeat task.wait() until latest
    act("Join")
    repeat task.wait() until latest.s
    assert(latest.seat=="Solo")
    print("TS_BOSS_SOLO")
    repeat task.wait() until latest.s.enemy.exposed
    print("TS_BOSS_EXPOSED",latest.s.t)
    act("Gun")
    task.wait(0.72)
    act("Guard")
end)
"""
tree.write(root/'build/BossQA.rbxlx', encoding='utf-8', xml_declaration=True)
