"""Audit visible content and add reviewed source-string translations.

Runtime uses Godot TranslationServer; English source remains readable in JSON.
This tool never translates IDs, save state, input actions, or asset identities.
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
FIELDS = {'name', 'role', 'title', 'description', 'text', 'offer', 'body', 'lines', 'quest_lines', 'lore'}
FILES = ['npcs', 'quests', 'side_quests', 'items', 'chapter_objects', 'expansion']
STABLE = {'map.north': ('N','北'), 'map.east': ('E','东'), 'map.south': ('S','南'), 'map.west': ('W','西')}

def visible(value, active=False):
    if isinstance(value, dict):
        for key, entry in value.items():
            yield from visible(entry, active or key in FIELDS)
    elif isinstance(value, list):
        for entry in value:
            yield from visible(entry, active)
    elif active and isinstance(value, str) and value and value not in {'leaf', 'star', 'sun'}:
        yield value

def content_strings():
    result = set()
    for name in FILES:
        result.update(visible(json.loads((ROOT / 'data' / (name + '.json')).read_text(encoding='utf-8'))))
    return sorted(result)

if __name__ == '__main__':
    import sys
    if '--apply' in sys.argv:
        pairs = {}
        for line in (ROOT/'tools/localization_pairs.txt').read_text(encoding='utf-8').splitlines():
            if not line or line.startswith('#'): continue
            source, target = line.split(' => ', 1)
            source, target = source.replace('\\n','\n'), target.replace('\\n','\n')
            if source in pairs and pairs[source] != target:
                raise ValueError('Conflicting translation: '+source)
            pairs[source] = target
        for code in ['en','zh_CN']:
            path = ROOT/'data/locales'/f'{code}.json'
            catalog = json.loads(path.read_text(encoding='utf-8'))
            catalog.update({key: key if code=='en' else value for key,value in pairs.items()})
            catalog.update({key: value[0 if code=='en' else 1] for key,value in STABLE.items()})
            # Key identities must never become map direction labels.
            for letter in ['N','E','S','W']: catalog.pop(letter,None)
            if code == 'en':
                # Noto Sans SC uses full-width curly apostrophe glyphs. Keep
                # readable English punctuation without changing source keys.
                catalog = {key: value.replace('\u2019', "'").replace('\u2018', "'")
                           for key, value in catalog.items()}
            path.write_text(json.dumps(catalog,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    zh = json.loads((ROOT / 'data/locales/zh_CN.json').read_text(encoding='utf-8'))
    for value in content_strings():
        if value not in zh:
            print(json.dumps(value, ensure_ascii=False))
