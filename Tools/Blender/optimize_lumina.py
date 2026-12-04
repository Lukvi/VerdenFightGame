import bpy, sys
ratio=float(sys.argv[sys.argv.index('--')+1]); tex=int(sys.argv[sys.argv.index('--')+2]); out=sys.argv[sys.argv.index('--')+3]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=sys.argv[sys.argv.index('--')+4])
for im in bpy.data.images:
    print('img',im.name,im.size[:])
    if im.size[0]>tex: im.scale(tex,tex)
for o in bpy.data.objects:
    if o.type=='MESH':
        print(o.name,len(o.data.polygons),'tris approx')
        m=o.modifiers.new('d','DECIMATE'); m.decimate_type='COLLAPSE'; m.ratio=ratio; m.use_collapse_triangulate=True
        bpy.context.view_layer.objects.active=o
        bpy.ops.object.modifier_apply(modifier='d')
        print('after',len(o.data.polygons))
bpy.ops.export_scene.gltf(filepath=out,export_format='GLB',export_image_format='JPEG',export_jpeg_quality=92)
