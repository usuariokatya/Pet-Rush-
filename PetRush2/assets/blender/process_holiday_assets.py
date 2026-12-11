import bpy
import bmesh
import math
import os
import sys
import mathutils
import shutil

# Usage:
# blender --background --python process_holiday_assets.py -- <repo_root>
argv = sys.argv
argv = argv[argv.index("--") + 1:] if "--" in argv else []
REPO = argv[0] if argv else os.getcwd()
INCOMING = os.path.join(REPO, "PetRush2/assets/blender/incoming/assets-kaykit-3d-props/assets/kaykit/holiday-bits-1.0/Assets/fbx(unity)")
EXPORTS = os.path.join(REPO, "PetRush2/assets/blender/exports")
PREVIEWS = os.path.join(EXPORTS, "previews")
TEXTURES = os.path.join(EXPORTS, "textures")
os.makedirs(EXPORTS, exist_ok=True)
os.makedirs(PREVIEWS, exist_ok=True)
os.makedirs(TEXTURES, exist_ok=True)
TEXTURE_SRC = os.path.join(REPO, "PetRush2/assets/blender/incoming/assets-kaykit-3d-props/assets/kaykit/holiday-bits-1.0/Assets/fbx(unity)/holiday_bits_texture.png")
TEXTURE_DST = os.path.join(TEXTURES, "holiday_bits_texture.png")

# (output_name, source_fbx, target_max_dim_studs, max_tris)
# target_max_dim_studs is the desired max dimension in Roblox studs (approx). 
# We scale uniformly so the object's max dimension equals this.
ASSETS = [
    ("christmas_tree_decorated", "christmas_tree_decorated.fbx", 10.0, 3000),  # raised: 1500 deteriorated shape
    ("present_red", "present_A_red.fbx", 2.5, 800),
    ("present_green", "present_B_green.fbx", 2.0, 800),
    ("snowman", "snowman_B.fbx", 5.0, 1200),
    ("candycane_large", "candycane_large.fbx", 4.0, 800),
    ("lantern", "lantern_decorated.fbx", 3.5, 1200),
    ("gingerbread_house", "gingerbread_house_decorated.fbx", 10.0, 3000),  # raised: preserve silhouette
    ("train_locomotive", "train_locomotive.fbx", 4.5, 1500),
    ("gingerbread_man", "gingerbread_man.fbx", 2.5, 800),
    ("snowball_pile", "snowball_pile.fbx", 3.0, 800),
]


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def import_fbx(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=path)
    return [o for o in bpy.data.objects if o not in before]


def keep_only_meshes(objs):
    # delete non-mesh imported objects (cameras/lights/empties) after unparenting meshes
    meshes = [o for o in objs if o.type == 'MESH']
    non_mesh = [o for o in objs if o.type != 'MESH']
    # keep mesh objects; if none, try convert? (unlikely)
    for o in non_mesh:
        bpy.data.objects.remove(o, do_unlink=True)
    return meshes


def apply_transforms(objs):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)


def join_meshes(meshes, name):
    bpy.ops.object.select_all(action='DESELECT')
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes) > 1:
        bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    obj.name = name
    return obj


def remove_materials(obj):
    # Intentionally unused: we KEEP materials/UVs for atlas texture.
    obj.data.materials.clear()


def tri_count(obj):
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.faces.ensure_lookup_table()
    n = sum(1 + max(0, len(f.verts) - 3) for f in bm.faces)
    bm.free()
    return n


def decimate_to_limit(obj, max_tris):
    n = tri_count(obj)
    if n <= max_tris:
        return n
    ratio = max(0.05, min(1.0, max_tris / float(n)))
    mod = obj.modifiers.new(name="Decimate", type='DECIMATE')
    mod.ratio = ratio
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=mod.name)
    # if still over (sometimes), try one more pass
    n2 = tri_count(obj)
    if n2 > max_tris:
        ratio2 = max(0.05, min(1.0, (max_tris / float(n2)) * 0.95))
        mod2 = obj.modifiers.new(name="Decimate2", type='DECIMATE')
        mod2.ratio = ratio2
        bpy.ops.object.modifier_apply(modifier=mod2.name)
    return tri_count(obj)


def set_origin_bottom_center(obj):
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.origin_set(type='ORIGIN_GEOMETRY', center='BOUNDS')
    # move so bottom sits at Z=0 and centered on XY
    bpy.context.view_layer.update()
    bbox = [obj.matrix_world @ mathutils.Vector(c) for c in obj.bound_box]
    minz = min(v.z for v in bbox)
    minx = (min(v.x for v in bbox) + max(v.x for v in bbox)) / 2
    miny = (min(v.y for v in bbox) + max(v.y for v in bbox)) / 2
    obj.location.x -= minx
    obj.location.y -= miny
    obj.location.z -= minz
    bpy.ops.object.transform_apply(location=True, rotation=False, scale=False)


def uniform_scale_to_max_dim(obj, target):
    bpy.context.view_layer.update()
    dims = obj.dimensions
    max_dim = max(dims.x, dims.y, dims.z)
    if max_dim <= 0:
        return 1.0
    s = target / max_dim
    obj.scale = (s, s, s)
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return s


def ensure_texture_exported():
    # Copy atlas texture to exports/textures for manual import in Studio.
    # FBX uses filename-only texture reference (no absolute machine-local paths).
    if os.path.exists(TEXTURE_SRC):
        if (not os.path.exists(TEXTURE_DST)) or (os.path.getsize(TEXTURE_DST) != os.path.getsize(TEXTURE_SRC)):
            shutil.copy2(TEXTURE_SRC, TEXTURE_DST)
        return TEXTURE_DST
    return None


def repoint_image_paths():
    """Make texture references portable for export.

    FBX exporters can bake absolute image paths into the FBX. To avoid leaking
    local machine paths (repo is public), force filename-only references.
    """
    for img in bpy.data.images:
        if not img:
            continue
        name = os.path.basename(img.filepath) if img.filepath else (img.name or "")
        if 'holiday_bits_texture' in name:
            # Filename-only (no absolute machine-local path).
            img.filepath = 'holiday_bits_texture.png'
            try:
                img.filepath_raw = 'holiday_bits_texture.png'
            except Exception:
                pass
            # Do not reload from disk path; keep already-loaded image data.


def ensure_face_orientation_outside(obj):
    # recalc normals outside
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode='OBJECT')


def export_fbx(obj, path):
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.export_scene.fbx(
        filepath=path,
        use_selection=True,
        object_types={'MESH'},
        apply_scale_options='FBX_SCALE_ALL',
        bake_space_transform=True,
        add_leaf_bones=False,
        use_armature_deform_only=True,
        mesh_smooth_type='OFF',
        use_mesh_modifiers=True,
        path_mode='STRIP',
        embed_textures=False,
        axis_forward='-Z',
        axis_up='Y',
    )


def setup_preview_scene(obj):
    # camera
    cam_data = bpy.data.cameras.new("PreviewCam")
    cam_data.lens = 50
    cam_obj = bpy.data.objects.new("PreviewCam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    bpy.context.scene.camera = cam_obj

    # frame object
    bpy.context.view_layer.update()
    dims = obj.dimensions
    center = mathutils.Vector((0, 0, dims.z / 2))
    max_dim = max(dims.x, dims.y, dims.z, 1)
    dist = max_dim * 2.2
    cam_obj.location = (dist * 0.9, -dist * 1.1, dims.z * 0.7 + max_dim * 0.4)
    direction = center - cam_obj.location
    rot_quat = direction.to_track_quat('-Z', 'Y')
    cam_obj.rotation_euler = rot_quat.to_euler()

    # lights
    sun = bpy.data.lights.new(name="Sun", type='SUN')
    sun.energy = 3.0
    sun_obj = bpy.data.objects.new(name="Sun", object_data=sun)
    sun_obj.rotation_euler = (math.radians(50), math.radians(20), math.radians(35))
    bpy.context.collection.objects.link(sun_obj)

    fill = bpy.data.lights.new(name="Fill", type='AREA')
    fill.energy = 150
    fill_obj = bpy.data.objects.new(name="Fill", object_data=fill)
    fill_obj.location = (-dist, dist * 0.5, dist)
    fill_obj.rotation_euler = (math.radians(60), 0, math.radians(-45))
    bpy.context.collection.objects.link(fill_obj)

    # world background
    world = bpy.context.scene.world or bpy.data.worlds.new("World")
    bpy.context.scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get('Background')
    if bg:
        bg.inputs[0].default_value = (0.85, 0.9, 0.95, 1)
        bg.inputs[1].default_value = 1.0

    # render settings
    scene = bpy.context.scene
    scene.render.engine = 'BLENDER_EEVEE'
    scene.render.resolution_x = 512
    scene.render.resolution_y = 512
    scene.render.film_transparent = False
    scene.render.image_settings.file_format = 'PNG'


def render_preview(path):
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


ensure_texture_exported()
results = []
for out_name, src_name, target_dim, max_tris in ASSETS:
    src = os.path.join(INCOMING, src_name)
    if not os.path.exists(src):
        results.append((out_name, 'MISSING', src))
        continue
    clear_scene()
    imported = import_fbx(src)
    meshes = keep_only_meshes(imported)
    if not meshes:
        results.append((out_name, 'NO_MESH', src))
        continue
    apply_transforms(meshes)
    obj = join_meshes(meshes, out_name)
    # remove existing materials to keep simple/neutral (Roblox will use its own/material)
    # but keep UVs; removing materials is optional - safer to keep for preview? 
    # We'll keep materials for preview but it doesn't affect FBX geometry.
    ensure_face_orientation_outside(obj)
    before = tri_count(obj)
    after = decimate_to_limit(obj, max_tris)
    scale = uniform_scale_to_max_dim(obj, target_dim)
    set_origin_bottom_center(obj)

    out_fbx = os.path.join(EXPORTS, out_name + ".fbx")
    out_png = os.path.join(PREVIEWS, out_name + ".png")
    repoint_image_paths()
    export_fbx(obj, out_fbx)

    # preview render
    setup_preview_scene(obj)
    # Keep original materials/textures so preview reflects real colors.
    render_preview(out_png)

    dims = obj.dimensions
    results.append((out_name, 'OK', out_fbx, out_png, before, after, (dims.x, dims.y, dims.z)))

print('RESULTS_START')
for r in results:
    print(r)
print('RESULTS_END')
