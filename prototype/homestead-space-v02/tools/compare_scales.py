"""Read both prototypes without running or modifying V1; standard library only."""
import ast
import hashlib
import json
import math
from pathlib import Path
import re

V2 = Path(__file__).resolve().parent.parent
V1 = V2.parent / 'local-passage'


def constant(file, name):
    source = file.read_text(encoding='utf-8')
    match = re.search(r'^const ' + re.escape(name) + r'\s*:=\s*(.+)$', source, re.M)
    if not match:
        raise ValueError('Constant missing: ' + name)
    text = re.sub(r'Vector2\(([-\d. ]+),\s*([-\d. ]+)\)', r'(\1,\2)', match[1])
    text = re.sub(r'Rect2\(([^)]+)\)', r'(\1)', text)
    return ast.literal_eval(text)


def project(point):
    x, y = point
    return x - .26 * y, .18 * x + .72 * y


def area(poly):
    return abs(sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(poly, poly[1:] + poly[:1]))) / 2


def inside(p, poly):
    x, y = p
    result = False
    for a, b in zip(poly, poly[1:] + poly[:1]):
        if (a[1] > y) != (b[1] > y) and x < (b[0] - a[0]) * (y - a[1]) / (b[1] - a[1]) + a[0]:
            result = not result
    return result


def segment_distance(p, a, b):
    dx, dy = b[0] - a[0], b[1] - a[1]
    t = max(0, min(1, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / (dx * dx + dy * dy)))
    return math.hypot(p[0] - a[0] - t * dx, p[1] - a[1] - t * dy)


def metrics(yard, rect, gaps):
    x, y, w, h = rect
    projected_yard = [project(p) for p in yard]
    house = [project(p) for p in [(x, y), (x + w, y), (x + w, y + h), (x, y + h)]]
    edges = [(a, b) for i, (a, b) in enumerate(zip(projected_yard, projected_yard[1:] + projected_yard[:1])) if i not in gaps]
    house_edges = list(zip(house, house[1:] + house[:1]))
    step = 3.0
    count = 0
    px = min(p[0] for p in projected_yard) + step / 2
    while px < max(p[0] for p in projected_yard):
        py = min(p[1] for p in projected_yard) + step / 2
        while py < max(p[1] for p in projected_yard):
            point = px, py
            if inside(point, projected_yard) and not inside(point, house):
                if all(segment_distance(point, a, b) > 14 for a, b in edges) and all(segment_distance(point, a, b) > 9 for a, b in house_edges):
                    count += 1
            py += step
        px += step
    # 14 = wall half-thickness 5 + feet radius 9; conservative near segment ends.
    return dict(outer_bbox_ground=[max(p[i] for p in yard) - min(p[i] for p in yard) for i in (0, 1)], courtyard_area_ground=area(yard), house_rect_ground=[w, h], house_area_ground=w * h, geometric_open_area_ground=area(yard) - w * h, approximate_standable_area_ground=round(count * step * step / .7668), sample_pitch_projected_px=step)


def run():
    old_source = V1 / 'scripts/main.gd'
    new_source = V2 / 'scripts/layout.gd'
    a = metrics(constant(old_source, 'HOME_YARD'), constant(old_source, 'HOME_RECT'), [4])
    b = metrics(constant(new_source, 'HOME_YARD'), constant(new_source, 'HOME_RECT'), constant(new_source, 'HOME_GAPS'))
    old_result = json.loads((V1 / 'evidence/behavior-tests.json').read_text(encoding='utf-8'))
    new_result = json.loads((V2 / 'evidence/behavior-tests.json').read_text(encoding='utf-8'))
    a['village_round_trip'] = next(c['details'] for c in old_result['checks'] if c['test'] == 'home_grand_market_round_trip')
    b['village_round_trip'] = next(c['details'] for c in new_result['checks'] if c['test'] == 'V2_home_grand_market_round_trip')
    b['production_round_trip'] = next(c['details'] for c in new_result['checks'] if c['test'] == 'V2_home_farm_animal_round_trip')
    identical = {name: (V1 / 'scripts' / name).read_bytes() == (V2 / 'scripts' / name).read_bytes() for name in ['actor.gd', 'geometry.gd', 'prop.gd', 'tree.gd']}
    baseline = json.loads((V2 / 'evidence/v1-baseline.json').read_text(encoding='utf-8'))
    root = V2.parent.parent
    changed = [p for p, value in baseline['files'].items() if hashlib.sha256((root / p).read_bytes()).hexdigest() != value]
    assert not changed, 'V1 changed: ' + str(changed)
    result = dict(V1=a, V2=b, identical_control_scripts=identical, actor_feet_diameter_px=18, actor_speed_px_s=155, default_follow_zoom=1.10, V1_hashes_unchanged=len(baseline['files']), method='Ground area by shoelace; conservative standable feet-center estimate by 3px projected sampling, wall half-width5 + feet radius9; not physical meters or frozen specs. No V1 files were written.')
    (V2 / 'evidence/scale-comparison.json').write_text(json.dumps(result, ensure_ascii=False, indent=2), encoding='utf-8')
    print(json.dumps(result, ensure_ascii=False, indent=2))


if __name__ == '__main__':
    run()
