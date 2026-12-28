"""Check the documented Space shortcuts against this checkout."""
import re
from pathlib import Path

docs = '\n'.join(p.read_text() for p in [Path('README.md'), *Path('docs').glob('*.md')])
vimrc = Path('.vimrc').read_text()
keys = set(re.findall(r'(?m)^ *nnoremap (?:<silent> )?<leader>(\S+)', vimrc))
keys -= {'<Left>', '<Right>', '<Up>', '<Down>', '<leader>'}
keys |= {k + '?' for k in 'fGbcstP'}
documented = set(re.findall(r'`Space ([^\s`]+)`', docs))
documented.update(re.findall(r'(?m)^Space (\S+)$', docs))
documented.discard('Space')
assert keys == documented, (keys - documented, documented - keys)
