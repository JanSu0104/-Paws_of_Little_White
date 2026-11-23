#!/usr/bin/env python3
"""离线穷举：从 s1_01 走完所有可能的选择路径，算出每个路径终点的真实结局。

不是引擎自检的一部分（19 万条路径在 GDScript 里太慢），用来回答一个问题：
「9 种结局是不是真的都打得到」。改完 data/ 里的 flag 与门槛再跑一次即可。
"""
import json, glob, re, sys
from functools import lru_cache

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


def apply(base_state, effects, extra_flags=()):
    vars_, heart, flags = dict(base_state[0]), base_state[1], set(base_state[2])
    for k, v in effects.get('vars', {}).items():
        vars_[k] = max(0, min(100, vars_.get(k, 0) + v))
    heart = max(0, min(100, heart + effects.get('npc', {}).get('heart', 0)))
    flags |= set(effects.get('flags_add', []))
    flags -= set(effects.get('flags_remove', []))
    flags |= set(extra_flags)
    return (tuple(sorted(vars_.items())), heart, frozenset(flags))


def on_enter_flags(state):
    """镜像 SceneController 的进场景变体：条件成立就附带该变体的 flags_add。"""
    out = []
    for name, var in SCENES.get(state[3], {}).get('variants', {}).items():
        cond = var.get('condition', '')
        ok = True
        for part in ([cond] if ' && ' not in cond else cond.split(' && ')):
            part = part.strip()
            m = re.match(r'npc\.heart (>=|<) (\d+)', part)
            if m:
                ok &= evaluate(state[1], m.group(1) + m.group(2))
                continue
            if part.startswith('flags.'):
                ok &= (part[6:] in state[2]) if not part.startswith('flags.!') else (part[7:] not in state[2])
                continue
            m = re.match(r'vars\.(\w+) (>=|<) (\d+)', part)
            if m:
                vals = dict(state[0])
                ok &= evaluate(vals.get(m.group(1), 0), m.group(2) + m.group(3))
                continue
            ok = False
        if ok:
            out += var.get('effects', {}).get('flags_add', [])
    return out


hits = {}
leaves = 0
lows = {}


def walk(sid, state, depth=0):
    global leaves
    scene = SCENES[sid]
    state = apply(state, {}, on_enter_flags((state[0], state[1], state[2], sid)))
    choices = scene.get('choices', [])
    if not choices:
        nxt = scene.get('next', '')
        if nxt in ('', 'ending_demo'):
            record(state); return
        if nxt in SCENES:
            if depth > 200: return
            walk(nxt, state, depth + 1)
        return
    for c in choices:
        nxt = c.get('next', '')
        if c.get('condition') and not gate_ok(state, c['condition']):
            record(apply(state, {})); continue
        nxt_state = apply(state, c.get('effects', {}))
        if nxt in ('', 'ending_demo'):
            record(nxt_state)
        elif nxt in SCENES:
            walk(nxt, nxt_state, depth + 1)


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


def record(state):
    global leaves
    leaves += 1
    v = dict(state[0])
    # 最低值决定 death 能不能真打到：判定是 health<=0 或 stamina<=0。
    for key in ('health', 'stamina'):
        lows[key] = min(lows.get(key, 999), v.get(key, 0))
    e = judge(set(state[2]), dict(state[0]), state[1])
    hits.setdefault(e, []).append(state)


for sid in list(SCENES):
    if sid != 's1_01':
        continue
walk('s1_01', (tuple(sorted(BASE.items())), 0, frozenset()))

print('路径终点数:', leaves)
print('可达结局 %d/%d:' % (len(hits), len(ENDINGS)), sorted(hits))
missing = [e['id'] for e in ENDINGS if e['id'] not in hits]
print('不可达:', missing or '无')
for e in ENDINGS:
    if e['id'] in hits:
        print('  %-14s %d 条路径' % (e['id'], len(hits[e['id']])))
print('最低值:', {k: v for k, v in sorted(lows.items()) if k in ('health', 'stamina')})
sys.exit(1 if missing else 0)
