"""Writes the 56 app icons into Android: colour resources, adaptive icon files and one
<activity-alias> per icon in AndroidManifest.xml (between the ICONS markers).
Run after `flutter test tool/render_icons_test.dart`.  Usage: python tool/make_icon_aliases.py"""
import json, os, re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RES = os.path.join(ROOT, 'android', 'app', 'src', 'main', 'res')
MANIFEST = os.path.join(ROOT, 'android', 'app', 'src', 'main', 'AndroidManifest.xml')
spec = json.load(open(os.path.join(ROOT, 'assets', 'icons', 'icons.json'), encoding='utf-8'))
pics = [p['id'] for p in spec['pictures']]
bgs = spec['backgrounds']
default = f"{spec['default']['picture']}_{spec['default']['background']}"

os.makedirs(os.path.join(RES, 'values'), exist_ok=True)
with open(os.path.join(RES, 'values', 'icon_colors.xml'), 'w', encoding='utf-8') as f:
    f.write('<?xml version="1.0" encoding="utf-8"?>\n<!-- Made by tool/make_icon_aliases.py -->\n<resources>\n')
    for name, value in bgs.items():
        f.write(f'    <color name="icon_bg_{name}">{value}</color>\n')
    f.write('</resources>\n')

adaptive = os.path.join(RES, 'mipmap-anydpi-v26')
os.makedirs(adaptive, exist_ok=True)
for p in pics:
    for b in bgs:
        with open(os.path.join(adaptive, f'ic_{p}_{b}.xml'), 'w', encoding='utf-8') as f:
            f.write('<?xml version="1.0" encoding="utf-8"?>\n'
                    '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
                    f'    <background android:drawable="@color/icon_bg_{b}"/>\n'
                    f'    <foreground android:drawable="@drawable/ic_fg_{p}"/>\n'
                    '</adaptive-icon>\n')

aliases = []
for p in pics:
    for b in bgs:
        icon = f'{p}_{b}'
        aliases.append(
            f'        <activity-alias\n'
            f'            android:name=".Icon_{icon}"\n'
            f'            android:targetActivity=".MainActivity"\n'
            f'            android:icon="@mipmap/ic_{icon}"\n'
            f'            android:label="Takzo"\n'
            f'            android:enabled="{"true" if icon == default else "false"}"\n'
            f'            android:exported="true">\n'
            f'            <intent-filter>\n'
            f'                <action android:name="android.intent.action.MAIN"/>\n'
            f'                <category android:name="android.intent.category.LAUNCHER"/>\n'
            f'            </intent-filter>\n'
            f'        </activity-alias>')

m = open(MANIFEST, encoding='utf-8').read()
block = '        <!-- ICONS START: made by tool/make_icon_aliases.py, do not edit by hand -->\n' + '\n'.join(aliases) + '\n        <!-- ICONS END -->'
if '<!-- ICONS START' in m:
    m = re.sub(r' *<!-- ICONS START.*?<!-- ICONS END -->', block, m, flags=re.S)
else:
    m = m.replace('        <receiver', block + '\n        <receiver', 1)
open(MANIFEST, 'w', encoding='utf-8').write(m)
print(f'{len(aliases)} icons written. Default: {default}')
