"""Original metric industrial fittings with UVs, bevels and reusable PBR maps."""
import bpy, math, random
from pathlib import Path
R=Path(__file__).resolve().parents[2]
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
random.seed(401)
materials=[]
for name,color,metal in [('painted_steel',(.22,.27,.25),.65),('aged_steel',(.28,.29,.28),.85),('rubber',(.055,.05,.044),0)]:
 m=bpy.data.materials.new(name);m.use_nodes=True
 nodes=m.node_tree.nodes; links=m.node_tree.links; bs=nodes.get('Principled BSDF');bs.inputs['Metallic'].default_value=metal;bs.inputs['Roughness'].default_value=.74
 noise=nodes.new('ShaderNodeTexNoise');noise.inputs['Scale'].default_value=65;noise.inputs['Detail'].default_value=4
 ramp=nodes.new('ShaderNodeValToRGB');ramp.color_ramp.elements[0].color=(*[x*.35 for x in color],1);ramp.color_ramp.elements[1].color=(*color,1)
 links.new(noise.outputs['Fac'],ramp.inputs[0]);links.new(ramp.outputs[0],bs.inputs['Base Color'])
 # Bake a reusable texture from the authored material.
 image=bpy.data.images.new(name,512,512);tex=nodes.new('ShaderNodeTexImage');tex.image=image;nodes.active=tex
 bpy.ops.mesh.primitive_plane_add();p=bpy.context.object;p.data.materials.append(m)
 bpy.context.scene.render.engine='CYCLES';bpy.context.scene.cycles.samples=4
 bpy.ops.object.bake(type='DIFFUSE',pass_filter={'COLOR'})
 image.filepath_raw=str(R/'assets/textures/metal'/ (name+'.png'));image.file_format='PNG';image.save()
 links.new(tex.outputs['Color'],bs.inputs['Base Color']);bpy.data.objects.remove(p,do_unlink=True);materials.append(m)
def box(p,s,mat=0):
 bpy.ops.mesh.primitive_cube_add(size=1,location=p);o=bpy.context.object;o.scale=s;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 o.data.materials.append(materials[mat]);mod=o.modifiers.new('Worn machined edges','BEVEL');mod.width=.008;mod.segments=3;bpy.ops.object.modifier_apply(modifier=mod.name)
 bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project();bpy.ops.object.mode_set(mode='OBJECT')
 return o
def tube(p,r,depth,rot=(0,0,0),mat=1):
 bpy.ops.mesh.primitive_cylinder_add(vertices=32,radius=r,depth=depth,location=p,rotation=rot);o=bpy.context.object;o.data.materials.append(materials[mat]);be=o.modifiers.new('Rolled edge','BEVEL');be.width=.006;be.segments=3;bpy.ops.object.modifier_apply(modifier=be.name)
 for poly in o.data.polygons:poly.use_smooth=True
for name in ['electrical_cabinet','ventilation_grille','workshop_shelf','cable_tray','pipe_elbow','steel_locker']:
 if name in ['electrical_cabinet','steel_locker']:
  h=1.65 if name=='steel_locker' else 1.1
  box((0,0,h/2),(.72,.35,h));box((0,-.185,h/2),(.66,.035,h-.06),1)
  for z in [.2,.28,.36,h-.2,h-.28]:box((0,-.206,z),(.47,.008,.013),2)
  box((.23,-.22,h*.52),(.025,.025,.14),2)
 elif name=='ventilation_grille':
  box((0,0,.4),(.85,.08,.8),1)
  for i in range(12):box((0,-.06,.08+i*.058),(.72,.09,.018))
 elif name=='workshop_shelf':
  for x in [-.58,.58]:
   for y in [-.22,.22]:box((x,y,.9),(.035,.035,1.8),1)
  for z in [.1,.55,1,1.45,1.78]:box((0,0,z),(1.2,.5,.035))
 elif name=='cable_tray':
  for x in [-.18,.18]:box((x,0,.07),(.018,2,.14),1)
  for i in range(20):box((0,-.95+i*.1,.015),(.36,.03,.025),1)
 elif name=='pipe_elbow':
  bpy.ops.mesh.primitive_torus_add(major_radius=.23,minor_radius=.065,major_segments=48,minor_segments=16,location=(0,0,.3));bpy.context.object.data.materials.append(materials[1])
  for x in [-.23,.23]:tube((x,0,.1),.065,.4)
 bpy.ops.object.select_all(action='SELECT');bpy.ops.export_scene.gltf(filepath=str(R/'assets/models/industrial'/(name+'.glb')),export_format='GLB',use_selection=True,export_yup=True)
 bpy.ops.object.delete(use_global=False)
print('Exported six original fittings')
