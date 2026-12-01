#!/usr/bin/env python3
"""离线穷举：从 s1_01 走完所有可能的选择路径，算出每个路径终点的真实结局。

不是引擎自检的一部分（19 万条路径在 GDScript 里太慢），用来回答一个问题：
「9 种结局是不是真的都打得到」。改完 data/ 里的 flag 与门槛再跑一次即可。
"""
import argparse
import glob
import json
import re
from pathlib import Path

SCENES = {}
for p in glob.glob('data/scenes/act*/*.json'):
    d = json.load(open(p))
    SCENES[d['id']] = d

ENDINGS = sorted(json.load(open('data/endings.json'))['endings'], key=lambda e: -e['priority'])
BASE = {'stamina': 70, 'health': 100, 'trust': 10, 'wild': 30}
OPS = {'>=': 2, '<=': 2, '==': 2, '!=': 2, '>': 1, '<': 1}


def evaluate(value, cond):
    op = next((o for o in OPS if cond.startswith(o)), None)
    if op is None:
        return False
    rhs = int(cond[len(op):])
    return {'>=': value >= rhs, '<=': value <= rhs, '==': value == rhs,
            '!=': value != rhs, '>': value > rhs, '<': value < rhs}[op]


def judge(flags, vars_, heart):
    if vars_['health'] <= 0 or vars_['stamina'] <= 0:
        return 'death'
    for e in ENDINGS:
        if e['id'] == 'death':
            continue
        c = e.get('conditions', {})
        if any(f not in flags for f in c.get('flags_required', [])):
            continue
        if any(f in flags for f in c.get('flags_forbidden', [])):
            continue
        if all(evaluate(vars_.get(k, 0) if k not in ('heart',) else heart, cond)
               for k, cond in c.get('vars', {}).items()):
            return e['id']
    return 'survivor'


def apply(base_state, effects):
    vars_, heart, flags = dict(base_state[0]), base_state[1], set(base_state[2])
    for k, v in effects.get('vars', {}).items():
        vars_[k] = max(0, min(100, vars_.get(k, 0) + v))
    heart = max(0, min(100, heart + effects.get('npc', {}).get('heart', 0)))
    flags |= set(effects.get('flags_add', []))
    flags -= set(effects.get('flags_remove', []))
    return (tuple(sorted(vars_.items())), heart, frozenset(flags))


hits = {}
routes = {}
lows = {}


def walk(sid, state, route=(), visited=()):
    if sid in visited:
        raise ValueError(f'场景循环: {" -> ".join((*visited, sid))}')
    scene = SCENES[sid]
    for variant in scene.get('variants', {}).values():
        if gate_ok(state, variant.get('condition', '')):
            flags = variant.get('effects', {}).get('flags_add', [])
            state = apply(state, {'flags_add': flags})
    choices = [
        choice for choice in scene.get('choices', [])
        if not choice.get('condition') or gate_ok(state, choice['condition'])
    ]
    if not choices and not scene.get('next'):
        raise ValueError(f'{sid} 无可用选项，也没有下一幕，路线: {route}')
    for index, choice in enumerate(choices or [{'next': scene['next']}]):
        nxt = choice.get('next', '')
        next_state = apply(state, choice.get('effects', {}))
        next_route = (*route, {'scene': sid, 'choice': index}) if choices else route
        values = dict(next_state[0])
        if values['health'] <= 0 or values['stamina'] <= 0 or nxt in ('', 'ending_demo'):
            record(next_state, next_route)
        else:
            walk(nxt, next_state, next_route, (*visited, sid))


def gate_ok(state, cond):
    for part in cond.split(' && '):
        part = part.strip()
        m = re.match(r'flags\.!?(.*)', part)
        if m:
            want = part.startswith('flags.!')
            if (m.group(1) in state[2]) == want:
                return False
            continue
        m = re.match(r'(?:npc\.heart|vars\.(\w+)) *(>=|<=|==|!=|>|<) *(\d+)', part)
        if not m:
            return False
        val = state[1] if part.startswith('npc') else dict(state[0]).get(m.group(1) or 'heart', 0)
        if not evaluate(val, m.group(2) + m.group(3)):
            return False
    return True


def record(state, route):
    v = dict(state[0])
    # 最低值决定 death 能不能真打到：判定是 health<=0 或 stamina<=0。
    for key in ('health', 'stamina'):
        lows[key] = min(lows.get(key, 999), v.get(key, 0))
    e = judge(set(state[2]), dict(state[0]), state[1])
    hits[e] = hits.get(e, 0) + 1
    routes.setdefault(e, route)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--routes', type=Path, help='将每个可达结局的一条实际选项路线写入 JSON')
    args = parser.parse_args()
    walk('s1_01', (tuple(sorted(BASE.items())), 0, frozenset()))

    print('路径终点数:', sum(hits.values()))
    print('可达结局 %d/%d:' % (len(hits), len(ENDINGS)), sorted(hits))
    missing = {e['id'] for e in ENDINGS} - hits.keys()
    print('不可达:', sorted(missing) or '无')
    for ending in ENDINGS:
        if ending['id'] in hits:
            print('  %-14s %d 条路径' % (ending['id'], hits[ending['id']]))
    print('终点最低值:', lows)
    if args.routes:
        args.routes.write_text(json.dumps(routes, indent=2) + '\n', encoding='utf-8')
    failed = bool(missing - {'death'})
    print('RESULT', 'FAIL' if failed else 'PASS')
    return int(failed)


if __name__ == '__main__':
    raise SystemExit(main())
