local C=require("../src/shared/Config")
local R=require("../src/server/Reactor")(C)
local B=require("../src/server/Battle")(C,R)
local function battle(frame,mode)
 local s=B.new({{frame=frame,kit=0}},mode,444)
 B.register(s,1) B.register(s,2)
 return s,s.mechs[1]
end
local s,m=battle(1,1)
local function tick(n)
 for i=1,n do B.step(s,1/30) end
end
assert(B.act(s,1,1,"Left","Gun",1)=="Sai ghế")
assert(B.act(s,1,2,"Right","Dash",1)=="Sai ghế")
m.sync=100
B.act(s,1,1,"Left","Drive",1)
B.act(s,1,1,"Left","Drive",1)
assert(m.sync==100)
B.act(s,1,2,"Right","Drive",1)
assert(m.od==8 and m.sync==0)
s.enemy.ready=100
m.hp=80 m.heat=100 tick(1)
assert(m.mode=="Hot" and m.window>0)
B.act(s,1,1,"Left","Emergency",1)
B.act(s,1,2,"Right","Emergency",1)
assert(m.mode=="Critical" and m.used and m.od==0)
tick(182) assert(m.mode=="Lock")
tick(92) assert(m.mode=="Normal" and m.heat<=40.1)
m.hp=0 tick(457) assert(s.status=="Loss")
print("PASS authority, double confirmation, critical, forced cooling, defeat")
for frame=1,3 do
 for _,vote in ipairs({"Rail","Pump"}) do
  s,m=battle(frame,1)
  for n=1,28000 do
   if s.status~="Play" then break end
   local e=s.enemy
   local d=math.sqrt((e.x-m.x)^2+(e.z-m.z)^2)
   m.dx=if d>24 then (e.x-m.x)/d else 0
   m.dz=if d>24 then (e.z-m.z)/d else 0
   if s.voting>s.t then B.act(s,1,1,"Solo",vote,1) end
   if s.wave==5 then B.rail(s) end
   if m.hp<m.max-70 then B.act(s,1,1,"Solo","Repair",1) end
   if e.hp>0 then
    if e.untilAt>s.t and e.untilAt-s.t<.37 and e.state~="Recover" then B.act(s,1,1,"Solo","Guard",1)
    elseif n%45==0 then B.act(s,1,1,"Solo",if d<33 then "Right" else "Gun",1) end
   end
   tick(1)
   assert(m.heat<=100 and m.energy>=0 and m.sync<=100)
  end
  print(frame,vote,s.status,math.floor(s.t),s.score,math.floor(m.hp))
  assert(s.branch==vote and s.status=="Win")
 end
end
