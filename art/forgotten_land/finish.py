include('post')
mode=sys.argv[sys.argv.index('--')+1] if '--' in sys.argv else 'draft'
S.render.filepath='//Arrival.png'
for a in bpy.context.screen.areas:
    if a.type=='VIEW_3D':
        a.spaces.active.region_3d.view_perspective='CAMERA'
        a.spaces.active.region_3d.view_camera_zoom=15
        a.spaces.active.overlay.show_overlays=False
        a.spaces.active.shading.color_type='TEXTURE'
        a.spaces.active.shading.show_cavity=True
        a.spaces.active.shading.cavity_type='WORLD'
        a.spaces.active.shading.show_shadows=True
        a.spaces.active.clip_end=1200
print('STATS:',len(S.objects),'objects',len(bpy.data.materials),'materials',sum(sum(len(p.vertices)-2 for p in m.polygons) for m in bpy.data.meshes),'base tris',flush=True)
if mode=='save':
    S.frame_start=1;S.frame_end=3
    for i,cam in enumerate([main,detail,route],1):
        S.timeline_markers.new(cam.name,frame=i).camera=cam
    S.frame_set(1)
    S.camera=main
    S.render.filepath='//renders/Stage_'
    S.cycles.device='GPU'
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(root/'ForgottenLand.blend'),compress=True)
else:
    def gpu():
        p=bpy.context.preferences.addons['cycles'].preferences
        p.compute_device_type='OPTIX';p.get_devices_for_type('OPTIX')
        for d in p.devices:d.use=d.type=='OPTIX'
        S.cycles.device='GPU'
    gpu()
    S.render.resolution_percentage=50 if mode=='draft' else 100
    S.cycles.samples=5 if mode=='draft' else 22
    def render(cam,img):
        S.frame_set([main,detail,route].index(cam)+1); S.camera=cam
        S.render.filepath=str(root/(img+'.png'))
        bpy.ops.render.render(write_still=True)
    if mode=='test':
        S.render.resolution_percentage=44; S.cycles.samples=4
        render(detail,'closetest'); render(route,'forktest'); render(main,'draft')
    else:render(main,mode)
