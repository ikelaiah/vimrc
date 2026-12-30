"""Stage the existing Markdown for DocSprout and verify the published files."""
import argparse
import hashlib
from html.parser import HTMLParser
import json
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
from urllib.parse import unquote, urlsplit
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
REPO = 'https://github.com/ikelaiah/vimrc'
VERSION = (ROOT / 'VERSION').read_text().strip()


class Links(HTMLParser):
    def __init__(self, path):
        super().__init__()
        self.ids = set()
        self.urls = []
        self.styles = set()
        self.in_picker = False
        self.labels = set()
        self.feed(path.read_text(encoding='utf-8'))
        self.close()

    def handle_starttag(self, tag, attrs):
        if tag == 'select':
            self.in_picker = dict(attrs).get('id') == 'visual-theme'
        elif tag == 'option' and self.in_picker:
            self.styles.add(dict(attrs).get('value'))
        for key, value in attrs:
            if key == 'id':
                self.ids.add(value)
            elif key in ('href', 'src') and value:
                self.urls.append(value)

    def handle_endtag(self, tag):
        if tag == 'select':
            self.in_picker = False

    def handle_data(self, data):
        self.labels.add(data.strip())


def verify(site):
    pages = {p: Links(p) for p in site.glob('*.html')}
    if site / 'index.html' not in pages:
        raise ValueError('Missing home page')
    home = pages[site / 'index.html']
    if 'assets/banner.jpg' not in home.urls or 'installation.html' not in home.urls:
        raise ValueError('Missing homepage banner or installation link')
    cards = {'Explore legacy code', 'Learn a new repository', 'Plugin-free', 'Corporate-safe'}
    if cards - home.labels:
        raise ValueError(f'Missing Vim homepage cards: {sorted(cards - home.labels)}')
    defaults = {'Pascal-ready', 'KaTeX', 'Mathematics renders locally.', 'Made for FP and Lazarus docs.'}
    if defaults & home.labels:
        raise ValueError('Unexpected DocSprout promotional content on homepage')
    for path, page in pages.items():
        if not {'classic', 'paper', 'e-ink', 'glassmorphic'} <= page.styles:
            raise ValueError(f'{path.name}: incomplete theme selector')
        for url in page.urls:
            link = urlsplit(url)
            if link.scheme or link.netloc:
                continue
            dest = (site / unquote(link.path)).resolve() if link.path else path
            if not dest.is_relative_to(site) or not dest.is_file() or (
                link.fragment and (dest not in pages or unquote(link.fragment) not in pages[dest].ids)
            ):
                raise ValueError(f'{path.name}: broken link {url}')
    data = (site / 'assets/search-data.js').read_text(encoding='utf-8')
    entries = json.loads(data.split('=', 1)[1].strip().rstrip(';'))['entries']
    indexed = {entry['url'].split('#')[0] for entry in entries if entry['text']}
    if indexed != {path.name for path in pages}:
        raise ValueError('Search index does not match rendered pages')
    print(f'Checked links, anchors and search for {len(pages)} pages')


def stage(source, work, version):
    docs = work / 'docs'
    shutil.copytree(source / 'docs', docs)
    shutil.copytree(source / 'assets', docs / 'assets')
    # Keep tagged content and use the current site's branding for earlier editions.
    if source != ROOT:
        config = docs / 'docsprout.json'
        tagged = json.loads(config.read_text(encoding='utf-8'))
        current = json.loads((ROOT / 'docs/docsprout.json').read_text(encoding='utf-8'))
        if version == '3.2.1':
            tagged.update(theme=current['theme'], homepage=current['homepage'])
        tagged['banner'] = current['banner']
        config.write_text(json.dumps(tagged), encoding='utf-8')
        shutil.copy(ROOT / 'assets/docs-banner.jpg', docs / 'assets')
    shutil.copy(source / 'CHANGELOG.md', docs / 'releases.md')
    # The README banner and badges depend on remote services.
    readme = (source / 'README.md').read_text(encoding='utf-8')
    intro = readme.index('<!-- guide-intro -->') + len('<!-- guide-intro -->')
    readme = readme.splitlines()[0] + '\n\n' + readme[intro:]
    readme = readme.replace('(assets/', '(docs/assets/').replace('(CHANGELOG.md)', '(docs/releases.md)')
    readme = readme.replace('(LICENSE)', f'({REPO}/blob/v{version}/LICENSE)')
    (work / 'README.md').write_text(readme, encoding='utf-8')
    home = docs / "start.md"
    with home.open("a", encoding="utf-8") as page:
        page.write(f"\n[Permanent link to version {version}](https://ikelaiah.github.io/vimrc/{version}/)\n")
    for path in docs.glob('*.md'):
        text = path.read_text(encoding='utf-8').replace('(../assets/', '(assets/')
        text = text.replace('(starter.vim)', f'({REPO}/releases/download/v{version}/starter.vim)')
        if path.name == 'learning-a-codebase.md':
            text = text.replace(f'({REPO}/releases/latest)',
                                f'({REPO}/releases/download/v{version}/corporate-safe-vim-{version}.zip)')
        text = text.replace(f'({REPO}/releases/latest)', f'({REPO}/releases/tag/v{version})')
        path.write_text(text, encoding='utf-8')


def build(source, version, site, archive=None):
    with tempfile.TemporaryDirectory() as temp:
        work = Path(temp)
        stage(source, work, version)
        subprocess.run(['docsprout', 'check'], cwd=work, check=True)
        args = ['docsprout', 'build', '--release', version]
        if archive:
            args.extend(['--offline-archive', archive])
        subprocess.run(args, cwd=work, check=True)
        output = work / 'build/docs-site'
        verify(output)
        (output / ".docsprout-site").unlink(missing_ok=True)
        if archive:
            with ZipFile(archive) as bundle:
                for path in output.rglob('*'):
                    if path.is_file():
                        entry = f'docsprout-docs-{version}/{path.relative_to(output).as_posix()}'
                        if bundle.read(entry) != path.read_bytes():
                            raise ValueError(f'Archive mismatch: {entry}')
        shutil.copytree(output, site)


def history(pages):
    tags = subprocess.check_output(['git', 'tag', '--merged', 'HEAD'], cwd=ROOT, text=True)
    for tag in tags.splitlines():
        if not re.fullmatch(r'v\d+\.\d+\.\d+', tag) or tag == 'v' + VERSION:
            continue
        if tuple(map(int, tag[1:].split('.'))) < (3, 2, 1):
            continue
        # Read tagged content only. Never run a previous release's scripts.
        with tempfile.TemporaryDirectory() as temp:
            source = Path(temp)
            archive = source / 'snapshot.zip'
            subprocess.run(['git', 'archive', '--format=zip', '-o', archive, tag,
                            'docs', 'assets', 'README.md', 'CHANGELOG.md'], cwd=ROOT, check=True)
            with ZipFile(archive) as snapshot:
                snapshot.extractall(source)
            build(source, tag[1:], pages / tag[1:])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--history', action='store_true', help='Include tagged documentation on Pages')
    args = parser.parse_args()
    pages = ROOT / 'build-temp/pages'
    if pages.exists():
        shutil.rmtree(pages)
    archive = ROOT / f'dist/corporate-safe-vim-docs-{VERSION}.zip'
    sums = archive.parent / 'SHA256SUMS'
    lines = sums.read_text().splitlines()
    build(ROOT, VERSION, pages, archive)
    files = list(pages.iterdir())
    snapshot = pages / VERSION
    snapshot.mkdir()
    for path in files:
        if path.is_dir():
            shutil.copytree(path, snapshot / path.name)
        else:
            shutil.copy(path, snapshot)
    if args.history:
        history(pages)
    lines = [line for line in lines if not line.endswith('  ' + archive.name)]
    lines.append(hashlib.sha256(archive.read_bytes()).hexdigest() + '  ' + archive.name)
    sums.write_text('\n'.join(lines) + '\n')


if __name__ == '__main__':
    main()
