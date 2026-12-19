"""Run once in Blender on an empty/default scene. Export only the receiver collection."""
import bpy
import math
from mathutils import Vector
from pathlib import Path

def build_receiver(output):
    name='AgentGenerated_DispatchReceiver'
    assert not bpy.data.collections.get(name)
    collection=bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(collection)
    materials=[]
    for label,color,roughness in [
        ('Oxblood Bakelite',(0.25,.033,.015),.37),
        ('Parting line',(.046,.01,.006),.46),
        ('Woven rubber',(.012,.013,.011),.61),
        ('Nickel clips',(.246,.246,.193),.42),
        ('Mounting pads',(.042,.054,.046),.49)]:
        mat=bpy.data.materials.new('07 / '+label)
        mat.use_nodes=True
        mat.diffuse_color=(*color,1)
        bs=next(n for n in mat.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
        bs.inputs[0].default_value=(*color,1)
        bs.inputs[2].default_value=roughness
        materials.append(mat)
    vertices,faces,indices=[],[],[]
    def tube(coords,radii,mat,n=16):
        pts=[Vector((x,-z,y)) for x,y,z in coords]
        u=Vector((1,0,0))
        start=len(vertices)
        for i,p in enumerate(pts):
            axis=(pts[min(i+1,len(pts)-1)]-pts[max(0,i-1)]).normalized()
            if abs(axis.dot(u))>.99:
                u=Vector((0,1,0))
            v=axis.cross(u).normalized()
            u=v.cross(axis).normalized()
            r=radii[i] if type(radii)==list else radii
            for j in range(n):
                a=j*math.tau/n
                vertices.append(p+r*(u*math.cos(a)+v*math.sin(a)))
            if i:
                for j in range(n):
                    a=start+(i-1)*n+j
                    b=start+(i-1)*n+(j+1)%n
                    faces.append((a,b,b+n,a+n))
                    indices.append(mat)
        faces.extend([tuple(reversed(range(start,start+n))),tuple(range(len(vertices)-n,len(vertices)))])
        indices.extend([mat,mat])
    def ring(y,profile,material):
        tube([(0,y,z) for z,r in profile],[r for z,r in profile],material,32)
    # Curved grip with a mould seam and flared shoulders.
    grip=[(-.187,.091,.041),(-.158,.109,.054),(-.121,.128,.039),(-.094,.136,.031),
          (-.05,.143,.027),(0,.145,.027),(.05,.143,.027),(.094,.136,.031),
          (.121,.128,.039),(.158,.109,.054),(.187,.091,.041)]
    tube([(0,y,z) for y,z,r in grip],[r for y,z,r in grip],0,24)
    for s in (-1,1):
        tube([(s*r,y,z) for y,z,r in grip],.0016,1,6)
        y=s*.17
        ring(y,[(.016,.076),(.028,.08),(.044,.078),(.046,.072),(.092,.067),(.113,.06),
                (.135,.049),(.151,.037),(.158,.026),(.162,.012),(.163,.003)],0)
        ring(y,[(.044,.0785),(.05,.0765)],1)
        ring(y,[(.012,.071),(.018,.078),(.023,.08)],2)
        for k in range(3):
            z=.053+.005*k
            ring(y,[(z,.074-k*.001),(z+.002,.074-k*.001)],0)
        tube([(-.083,y,.009),(.083,y,.009)],.026,4,10)
        for side in (-1,1):
            x=side*.088
            tube([(x,y-.025,0),(x,y-.026,.069),(x*.84,y-.044,.104)],.011,3)
    # Cord hangs under its own weight, returning into the bottom of the box.
    tube([(0,-.22,.087),(0,-.258,.087),(-.007,-.276,.087)],[.016,.011,.008],2)
    flex=[(-.007,-.276,.087)]
    for i in range(241):
        a=math.tau*i/12
        flex.append((-.024+.017*math.cos(a)-.028*i/240,-.282-.31*i/240,.087+.017*math.sin(a)))
    flex.extend([(-.043,-.621,.087),(-.054,-.646,.088),(-.079,-.656,.088),
                 (-.107,-.647,.085),(-.126,-.612,.084),(-.131,-.525,.068),
                 (-.131,-.39,.031),(-.13,-.301,-.04)])
    tube(flex,.0059,2,7)
    mesh=bpy.data.meshes.new('Receiver and spiral flex')
    mesh.from_pydata(vertices,[],faces)
    for m in materials:
        mesh.materials.append(m)
    for face,i in zip(mesh.polygons,indices):
        face.material_index=i
        face.use_smooth=len(face.vertices)==4
    mesh.update()
    obj=bpy.data.objects.new('Dispatch receiver',mesh)
    collection.objects.link(obj)
    bpy.context.view_layer.update()
    assert not mesh.validate() and len(collection.objects)==1 and not obj.modifiers
    assert min(p.area for p in mesh.polygons)>0
    file=output/'dispatch_receiver.glb'
    assert not file.exists()
    bpy.ops.export_scene.gltf(filepath=str(file),collection=name,export_format='GLB',
        export_yup=True,export_cameras=False,export_lights=False,export_animations=False)
    print('Exported',file.stat().st_size,'bytes')
