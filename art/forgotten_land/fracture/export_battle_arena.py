"""The original Arena at game scale, Blender 5.3.0.

blender -b -t 5 --factory-startup --python-exit-code 1 -P art/forgotten_land/fracture/export_battle_arena.py -- --out <empty/path/amphitheatre.glb>
"""
import argparse
import ast
import json
from math import cos, sin, tau
from pathlib import Path
import shutil
import struct
import sys
from tempfile import TemporaryDirectory

import bmesh
import bpy
from mathutils.bvhtree import BVHTree

HERE = Path(__file__).resolve().parent
RADIUS = 12.3
FLOOR = "Faded sun dial"


def build_scene():
    # Run through construction only. Never save a .blend, render the miniature
    # or write to the art source directory.
    src = HERE / "arena.py"
    tree = ast.parse(src.read_text(encoding="utf-8-sig"), filename=str(src))
    for i, statement in enumerate(tree.body):
        if isinstance(statement, ast.Assign) and ast.unparse(statement.targets[0]) == "prefs":
            tree.body = tree.body[:i]
            break
    else:
        raise RuntimeError("Cannot find the end of arena construction")
    for node in ast.walk(tree):
        if isinstance(node, ast.Call) and ast.unparse(node.func).startswith("bpy.ops."):
            raise ValueError("Check changed arena builder before export")
    sys.dont_write_bytecode = True
    scope = {"__file__":str(src), "__name__":"__main__"}
    exec(compile(tree, str(src), "exec"),scope)
    return scope["S"]


def bake_sand(scene, path):
    # Render in plan view, including the original rings, relief, scuffs and
    # long shadows. Only their impressions should intersect the combat plane.
    camera = scene.camera
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = RADIUS * 2
    camera.location = (0,0,30)
    camera.rotation_euler = (0,0,0)
    scene.cycles.device = "CPU"
    scene.cycles.samples = 10
    scene.cycles.use_auto_tile = True
    scene.cycles.tile_size = 512
    scene.render.resolution_x = scene.render.resolution_y = 1536
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.compression = 85
    scene.render.image_settings.color_mode = "RGB"
    scene.render.filepath = str(path)
    for obj in scene.objects:
        if obj.type == "MESH":
            obj.visible_camera = obj.name == FLOOR
    if "FINISHED" not in bpy.ops.render.render(write_still=True):
        raise RuntimeError("Sand bake failed")


def material(name, emission=False, texture=None):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    surface = nodes.get("Principled BSDF")
    if texture:
        source = nodes.new("ShaderNodeTexImage")
        source.image = bpy.data.images.load(str(texture))
        source.extension = "EXTEND"
    else:
        source = nodes.new("ShaderNodeVertexColor")
        source.layer_name = "Color"
    surface.inputs["Roughness"].default_value = .88
    mat.node_tree.links.new(source.outputs[0], surface.inputs["Base Color"])
    if emission:
        surface.inputs["Emission Color"].default_value = (1,.36,.084,1)
        surface.inputs["Emission Strength"].default_value = 1.15
    return mat


def keep_faces(obj, keep):
    mesh = obj.data
    edit = bmesh.new()
    edit.from_mesh(mesh)
    bmesh.ops.delete(edit, geom=[f for f in edit.faces if not keep(f)], context="FACES")
    edit.to_mesh(mesh)
    edit.free()
    mesh.update()


def prepare(scene, texture):
    floor = scene.objects[FLOOR]
    # The first pole in arena.py is the actual 144-sided drum. Remove
    # the surface ornament solids once baked so footsteps don't clip.
    keep_faces(floor, lambda f: max(v.index for v in f.verts) < 288)
    assert len(floor.data.vertices) == 288
    top = [v.co for v in floor.data.vertices if abs(v.co.z)<1e-5]
    assert len(top)==144 and all(abs(p.length-RADIUS)<1e-4 for p in top)
    floor.name = "ArenaSand"
    floor.data.materials.clear()
    floor.data.materials.append(material("M_Sand", texture=texture))
    uv = floor.data.uv_layers.new()
    for loop in floor.data.loops:
        co = floor.data.vertices[loop.vertex_index].co
        uv.data[loop.index].uv = (.5 + co.x/(2*RADIUS), .5 + co.y/(2*RADIUS))
    sets = {"Masonry":[], "Flame":[], "Hills":[]}
    for obj in list(scene.objects):
        if obj.type != "MESH" or obj.name == "Ash on the wind":
            bpy.data.objects.remove(obj, do_unlink=True)
            continue
        obj.visible_camera = True
        if obj == floor:
            continue
        if obj.name == "A cloud break and the distant hills":
            keep_faces(obj, lambda f: obj.data.materials[f.material_index].name != "Daybreak")
        for mod in list(obj.modifiers):
            if mod.type == "BEVEL":
                if obj.name.startswith(("Gallery","Stone terraces")):
                    mod.segments = 1
                else:
                    obj.modifiers.remove(mod)
    return floor, sets


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args(sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else [])
    out = args.out.resolve()
    if not bpy.app.background or out.suffix != ".glb" or out.exists():
        raise RuntimeError("Specify a new .glb path and run Blender in background mode")
    scene = build_scene()
    with TemporaryDirectory() as work:
        texture = Path(work)/"sand.png"
        bake_sand(scene,texture)
        floor, sets = prepare(scene,texture)
        export(scene, floor, sets, Path(work)/"arena.glb", out)


def mesh_parts(scene, floor, sets):
    # Keep the stage groups independently addressable for Godot. Sample a
    # short ambient cone in actual geometry rather than a screen-space ramp.
    bpy.context.view_layer.update()
    deps = bpy.context.evaluated_depsgraph_get()
    points, faces = [], []
    for obj in list(scene.objects):
        evaluated = obj.evaluated_get(deps)
        mesh = evaluated.data
        start = len(points)
        points.extend(v.co.copy() for v in mesh.vertices)
        for poly in mesh.polygons:
            if poly.area < 1e-8:
                continue
            indices = tuple(start+i for i in poly.vertices)
            faces.append(indices)
            if obj == floor:
                continue
            mat = mesh.materials[poly.material_index]
            group = "Masonry"
            color = mat.diffuse_color[:3]
            if mat.name.startswith("Rock haze"):
                group = "Hills"
                color = [(1,.61,.39),(.93,.415,.229),(.69,.237,.119)][int(mat.name[-1])]
            elif mat.name == "Blaze":
                group = "Flame"
            sets[group].append((indices, color, poly.normal.copy(), poly.center.copy()))
    tree = BVHTree.FromPolygons(points, faces)
    for obj in list(scene.objects):
        if obj != floor:
            bpy.data.objects.remove(obj, do_unlink=True)
    for name, polygons in sets.items():
        coords, corners, tones, ids = [], [], [], {}
        for indices, color, normal, center in polygons:
            if normal.length_squared < 1e-8:
                continue
            corners.append([])
            tangent = normal.orthogonal().normalized()
            bitangent = normal.cross(tangent)
            for index in indices:
                if index not in ids:
                    ids[index] = len(coords)
                    coords.append(points[index])
                corners[-1].append(ids[index])
                strength = 1.
                if name == "Masonry":
                    sample = points[index].lerp(center,.13) + normal*.018
                    obscured = 0.
                    for j in range(6):
                        a = tau*j/6
                        ray = normal*.62 + (cos(a)*tangent + sin(a)*bitangent)*.785
                        dist = tree.ray_cast(sample, ray, 1.7)[3]
                        if dist is not None:
                            obscured += 1-dist/1.7
                    strength = (.88+.16*normal.z)*(1-.105*obscured)
                tones.extend((min(1., max(.002,c*strength)) for c in color))
                tones.append(1.)
        obj_mesh = bpy.data.meshes.new(name)
        obj_mesh.from_pydata(coords, [], corners)
        obj_mesh.update()
        color_layer = obj_mesh.color_attributes.new(name="Color",type="BYTE_COLOR",domain="CORNER")
        color_layer.data.foreach_set("color",tones)
        obj_mesh.materials.append(material("M_"+name, emission=name=="Flame"))
        part = bpy.data.objects.new(name,obj_mesh)
        scene.collection.objects.link(part)
        print(name,len(obj_mesh.loop_triangles),flush=True)


def export(scene, floor, sets, stage, out):
    mesh_parts(scene,floor,sets)
    bpy.context.view_layer.update()
    if "FINISHED" not in bpy.ops.export_scene.gltf(
            filepath=str(stage), export_format="GLB", export_cameras=False, export_yup=True,
            export_lights=False, export_animations=False, export_vertex_color="ACTIVE",
            export_image_format="AUTO", export_all_vertex_colors=False):
        raise RuntimeError("GLB export failed")
    with stage.open("rb") as data:
        magic, version, total, length, chunk = struct.unpack("<4sIII4s",data.read(20))
        assert magic == b"glTF" and version == 2 and chunk == b"JSON"
        info = json.loads(data.read(length))
        assert "cameras" not in info and len(info["meshes"]) == 4
        assert len(info["images"]) == 1 and "bufferView" in info["images"][0]
        assert info["images"][0]["mimeType"] == "image/png"
        for mesh in info["meshes"]:
            attrs = mesh["primitives"][0]["attributes"]
            assert "TEXCOORD_0" in attrs or "COLOR_0" in attrs
        print("Exported",total,"bytes", [(m["name"],len(m["primitives"])) for m in info["meshes"]])
    out.parent.mkdir(parents=True,exist_ok=True)
    with stage.open("rb") as src, out.open("xb") as dst:
        shutil.copyfileobj(src,dst)


if __name__ == "__main__":
    main()
