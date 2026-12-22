"""Splits assets/illustrations/loading-rickshaw.svg into layers that Flutter can move one by one.
CSS animations in the file are dropped; CSS rotate() + transform-origin become real SVG transforms.
Usage: python tool/split_loading_svg.py"""
import copy, os, re
import xml.etree.ElementTree as ET

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, 'assets', 'illustrations', 'loading-rickshaw.svg')
OUT = os.path.join(ROOT, 'assets', 'illustrations', 'loading')
NS = 'http://www.w3.org/2000/svg'
ET.register_namespace('', NS)


def fix_css(e):
    """style="transform-origin: 213px 226px; transform: rotate(-41.3deg)" -> transform="rotate(-41.3 213 226)"."""
    for el in e.iter():
        st = el.attrib.get('style')
        if not st:
            continue
        rot = re.search(r'transform:\s*rotate\(([-\d.]+)deg\)', st)
        org = re.search(r'transform-origin:\s*([-\d.]+)px\s+([-\d.]+)px', st)
        if rot and org:
            t = f'rotate({rot.group(1)} {org.group(1)} {org.group(2)})'
            el.set('transform', (el.attrib.get('transform', '') + ' ' + t).strip())
        del el.attrib['style']


def write(name, children):
    svg = ET.Element(f'{{{NS}}}svg', {'width': '390', 'height': '500', 'viewBox': '0 0 390 500'})
    for c in children:
        svg.append(c)
    os.makedirs(OUT, exist_ok=True)
    ET.ElementTree(svg).write(os.path.join(OUT, name + '.svg'), encoding='unicode')


root = ET.parse(SRC).getroot()
kids = list(root)
sun_outer, sun_inner, city_far, city_near, ground1, ground2, road, ride = kids
for k in kids:
    fix_css(k)

write('sun_outer', [sun_outer])
write('sun_inner', [sun_inner])
write('city_far', [city_far])
write('city_near', [city_near])
write('ground', [ground1, ground2])
write('road', [road])

# Rickshaw: body without wheels, and the two wheels on their own (they spin).
outer = ride[0]  # <g transform="translate(6 44)">
wheels = [g for g in list(outer) if g.tag.endswith('g') and g is not outer[0]]
body = copy.deepcopy(outer)
for w in list(body)[1:]:
    body.remove(w)
write('rickshaw', [body])
for i, w in enumerate(wheels):
    holder = ET.Element(f'{{{NS}}}g', {'transform': 'translate(6 44)'})
    holder.append(w)
    write(f'wheel_{i}', [holder])
print('layers written to', OUT, '- wheels:', len(wheels))
