# Blender helper library for "Not A Fake Game" assets. Every part is UV-mapped onto one cell of the shared
# palette (art/palette_def.py), so all models share ONE texture + ONE shader in Godot (cheap draw calls).
import bpy, bmesh, math, sys
from mathutils import Matrix, Vector, Euler
sys.path.insert(0, '/workspace/not-a-fake-game/art')
from palette_def import uv as pal_uv
OUT = '/workspace/not-a-fake-game/project/assets/models/'
PARTS = []

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    PARTS.clear()

def _mat(loc, rot, scl):
    return Matrix.Translation(Vector(loc)) @ Euler([math.radians(a) for a in rot]).to_matrix().to_4x4() @ Matrix.Diagonal((*scl, 1.0))

def _finish(bm, col, smooth, name):
    uvl = bm.loops.layers.uv.verify()
    u = pal_uv(col)
    for f in bm.faces:
        f.smooth = smooth
        for l in f.loops:
            l[uvl].uv = u
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    PARTS.append(ob)
    return ob

def sphere(loc, r, col, scl=(1, 1, 1), rot=(0, 0, 0), seg=16, rings=10, smooth=True, cut_below=None, cut_above=None):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=r)
    if cut_below is not None:   # keep only verts with z >= cut_below*r (local, before transform)
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < cut_below * r - 1e-5], context='VERTS')
    if cut_above is not None:
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z > cut_above * r + 1e-5], context='VERTS')
    bmesh.ops.transform(bm, matrix=_mat(loc, rot, scl), verts=bm.verts)
    return _finish(bm, col, smooth, 'sph')

def cyl(loc, r1, r2, depth, col, rot=(0, 0, 0), scl=(1, 1, 1), seg=16, smooth=True, caps=True):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=caps, cap_tris=False, segments=seg, radius1=r1, radius2=r2, depth=depth)
    bmesh.ops.transform(bm, matrix=_mat(loc, rot, scl), verts=bm.verts)
    if smooth:  # keep caps flat-looking by marking cap faces flat
        ob = _finish(bm, col, True, 'cyl')
        for p in ob.data.polygons:
            if abs(p.normal.z) > 0.99 and rot == (0, 0, 0): p.use_smooth = False
        return ob
    return _finish(bm, col, False, 'cyl')

def box(loc, size, col, rot=(0, 0, 0), bevel=0.0, segs=2, smooth=False):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    if bevel > 0:
        bmesh.ops.bevel(bm, geom=list(bm.edges) + list(bm.verts), offset=bevel, segments=segs, profile=0.5, affect='EDGES')
    bmesh.ops.transform(bm, matrix=_mat(loc, rot, (1, 1, 1)), verts=bm.verts)
    return _finish(bm, col, smooth or bevel > 0, 'box')

def torus(loc, R, r, col, rot=(0, 0, 0), scl=(1, 1, 1), seg=20, rseg=8):
    bm = bmesh.new()
    verts = []
    for i in range(seg):
        a = 2 * math.pi * i / seg
        ring = []
        for j in range(rseg):
            b = 2 * math.pi * j / rseg
            ring.append(bm.verts.new(((R + r * math.cos(b)) * math.cos(a), (R + r * math.cos(b)) * math.sin(a), r * math.sin(b))))
        verts.append(ring)
    for i in range(seg):
        for j in range(rseg):
            bm.faces.new((verts[i][j], verts[(i + 1) % seg][j], verts[(i + 1) % seg][(j + 1) % rseg], verts[i][(j + 1) % rseg]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.transform(bm, matrix=_mat(loc, rot, scl), verts=bm.verts)
    return _finish(bm, col, True, 'tor')

def disc(loc, r, col, scl=(1, 1, 1), seg=16):
    bm = bmesh.new()
    bmesh.ops.create_circle(bm, cap_ends=True, segments=seg, radius=r)
    bmesh.ops.transform(bm, matrix=_mat(loc, (0, 0, 0), scl), verts=bm.verts)
    return _finish(bm, col, False, 'disc')

def lathe(profile, col, loc=(0, 0, 0), seg=16, smooth=True, scl=(1, 1, 1), rot=(0, 0, 0)):
    """profile: list of (radius, z) from bottom to top; closed with caps at ends if radius>0"""
    bm = bmesh.new()
    rings = []
    for (rad, z) in profile:
        rings.append([bm.verts.new((rad * math.cos(2 * math.pi * i / seg), rad * math.sin(2 * math.pi * i / seg), z)) for i in range(seg)])
    for k in range(len(rings) - 1):
        a, b = rings[k], rings[k + 1]
        for i in range(seg):
            bm.faces.new((a[i], a[(i + 1) % seg], b[(i + 1) % seg], b[i]))
    if profile[0][0] > 0: bm.faces.new(list(reversed(rings[0])))
    if profile[-1][0] > 0: bm.faces.new(rings[-1])
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.transform(bm, matrix=_mat(loc, rot, scl), verts=bm.verts)
    return _finish(bm, col, smooth, 'lathe')

def star(loc, r_out, r_in, depth, col, rot=(90, 0, 0), points=5):
    bm = bmesh.new()
    top, bot = [], []
    for i in range(points * 2):
        a = math.pi / 2 + math.pi * i / points
        rr = r_out if i % 2 == 0 else r_in
        top.append(bm.verts.new((rr * math.cos(a), rr * math.sin(a), depth / 2)))
        bot.append(bm.verts.new((rr * math.cos(a), rr * math.sin(a), -depth / 2)))
    bm.faces.new(top); bm.faces.new(list(reversed(bot)))
    n = len(top)
    for i in range(n):
        bm.faces.new((bot[i], bot[(i + 1) % n], top[(i + 1) % n], top[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.transform(bm, matrix=_mat(loc, rot, (1, 1, 1)), verts=bm.verts)
    return _finish(bm, col, False, 'star')

def export(name, parts=None):
    parts = parts or list(PARTS)
    bpy.ops.object.select_all(action='DESELECT')
    for p in parts: p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    ob.name = name; ob.data.name = name
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    kw = dict(filepath=OUT + name + '.glb', export_format='GLB', use_selection=True, export_apply=True,
              export_yup=True, export_texcoords=True, export_normals=True, export_materials='NONE')
    try:
        bpy.ops.export_scene.gltf(**kw, export_vertex_color='NONE')
    except TypeError:
        bpy.ops.export_scene.gltf(**kw)
    tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    print(f"EXPORTED {name}: {tris} tris")
    bpy.data.objects.remove(ob)
    PARTS.clear()
