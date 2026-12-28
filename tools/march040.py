import bpy as b
from math import pi,sin,cos,sqrt
from mathutils import Matrix,Vector
from pathlib import Path
out=Path(b.path.abspath("//"))
s=b.context.scene
s.frame_set(90)
rig=b.data.objects["TS_MK1_Rig"]
cam=s.camera
for o in (rig,cam,cam.data):
    o.animation_data_clear()
P=rig.pose.bones
for p in P:
    p.matrix_basis=Matrix.Identity(4)
s.frame_start,s.frame_end,s.render.fps=1,60,20
s.render.resolution_x,s.render.resolution_y,s.render.resolution_percentage=640,360,100
s.render.engine="CYCLES"
s.cycles.samples=2
s.cycles.use_denoising=False
s.cycles.max_bounces=2
s.render.use_persistent_data=True
cam.data.lens=39
def pose(name,at,angle=0,twist=0):
    p=P[name]
    p.rotation_mode='QUATERNION'
    p.matrix=Matrix.Translation(at)@Matrix.Rotation(twist,4,'Z')@Matrix.Rotation(angle,4,'X')@p.bone.matrix_local.to_3x3().to_4x4()
    for k in ('location','rotation_quaternion'):
        p.keyframe_insert(k)
    b.context.view_layer.update()
def bend(name,a):
    p=P[name]
    p.rotation_mode='QUATERNION'
    p.rotation_quaternion=Matrix.Rotation(a,3,'X').to_quaternion()
    p.keyframe_insert('rotation_quaternion')
    b.context.view_layer.update()
# 15 frames per stride half. Stance stays fixed in world space.
for k in range(61):
    s.frame_set(k+1)
    u=k/15
    y=-5-1.64*u
    x=.32*sin(pi*u)
    z=4.04-.115*cos(2*pi*u-.55)
    pose('Root',(0,y,0))
    pose('Pelvis',(x,y,z))
    pose('Spine',(x,y,z+.8),.048,.075*cos(pi*u))
    for side,sign in [('L',-1),('R',1)]:
        h=(u+(1 if sign==1 else 0))%2
        v=min(h,1)
        stride=1.64*(h+.5-2*v*v*(3-2*v))
        foot=Vector((sign*1.18,y+stride,.72+.57*sin(pi*v)**2))
        hip=Vector((x+sign*1.18,y,z-.15))
        a,c=[P[n+side].bone.length for n in ('Thigh_','Shin_')]
        d=foot-hip
        length=d.length
        assert abs(a-c)<length<a+c,(k,length)
        along=(a*a-c*c+length*length)/(2*length)
        pole=Vector((0,-1,0))
        knee=hip+d.normalized()*along+(pole-d.normalized()*pole.dot(d.normalized())).normalized()*sqrt(a*a-along*along)
        for name,start,end in [('Thigh_',hip,knee),('Shin_',knee,foot)]:
            p=P[name+side]
            p.rotation_mode='QUATERNION'
            p.matrix=Matrix.Translation(start)@(p.bone.tail_local-p.bone.head_local).rotation_difference(end-start).to_matrix().to_4x4()@p.bone.matrix_local.to_3x3().to_4x4()
            p.keyframe_insert('rotation_quaternion')
            b.context.view_layer.update()
        pose('Foot_'+side,foot)
        assert (P['Foot_'+side].head-foot).length<.001,(k,side,foot,P['Foot_'+side].head,hip,P['Thigh_'+side].head)
        bend('UpperArm_'+side,.31*sign*cos(pi*u-.24))
        bend('Forearm_'+side,-.24)
    cam.location=(8-k*.095,y-16.8,3.25)
    cam.rotation_euler=(Vector((0,y,4.55))-cam.location).to_track_quat('-Z','Y').to_euler()
    for key in ('location','rotation_euler'):cam.keyframe_insert(key)
def offsets(frame):
    s.frame_set(frame)
    return [P[n+'_L'].head.y-P['Root'].head.y for n in ('Foot','Hand')]
a,b1=offsets(1),offsets(16)
assert (a[0]-b1[0])*(a[1]-b1[1])<0
s.frame_set(1)
s.render.image_settings.media_type='VIDEO'
s.render.image_settings.file_format='FFMPEG'
s.render.ffmpeg.format='MPEG4'
s.render.ffmpeg.codec='H264'
s.render.filepath='//Stride040.mp4'
b.context.preferences.filepaths.save_version=0
b.ops.wm.save_as_mainfile(filepath=str(out/'Stride040.blend'))
b.ops.render.render(animation=True)



