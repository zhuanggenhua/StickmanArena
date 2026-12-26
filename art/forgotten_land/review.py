"""Render real camera stills from the saved .blend with Blender 4.4 in background."""
import bpy, pathlib, sys
s=bpy.context.scene
p=bpy.context.preferences.addons['cycles'].preferences
devices=p.get_devices_for_type('OPTIX')
if any(d.type=='OPTIX' for d in devices):
    p.compute_device_type='OPTIX'
    for d in p.devices:d.use=d.type=='OPTIX'
    s.cycles.device='GPU'
else:s.cycles.device='CPU'
folder=pathlib.Path(bpy.data.filepath).parent
assert len(s.timeline_markers)==3 and s.render.resolution_x==1920
assert not [img for img in bpy.data.images if img.filepath and not img.packed_file]
sprite=next(o for o in s.objects if o.name.startswith('抽象人形'))
assert len(sprite.data.vertices)==4 and len(sprite.data.polygons)==1
assert bpy.data.images['Protagonist.png'].packed_file
deps=bpy.context.evaluated_depsgraph_get()
print('GEOMETRY',sum(len(o.evaluated_get(deps).data.loop_triangles) for o in s.objects if o.type=='MESH'),'evaluated tris',len(bpy.data.materials),'materials',flush=True)
for i,name in [(1,'Arrival'),(2,'Encounter'),(3,'Crossroads'),(1,'EmptyStage')]:
    if name=='EmptyStage' and 'actors-only' in sys.argv:continue
    s.frame_set(i)
    assert s.camera.name.startswith('%02d'%i),s.camera.name
    assert (sprite.matrix_world.to_3x3()-s.camera.matrix_world.to_3x3()).col[2].length<0.0001
    if name=='EmptyStage':
        for c in bpy.data.collections:
            if c.name[:2] in {'50','51'}: c.hide_render=True
    print('STILL',name,s.camera.name,flush=True)
    s.render.filepath=str(folder/(name+'.png'))
    bpy.ops.render.render(write_still=True)

