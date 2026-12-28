"""Check the documented Space shortcuts against this checkout."""
import re
from pathlib import Path

docs = '\n'.join(p.read_text() for p in [Path('README.md'), *Path('docs').glob('*.md')])
vimrc = Path('.vimrc').read_text()
keys = set(re.findall(r'(?m)^ *nnoremap (?:<silent> )?<leader>(\S+)', vimrc))
keys.discard("<leader>")
documented = set(re.findall(r'`Space ([^\s`]+)`', docs))
documented.update(re.findall(r'(?m)^Space (\S+)$', docs))
documented.discard('Space')
assert keys == documented, (keys - documented, documented - keys)

# Include non-leader and Visual mappings. Check the generated page for each topic.
keyboard = Path('docs/keyboard.md').read_text()
for row in Path('src/mappings.tsv').read_text().splitlines():
    if not row or row.startswith('#'):
        continue
    group, binding, label = row.split('\t')
    assert binding in vimrc
    key = re.split(r' +', binding)[1]
    if key in ('<silent>', '<expr>'):
        key = binding.split()[2]
    pretty = key.replace('<leader>', 'Space ').strip()
    if binding.startswith('v'):
        label += ' (Visual)'
    assert f'| `{pretty}` | {label} |' in keyboard
    page = vimrc.split(f"let s:help_pages['{group[0]}'] = [", 1)[1].split('\\ ]', 1)[0]
    assert label.replace("'", "''") in page

# A later command! with the same name silently replaces an existing action.
commands = re.findall(r'^command! .*?\b(CorporateSafe\w+)\b', vimrc, re.M)
assert len(commands) == len(set(commands)), 'Duplicate CorporateSafe command'

# Every palette action and generated CorporateSafe command must exist.
defined = set(re.findall(r'^command! .*?\b(CorporateSafe\w+)\b', vimrc, re.M))
palette = Path('src/interactive.vim').read_text()
actions = set(re.findall(r"'(CorporateSafe\w+)'\]", palette))
actions.update(re.findall(r':(CorporateSafe\w+)<CR>', Path('src/mappings.tsv').read_text()))
assert actions and not actions - defined, actions - defined
