"""Build Dock 07 animated art study in Blender, run from repository root."""
import bpy as b, math as m
from mathutils import Vector
from pathlib import Path
b.ops.wm.read_factory_settings(use_empty=True)
out=Path.cwd()/'art'
out.mkdir(exist_ok=True)
s=b.context.scene
s.render.engine='CYCLES'
s.cycles.samples=5
s.cycles.use_denoising=True
s.render.resolution_x=960
s.render.resolution_y=540
s.render.resolution_percentage=100
s.render.fps=30
s.frame_end=90
s.world=b.data.worlds.new('Midnight')
s.world.use_nodes=True
s.world.node_tree.nodes.get('Background').inputs[0].default_value=(.006,.018,.04,1)
b.context.preferences.filepaths.save_version=0
def mat(name,c,glow=0):
    a=b.data.materials.new(name)
    a.use_nodes=True
    n=a.node_tree.nodes.get('Principled BSDF').inputs
    n['Base Color'].default_value=(*c,1)
    n['Metallic'].default_value=.65
    n['Roughness'].default_value=.31
    if glow:
        n['Emission Color'].default_value=(*c,1)
        n['Emission Strength'].default_value=glow
    return a
steel=mat('Titanium',(.26,.38,.5))
black=mat('Carbon',(.035,.055,.085))
orange=mat('Rescue',(.96,.18,.018))
ice=mat('Ion',(.035,.78,1),6)
gold=mat('Beacon',(1,.18,.015),5)
def root(name):
    b.ops.object.empty_add()
    o=b.context.object
    o.name=name
    return o
body=root('TS 07 | spine')
def part(x,y,z,w,d,h,a=steel,r=0,parent=None,round=False):
    if round:b.ops.mesh.primitive_cylinder_add(vertices=24,rotation=(m.pi/2,0,0))
    else:b.ops.mesh.primitive_cube_add()
    o=b.context.object
    if round:b.ops.object.transform_apply(location=False,rotation=True,scale=False)
    o.dimensions=(w,d,h)
    b.ops.object.transform_apply(location=False,rotation=False,scale=True)
    o.parent=parent
    o.location=(x,y,z)
    o.rotation_euler.y=r
    o.data.materials.append(a)
    q=o.modifiers.new('Chamfer','BEVEL')
    q.width=min(.15,min(w,d,h)*.17)
    q.segments=2
    return o
def upper(*args,**kwargs):return part(*args,parent=body,**kwargs)
part(0,0,-.25,50,50,.48,black)
part(0,0,4.15,2.5,1.6,1,black)
upper(0,0,5.9,2.25,1.65,3,black)
upper(0,0,6.75,3.9,2,1.8)
upper(0,0,8.05,1.55,1.55,1.25,black)
upper(0,0,8.52,1.73,1.8,.48)
upper(0,-.82,8.1,1.24,.15,.15,ice)
for i in range(4):upper(0,-.88,4.75+i*.31,1.55+i*.15,.32,.23)
for i in [-1,1]:
    x=i*1.12
    part(x,-.37,.4,1.53,2.55,.8)
    part(x,0,1.64,1.23,1.4,2.25,black)
    part(x,-.61,1.56,.96,.52,1.58,steel,i*.09)
    part(x,-.85,2.5,1.05,.58,.77,orange)
    part(i*.95,0,3.43,1.23,1.41,1.7,steel,-i*.18)
    for j in range(3):part(x,-.91,1.2+j*.21,.6,.09,.09,black)
    upper(i*1.18,-1,6.92,1.9,.56,.94,steel,-i*.29)
    upper(i*1.38,-1.31,6.97,1.03,.05,.085,ice,-i*.29)
    upper(i*2.5,0,7.12,1.55,2.24,1.37,orange,-i*.15)
    upper(i*2.45,0,5.8,1,1.25,2.5,black,-i*.12)
    upper(i*2.67,-.38,4.71,1.2,1.56,1.94,steel,i*.06)
    upper(i*2.65,-.6,3.49,1.05,1.16,.83,black)
    for j in range(4):
        upper(i*(2.29+j*.24),-1.2,3.43,.2,.34,.61)
        upper(i*2.48,-1.16,6.84+j*.17,.76,.1,.08,black)
    upper(i*1.59,.73,7.88,.54,.68,2.6,black,-i*.12)
    upper(i*1.74,.73,9.15,.5,.68,.14,gold)
    latch=root('Release '+str(i))
    for z in (3,7):
        part(i*5,0,z,3,.93,.68,orange,parent=latch)
        part(i*3.62,-.5,z,.19,.12,.61,gold,parent=latch)
    for f,v in [(1,0),(26,0),(52,2.9),(90,2.9)]:
        latch.location.x=i*v
        latch.keyframe_insert('location',frame=f)
    for j in range(6):
        y=3*j-5
        part(i*8,y,6,1,1,12,black)
        part(i*7.43,y,6,.12,.37,8,ice)
        part(i*4,y,.01,.09,2.6,.025,gold)
        for k in range(5):part(i*8,y,1+k*2.3,1.4,1.36,.29,steel)
for size,y,a in [(1.5,-1.27,black),(1.2,-1.46,orange),(.91,-1.56,black),(.66,-1.66,ice)]:
    upper(0,y,6.53,size,.23,size,a,round=True)
for f,h in [(1,-.5),(21,-.5),(46,.09),(57,0),(90,0)]:
    body.location.z=h
    body.keyframe_insert('location',frame=f)
def aim(o,p):o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
for p,c,w in [((-5,-7,12),(.55,.8,1),2400),((4,4,10),(.16,.61,1),5100),((7,-4,4),(1,.25,.06),1350)]:
    b.ops.object.light_add(type='AREA',location=p)
    l=b.context.object
    l.data.energy=w
    l.data.color=c
    l.data.size=6
    aim(l,(0,0,5))
b.ops.object.camera_add()
cam=s.camera=b.context.object
cam.data.lens=38
for f,p,z in [(1,(2,-9,3),5.7),(32,(4,-11,6),6.5),(66,(7,-18,4),4.7),(90,(8,-19,3),4.65)]:
    cam.location=p
    aim(cam,(0,0,z))
    cam.keyframe_insert('location',frame=f)
    cam.keyframe_insert('rotation_euler',frame=f)
s.frame_set(72)
s.render.filepath='//Dock07.png'
b.ops.wm.save_as_mainfile(filepath=str(out/'Dock07.blend'))
b.ops.render.render(write_still=True)

