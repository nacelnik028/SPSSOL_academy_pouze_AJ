"""Build both original PICO 4 Ultra controller meshes with Blender 5.1.

blender -b -t 2 -P tools/build_pico_ultra_controllers.py

The measurements below are in mm. Blender uses +X right, +Y towards the
thumb (Godot -Z), +Z towards the thumb surface (Godot +Y). The palm is at
the origin. Both GLBs carry their own legends and unscaled control pivots.
"""

from math import cos, pi, sin, sqrt
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

OUT = Path(__file__).resolve().parents[1] / "assets/models/xr"
MM = 0.001
TAU = 2 * pi

# The asymmetric sections describe the outside edge and the inside swell of
# the left controller. The right derives from the same sections with real
# mirrored vertices and outward winding. No negative scale reaches glTF.
# s, lateral centre, outer width, inner width, underside, face height, top curve
SECTIONS = [
    (-63, -3, 1.8, 1.8, -3, 1, 1.0),
    (-61, -3, 8, 8, -7, 6, 1.0),
    (-56, -3, 13, 13, -11, 10, 0.9),
    (-47, -3, 16, 15, -14, 13, 0.9),
    (-32, -2, 17, 16, -16, 15, 0.9),
    (-15, -1, 17, 16, -16, 18, 0.85),
    (-3, 0, 18, 17, -15, 21, 0.75),
    (6, 1, 21, 24, -12, 25, 0.58),
    (16, 2, 25, 32, -10, 25, 0.52),
    (28, 3, 29, 32, -11, 23, 0.48),
    (40, 3, 28, 29, -15, 20, 0.5),
    (51, 4, 23, 23, -16, 16, 0.55),
    (59, 5, 14, 14, -12, 10, 0.74),
    (63, 5, 6, 6, -6, 4, 0.9),
    (64, 5, 1.5, 1.5, -2, 1, 1.0),
]

GLYPHS = {
    "X": [[(-1, -1), (1, 1)], [(-1, 1), (1, -1)]],
    "Y": [[(-1, 1), (0, 0), (1, 1)], [(0, 0), (0, -1)]],
    "A": [[(-1, -1), (0, 1), (1, -1)], [(-0.62, -0.23), (0.62, -0.23)]],
    "B": [[(-0.79, -1), (-0.79, 1), (0.24, 1), (0.69, 0.76),
           (0.76, 0.48), (0.62, 0.17), (0.22, 0.02), (-0.79, 0.02)],
          [(0.22, 0.02), (0.76, -0.18), (0.9, -0.53), (0.73, -0.85),
           (0.27, -1), (-0.79, -1)]],
}


def srgb_channel(value):
    return value / 12.92 if value < 0.04045 else ((value + 0.055) / 1.055) ** 2.4


def material(name, rgb, roughness, metallic=0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    rgba = tuple(srgb_channel(int(rgb[i:i + 2], 16) / 255) for i in (0, 2, 4)) + (1,)
    mat.diffuse_color = rgba
    shader = next(node for node in mat.node_tree.nodes if node.type == "BSDF_PRINCIPLED")
    shader.inputs["Base Color"].default_value = rgba
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metallic
    return mat


def mesh(name, parent, vertices, faces, mat, smooth=True):
    data = bpy.data.meshes.new(name)
    data.from_pydata([tuple(MM * v for v in point) for point in vertices], [], faces)
    data.validate(verbose=False)
    data.update()
    data.materials.append(mat)
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    obj.parent = parent
    for polygon in data.polygons:
        polygon.use_smooth = smooth
    return obj


def pivot(name, parent=None, position=(0, 0, 0), normal=(0, 0, 1)):
    obj = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(obj)
    obj.parent = parent
    obj.location = Vector(position) * MM
    z = Vector(normal).normalized()
    x = Vector((1, 0, 0))
    if abs(x.dot(z)) > 0.8:
        x = Vector((0, 1, 0))
    y = z.cross(x).normalized()
    x = y.cross(z)
    obj.rotation_euler = Matrix((x, y, z)).transposed().to_euler()
    return obj


def rings(count, sides, cap=True):
    faces = []
    for row in range(count - 1):
        for col in range(sides):
            a = row * sides + col
            b = row * sides + (col + 1) % sides
            faces.append((a, b, b + sides, a + sides))
    if cap:
        faces.extend([tuple(reversed(range(sides))), tuple(range((count - 1) * sides, count * sides))])
    return faces


def interpolate(s):
    # Cubic Hermite interpolation with slopes in mm to keep shoulder and
    # finger recess smooth even where the rows are unevenly spaced.
    for index in range(len(SECTIONS) - 1):
        a, b = SECTIONS[index:index + 2]
        if a[0] <= s <= b[0]:
            before = SECTIONS[max(index - 1, 0)]
            after = SECTIONS[min(index + 2, len(SECTIONS) - 1)]
            span = b[0] - a[0]
            t = (s - a[0]) / span
            return tuple(
                (2*t**3 - 3*t*t + 1)*a[k]
                + (t**3 - 2*t*t + t)*span*(b[k]-before[k])/(b[0]-before[0])
                + (-2*t**3 + 3*t*t)*b[k]
                + (t**3 - t*t)*span*(after[k]-a[k])/(after[0]-a[0])
                for k in range(1, len(a))
            )
    raise ValueError(s)


def shell_vertex(s, angle, side, recess=0):
    centre, outer, inner, bottom, top, curve = interpolate(s)
    c, v = cos(angle), sin(angle)
    mid = bottom + 0.53 * (top - bottom)
    height = (top - mid) * v**curve if v >= 0 else (bottom - mid) * (-v)**0.8
    return (side * (centre + (inner if c > 0 else outer) * c - recess*c), s, mid + height - recess*v)


def face_height(x, s, side):
    centre, outer, inner, bottom, top, curve = interpolate(s)
    dx = x * side - centre
    radial = dx / (inner if dx >= 0 else outer)
    mid = bottom + 0.53 * (top - bottom)
    return mid + (top - mid) * max(0.0, 1.0 - radial * radial)**(curve / 2)


def face_pivot(name, parent, x, s, side, offset=0):
    h = face_height(x, s, side)
    dx = (face_height(x + 0.6, s, side) - face_height(x - 0.6, s, side)) / 1.2
    ds = (face_height(x, s + 0.6, side) - face_height(x, s - 0.6, side)) / 1.2
    return pivot(name, parent, (x, s, h + offset), (-dx, -ds, 1))


def make_shell(root, side, mats):
    # Two narrow seams are recessed in the shell itself. One continues into
    # the battery cover around the heel. No coincident decal polygons.
    seam_columns = (-0.26, pi + 0.26)
    angles = sorted(
        [TAU * index / 36 - 0.45 for index in range(36)]
        + [c + d for c in seam_columns for d in (-0.034, -0.012, 0.012, 0.034)]
    )
    rows = [a[0] + (b[0] - a[0]) * step / 2 for a, b in zip(SECTIONS, SECTIONS[1:]) for step in range(2)]
    rows.append(SECTIONS[-1][0])
    verts = [
        shell_vertex(s, angle, side, 0.32 if any(abs(angle - c) < 0.02 for c in seam_columns) else 0)
        for s in rows for angle in angles
    ]
    # The rings lie in XZ and advance in Y. Their outward winding is the
    # reverse of a lathe that advances in Z.
    faces = rings(len(rows), len(angles))
    if side > 0:
        faces = [f[::-1] for f in faces]
    shell = mesh("Shell", root, verts, faces, mats["porcelain"])
    shell.data.materials.append(mats["cover"])
    shell.data.materials.append(mats["seam"])
    for poly in shell.data.polygons:
        if len(poly.vertices) != 4:
            continue
        col = poly.index % len(angles)
        angle = angles[col]
        if any(abs(angle + 0.012 - c) < 0.002 for c in seam_columns):
            poly.material_index = 2
        elif angle > seam_columns[1] or angle < seam_columns[0]:
            poly.material_index = 1
    return shell


def lathe(name, parent, profile, mat, sides=20, offset=(0, 0, 0)):
    """A sequence of (rx, ry, height) from bottom to top."""
    ox, oy, oz = offset
    vertices = [
        (ox + rx * cos(TAU*i/sides), oy + ry * sin(TAU*i/sides), oz + h)
        for rx, ry, h in profile for i in range(sides)
    ]
    return mesh(name, parent, vertices, rings(len(profile), sides), mat)


def build_trigger(root, shell, side, mats):
    trigger = pivot("Trigger", root, (5*side, 43, -13.7), (0, 0.79, -0.61))
    sides = 24
    # Clear the entire sweep of the paddle around its hinge.
    cutter = lathe("Trigger opening", trigger, [(9.10,11.05,-6.8),(9.10,11.05,9.0)],
                   mats["porcelain"], sides, (0,5.05,0))
    opening = shell.modifiers.new("Trigger opening", "BOOLEAN")
    opening.object = cutter
    opening.operation = "DIFFERENCE"
    opening.solver = "EXACT"
    bpy.context.view_layer.objects.active = shell
    bpy.ops.object.modifier_apply(modifier=opening.name)
    bpy.data.objects.remove(cutter, do_unlink=True)
    # The visible bevel is a band on the moving cap itself.
    cap = lathe("Paddle", trigger, [(8.1,9.0,-1.3),(8.65,9.5,1.4),(8.55,9.1,3.8),
                                   (7.95,8.40,4.9),(6.85,7.25,5.85),(5.5,5.1,6.35)],
                mats["cover"], sides, (0,4.2,0))
    cap.data.materials.append(mats["seam"])
    for polygon in cap.data.polygons[3*sides:4*sides]:
        polygon.material_index = 1


def annulus(name, parent, profile, mat, sides=24):
    """A closed radial section: (radius, height) around the outside, then inside."""
    vertices = [(r*cos(TAU*i/sides), r*sin(TAU*i/sides), h) for r, h in profile for i in range(sides)]
    faces = rings(len(profile), sides, cap=False)
    base = (len(profile) - 1) * sides
    for i in range(sides):
        j = (i + 1) % sides
        faces.append((base+i, base+j, j, i))
    return mesh(name, parent, vertices, faces, mat)


def strokes(name, parent, paths, thickness, height, mat):
    verts = []
    faces = []
    for line in paths:
        for (ax, ay), (bx, by) in zip(line, line[1:]):
            length = sqrt((bx-ax)**2 + (by-ay)**2)
            dx, dy = (by-ay)*thickness/(2*length), (ax-bx)*thickness/(2*length)
            first = len(verts)
            verts.extend([(ax+dx, ay+dy, height), (bx+dx, by+dy, height),
                          (bx-dx, by-dy, height), (ax-dx, ay-dy, height)])
            faces.append((first, first+1, first+2, first+3))
        # Round the ends and joints so the glyphs stay readable at a glance.
        for x, y in line:
            first = len(verts)
            verts.extend([(x + thickness/2*cos(TAU*i/8), y + thickness/2*sin(TAU*i/8), height) for i in range(8)])
            faces.append(tuple(range(first, first+8)))
    return mesh(name, parent, verts, faces, mat, smooth=False)


def combine_static(objects, parent):
    """Consolidate stationary components into one primitive per material."""
    bpy.context.view_layer.update()
    verts, faces = [], []
    materials, face_styles = [], []
    to_local = parent.matrix_world.inverted()
    for obj in objects:
        transform = to_local @ obj.matrix_world
        offset = len(verts)
        verts.extend([(transform @ vertex.co) / MM for vertex in obj.data.vertices])
        for face in obj.data.polygons:
            faces.append(tuple(offset+idx for idx in face.vertices))
            mat = obj.data.materials[face.material_index]
            if mat not in materials:
                materials.append(mat)
            face_styles.append((materials.index(mat), face.use_smooth))
    body = mesh("Housing", parent, verts, faces, materials[0])
    for mat in materials[1:]:
        body.data.materials.append(mat)
    for face, (index, smooth) in zip(body.data.polygons, face_styles, strict=True):
        face.material_index = index
        face.use_smooth = smooth
    for obj in objects:
        bpy.data.objects.remove(obj, do_unlink=True)


def build_hand(left, mats):
    side = 1 if left else -1
    root = pivot("PicoUltraLeft" if left else "PicoUltraRight")
    shell = make_shell(root, side, mats)
    stationary = [shell]

    def fixed(obj):
        stationary.append(obj)

    # Joystick opens into a real dark collar. The cap surface slopes into a
    # shallow dish and the bevel carries a fine geometric grip edge.
    stick_at = face_pivot("StickSeat", root, -8*side, 40, side)
    fixed(annulus("StickCollar", stick_at, [(7.2,-1.7),(8.8,-0.2),(8.7,1.0),(7.5,1.45),
                                           (6.5,0.8),(6.4,-1.7)], mats["socket"]))
    stick = pivot("Stick", stick_at, (0, 0, -0.9))
    cap = lathe("StickCap", stick, [(3.8,3.8,0),(4.6,4.6,2.6),(4.1,4.1,5.5),(7.0,7.0,6.1),
                                   (8.6,8.6,7.1),(8.8,8.8,8.2),(8.5,8.5,9.0),
                                   (7.5,7.5,9.1),(5.9,5.9,8.6),(3.6,3.6,8.0),(0.4,0.4,7.9)],
                mats["rubber"], 40)
    for i in range(4*40, 6*40):
        if i % 2 == 0:
            cap.data.vertices[i].co *= 1.018

    for name, letter, x, s in [("PrimaryButton", "X" if left else "A", 10, 16),
                               ("SecondaryButton", "Y" if left else "B", 17, 32)]:
        seat = face_pivot(name+"Seat", root, x*side, s, side)
        fixed(annulus("ButtonCollar", seat, [(5.1,-0.9),(6.0,0.0),(5.95,0.9),(5.45,1.05),
                                            (5.15,0.7),(5.05,-0.8)], mats["socket"], 18))
        button = pivot(name, seat)
        lathe("Key", button, [(5.25,5.25,0.1),(5.35,5.35,1.4),(5.0,5.0,2.45),
                              (4.25,4.25,3.05),(3.4,3.4,3.12)], mats["keys"])
        paths = [[(x*2.35, y*2.65) for x,y in line] for line in GLYPHS[letter]]
        strokes("Legend_"+letter, button, paths, 0.70, 3.34, mats["legend"])

    for kind, x, s in [("Home", -12, 11), ("System", -18, 25)]:
        seat = face_pivot(kind+"Seat", root, x*side, s, side)
        fixed(annulus(kind+"Rim", seat, [(4.5,-1),(5.4,-0.2),(5.25,0.57),(4.5,0.45),(4.45,-1)],
                      mats["seam"], 18))
        fixed(lathe(kind, seat, [(4.7,4.7,-0.3),(4.85,4.85,0.26),(4.4,4.4,0.68)],
                    mats["porcelain"], 20))
        if kind == "Home":
            fixed(annulus("HomeRing", seat, [(2.55,0.87),(2.55,0.92),(1.92,0.92),(1.92,0.87)],
                          mats["home"], 24))
        elif left:
            fixed(strokes("MenuLines", seat, [[(-2.0,y),(2.0,y)] for y in (-1.2,0,1.2)],
                          0.40, 0.90, mats["seam"]))
        else:
            corners = [[(sx*1.9,sy*0.7),(sx*1.9,sy*1.55),(sx*0.9,sy*1.55)]
                       for sx in (-1,1) for sy in (-1,1)]
            fixed(strokes("CaptureIcon", seat, corners, 0.40, 0.90, mats["seam"]))

    led = face_pivot("StatusSeat", root, 3*side, 53, side)
    fixed(lathe("StatusLens", led, [(1.8,0.74,-0.5),(1.65,0.67,0.14),(1.45,0.55,0.24)],
                mats["socket"], 14))
    fixed(lathe("StatusDiffuser", led, [(1.0,0.37,0.27),(0.86,0.32,0.45)], mats["lens"], 12))

    build_trigger(root, shell, side, mats)

    # Side button under the middle finger, on the inside edge on both hands.
    grip_at = pivot("GripSeat", root, (19.8*side, -1, 3.1), (0.97*side,-0.23,-0.06))
    fixed(lathe("GripReveal", grip_at, [(11,7.35,-1.0),(11.3,7.5,0.35),(10.9,7.1,1.25)],
                mats["seam"], 24))
    grip = pivot("GripButton", grip_at)
    lathe("GripPaddle", grip, [(10.6,6.7,0.5),(10.75,6.85,1.36),(10.4,6.6,2.7),
                              (9.25,5.6,3.45),(7.35,4.35,3.7)], mats["cover"], 24)

    heel = pivot("LanyardSeat", root, (-2*side, -62.0, -2.5), (0,-0.85,-0.53))
    fixed(lathe("LanyardRecess", heel, [(3.4,2.0,-0.2),(3.35,1.9,0.35),(2.7,1.45,1.0)],
                mats["socket"], 16))
    fixed(lathe("LanyardBar", heel, [(0.6,1.8,0.62),(0.58,1.77,1.22)], mats["cover"], 12))
    combine_static(stationary, root)
    # Static locator empties were only needed to express their local frames.
    for obj in list(root.children):
        if obj.type == "EMPTY" and not obj.children:
            bpy.data.objects.remove(obj, do_unlink=True)
    return root


def export_hand(left):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.unit_settings.system = "METRIC"
    mats = {
        "porcelain": material("Porcelain", "dedee0", 0.63),
        "cover": material("RearAndPaddles", "d1d4d8", 0.72),
        "seam": material("PanelSeam", "9ca1a8", 0.76),
        "rubber": material("ThumbRubber", "272a31", 0.88),
        "keys": material("ActionKeys", "292b31", 0.31),
        "socket": material("Sockets", "3e4149", 0.48),
        "legend": material("Legends", "f9f8f4", 0.69),
        "lens": material("Indicator", "697680", 0.34),
        "home": material("HomeLeft" if left else "HomeRight", "b55c33" if left else "5342a2", 0.52),
    }
    root = build_hand(left, mats)
    OUT.mkdir(parents=True, exist_ok=True)
    path = OUT / ("pico_ultra_left.glb" if left else "pico_ultra_right.glb")
    bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", export_texcoords=False,
                              export_normals=True, export_materials="EXPORT", export_yup=True,
                              export_animations=False, export_cameras=False, export_lights=False)
    meshes = [obj for obj in bpy.data.objects if obj.type == "MESH"]
    for obj in meshes:
        obj.data.calc_loop_triangles()
    print(f"{root.name}: {sum(len(obj.data.loop_triangles) for obj in meshes)} triangles, {path.stat().st_size} bytes")


if __name__ == "__main__":
    export_hand(True)
    export_hand(False)
