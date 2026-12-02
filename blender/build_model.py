"""Build an original workshop module and save editable BLEND and GLB."""
import sys
from pathlib import Path
import bpy

destination, theme = sys.argv[sys.argv.index("--") + 1:]
out = Path(destination).resolve()
palette = {"cedar": (0.43, 0.23, 0.11, 1), "sandstone": (0.67, 0.51, 0.32, 1), "brick": (0.52, 0.16, 0.09, 1)}
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.unit_settings.system = "METRIC"

def material(name, color, roughness):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.diffuse_color = color
    pbr = mat.node_tree.nodes.get("Principled BSDF")
    pbr.inputs["Base Color"].default_value = color
    pbr.inputs["Roughness"].default_value = roughness
    return mat

def box(name, at, dimensions, mat, rotate=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=at)
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = dimensions
    obj.rotation_euler.y = rotate
    obj.data.materials.append(mat)
    return obj

walls = material("WorkshopFacade",palette[theme],0.8)
trim = material("PaleTrim",(0.59,0.56,0.46,1),0.7)
roof = material("StandingSeamRoof",(0.12,0.14,0.15,1),0.44)
floor = material("WorkshopFloor",(0.26,0.18,0.12,1),0.83)
box("Floor",(0,0,0.08),(7.2,4.8,0.16),floor)
for side in (-1,1):
    box(f"Side_{side}",(side*3.55,0,1.48),(0.16,4.8,2.8),walls)
    box(f"Roof_{side}",(side*1.87,0,3.32),(4.1,5.42,0.11),roof,side*0.32)
box("Rear",(0,2.38,1.48),(7.2,0.16,2.8),walls)
for label,x,width in (("Left",-2.85,1.5),("Pier",-0.55,1.1),("Right",2.7,1.8)):
    box("Front"+label,(x,-2.38,1.48),(width,0.16,2.8),walls)
box("DoorHeader",(-1.8,-2.38,2.54),(1.4,0.16,0.68),trim)
box("Sill",(0.90,-2.39,0.56),(1.80,0.19,0.96),walls)
box("WindowLintel",(0.90,-2.39,2.62),(1.80,0.18,0.52),trim)
for x in (0.05,0.9,1.78):
    box("WindowMullion",(x,-2.44,1.67),(0.10,0.12,1.32),trim)
for x in (-2.48,-1.12):
    box("DoorJamb",(x,-2.47,1.17),(0.09,0.13,2.06),trim)
box("InteriorBench",(-2.27,1.17,0.78),(1.75,0.63,0.13),floor)
out.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.save_as_mainfile(filepath=str(out / "model.blend"))
bpy.ops.export_scene.gltf(filepath=str(out / "model.glb"), export_format="GLB")
print(f"BLENDER_PASS objects={len(bpy.context.scene.objects)} theme={theme}")

