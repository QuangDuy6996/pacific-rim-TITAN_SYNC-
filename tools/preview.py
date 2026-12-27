"""Offline rig inspection from the exact transforms captured by tests/check.luau."""
import bpy, csv, math, mathutils as mu
from pathlib import Path
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.render.engine='CYCLES'
scene.cycles.samples=36
scene.cycles.use_denoising=False
scene.render.resolution_x=960
scene.render.resolution_y=540
scene.render.resolution_percentage=100
scene.world=bpy.data.worlds.new("Atmosphere")
scene.world.use_nodes=True
scene.world.node_tree.nodes['Background'].inputs[0].default_value=(.24,.38,.62,1)
scene.view_settings.view_transform='AgX'
bpy.ops.object.light_add(type='SUN',rotation=(.58,-.5,.39))
bpy.context.object.data.energy=2.1
bpy.ops.object.camera_add()
cam=bpy.context.object
scene.camera=cam
cam.data.clip_end=800
cam.data.sensor_fit='VERTICAL'
geom=[]
for create in [bpy.ops.mesh.primitive_cube_add,bpy.ops.mesh.primitive_uv_sphere_add,bpy.ops.mesh.primitive_cylinder_add]:
 create()
 ob=bpy.context.object
 geom.append(ob.data)
 bpy.data.objects.remove(ob,do_unlink=True)
mats={}
def transform(r):
 return mu.Matrix(((r[3],r[4],r[5],r[0]),(-r[9],-r[10],-r[11],-r[2]),(r[6],r[7],r[8],r[1]),(0,0,0,1)))
for stage in ['lobby','duel']:
 rows=list(csv.reader(open('reports/'+stage+'.csv')))
 view=list(map(float,rows[0]))
 cam.matrix_world=transform(view)
 cam.data.lens=cam.data.sensor_height/2/math.tan(math.radians(view[-1]/2))
 for r in rows[1:]:
  r=list(map(float,r))
  kind=int(r[-1])
  ob=bpy.data.objects.new('TS',geom[kind])
  scene.collection.objects.link(ob)
  ob.matrix_world=transform(r)@mu.Matrix.Diagonal([x/2 for x in r[12:15]]+[1])@mu.Matrix.Rotation(math.pi/2 if kind==2 else 0,4,'Y')
  key=tuple(r[15:19])
  if key not in mats:
   mat=bpy.data.materials.new('finish')
   mat.use_nodes=True
   node=mat.node_tree.nodes.get('Principled BSDF')
   col=[v**2.2 for v in key[:3]]+[1]
   node.inputs[0].default_value=col
   node.inputs['Emission Color'].default_value=col
   node.inputs['Emission Strength'].default_value=key[3]*2
   mats[key]=mat
  if not ob.data.materials:ob.data.materials.append(mats[key])
  ob.material_slots[0].link='OBJECT'
  ob.material_slots[0].material=mats[key]
 scene.render.filepath=str(Path('reports',stage+'.png').absolute())
 bpy.ops.render.render(write_still=True)
 for ob in list(scene.objects):
  if ob.type=='MESH':bpy.data.objects.remove(ob,do_unlink=True)
