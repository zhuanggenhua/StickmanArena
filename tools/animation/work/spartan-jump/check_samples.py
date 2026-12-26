"""Read-only verification of both original-player facings in the baked preview."""
import base64
import io
import json
import math
import sys
from PIL import Image


def inspect(data):
    body = data['body']
    width, height, zoom, base = body['binding']['viewport']
    for facing, sign in [('r', 1), ('l', -1)]:
        for i, row in enumerate(data['rows']):
            frame = row['id']
            joints = data['poses'][row['index']]['joints']
            encoded = body['images'][body[facing][i + 1]].split(',', 1)[1]
            with Image.open(io.BytesIO(base64.b64decode(encoded))) as im:
                assert im.size == (width, height)
                x, y = joints['right'][2]
                u, v = joints['spear'][0]
                theta = math.atan2(v - y, u - x)

                def sample(d):
                    px = int(width / 2 + zoom * sign * (x + d * math.cos(theta)))
                    py = int(base + zoom * (y + d * math.sin(theta)))
                    return im.getpixel((px, py))

                label = f'{facing} F{frame:03}'
                # On sheet 2 the shaft core is brown. The arm is black. Check
                # BOTH directions: pole visible outside, original palm inside.
                r, g, b, a = sample(0)
                assert a > 230 and max(r, g, b) < 45, f'{label}: buried fist'
                # The 58% grip maps to x=509 in sheet_2 (2 texels/unit).
                # Wood spans x=259..744, followed by the black ferrule rim.
                for d in range(-123, 117):
                    if abs(d) < 7:
                        continue
                    r, g, b, a = sample(d)
                    assert a > 230 and r > 80 and r > g > b, f'{label}: obstructed shaft at {d}'
                # Local inspection of the final visible pixels, excluding knee
                # and spear. At F081-83 the rear toe must still be off the floor.
                for name in ['legR', 'legL']:
                    ax, ay = joints[name][2]
                    cx = round(width / 2 + zoom * ax * sign)
                    cy = round(base + zoom * ay)
                    radius = int(zoom * 12)
                    box = (cx - radius, cy - radius, cx + radius, cy + radius + 1)
                    alpha = im.crop(box).getchannel('A').point(lambda k: 255 if k >= 128 else 0)
                    bounds = alpha.getbbox()
                    assert bounds, f'{label}: missing {name}'
                    floor = (box[1] + bounds[3] - base) / zoom - data['height'][i] * data['modelPerHeight']
                    raised = 31 <= frame < 81 or (name == 'legL' and 81 <= frame < 84)
                    assert (floor < -1 if raised else abs(floor) <= 1), f'{label}: {name} floor {floor}'
    print('84 x 2 rendered poses: fist, pole core and both soles verified')


if __name__ == '__main__':
    inspect(json.load(sys.stdin))
