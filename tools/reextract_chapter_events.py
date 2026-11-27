"""Re-extract selected chapters of events.json with the current decode_campaign.event().

Only the named chapters are replaced; every other chapter (for example the separately verified
chapters 1-9) is kept byte-for-byte. The decoder's file-writing steps are not executed: only its
header (asset source, readers) and the event() definition run. The previous events.json is copied
to the backup path first.

usage: python tools/reextract_chapter_events.py 10-30 --backup local_private/analysis/.../events.before.json
"""
from pathlib import Path
import argparse, json, shutil, sys

ROOT = Path(__file__).resolve().parents[1]


def load_event_function():
    source = (ROOT / 'decode_campaign.py').read_text(encoding='utf-8')
    header = source.split('# Preserve')[0]
    start = source.index('def number(b):')
    stop = source.index('EVENTS={str(n):event(n)')
    namespace = {'__file__': str(ROOT / 'decode_campaign.py'), '__name__': 'decode_campaign_events'}
    sys.path.insert(0, str(ROOT))
    exec(compile(header + '\n' + source[start:stop], str(ROOT / 'decode_campaign.py'), 'exec'), namespace)
    return namespace['event'], namespace['CHAPTERS']


def parse_range(text):
    chapters = set()
    for part in text.split(','):
        if '-' in part:
            low, high = part.split('-')
            chapters.update(range(int(low), int(high) + 1))
        else:
            chapters.add(int(part))
    return sorted(chapters)


def dialogue_count(nodes):
    return sum(1 for node in nodes if node.get('type') == 'dialogue')


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('chapters')
    parser.add_argument('--backup', required=True)
    parser.add_argument('--dry-run', action='store_true')
    args = parser.parse_args()
    event, known = load_event_function()
    target = ROOT / 'events.json'
    events = json.loads(target.read_text(encoding='utf-8'))
    report = []
    for chapter in parse_range(args.chapters):
        if chapter not in known:
            raise SystemExit(f'chapter {chapter} has no EVENT file')
        before = events.get(str(chapter), {})
        after = event(chapter)
        report.append({
            'chapter': chapter,
            'begin': [len(before.get('begin', [])), len(after['begin'])],
            'complete_dialogue': [dialogue_count(before.get('complete', [])), dialogue_count(after['complete'])],
            'section_dialogue': {name: [dialogue_count(before.get('sections', {}).get(name, [])), dialogue_count(nodes)]
                                 for name, nodes in after['sections'].items()},
        })
        events[str(chapter)] = after
    print(json.dumps(report, ensure_ascii=False, indent=1))
    if args.dry_run:
        return
    backup = Path(args.backup)
    backup.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(target, backup)
    target.write_text(json.dumps(events, ensure_ascii=False, separators=(',', ':')), encoding='utf-8')
    print(f'REEXTRACTED {args.chapters} -> events.json (backup {backup})')


if __name__ == '__main__':
    main()
