#!/usr/bin/env python3
"""trace_copy.py <dst dir> <script.gd>...: a scratch copy of the game (scripts/ and tests/ of the working tree) in which every function of the
named scripts is timed, so tests/smooth_play.gd can name the functions that filled a long frame (its "in:" lines; times include what they call).
Run smooth_play in the copy. assets, data, shaders and bin are hard links: never write into them there."""
import os, re, shutil, subprocess, sys

repo = os.path.realpath(os.path.join(os.path.dirname(__file__), '..', '..'))
dst = sys.argv[1]
if not os.path.isdir(dst):
    os.makedirs(dst)
    for d in ['assets', 'data', 'scenes', 'shaders', 'bin', 'ksnative.gdextension', 'project.godot', 'icon.svg', 'icon.ico', 'icon.svg.import']:
        subprocess.check_call(['cp', '-al', f'{repo}/{d}', dst])
    subprocess.check_call(['cp', '-r', f'{repo}/.godot', dst])
for d in ['scripts', 'tests']:
    shutil.rmtree(f'{dst}/{d}', ignore_errors=True)
    shutil.copytree(f'{repo}/{d}', f'{dst}/{d}')
open(f'{dst}/scripts/ks_trace.gd', 'w').write('''extends Object
static var us := {}
static var n := {}
static var me := {}   # without what it called
static var at := PackedInt64Array()
static var ms := PackedInt64Array()
static func add(k: StringName, t0: int) -> void:
	var el := Time.get_ticks_usec() - t0; var own := el
	while at.size() and at[-1] >= t0: own -= ms[-1]; at.resize(at.size() - 1); ms.resize(ms.size() - 1)   # (what it called has just ended)
	at.append(t0); ms.append(el)
	if at.size() > 4000: at.clear(); ms.clear()
	us[k] = int(us.get(k, 0)) + el; n[k] = int(n.get(k, 0)) + 1; me[k] = int(me.get(k, 0)) + own
''')

HEAD = re.compile(r'^(static )?func (\w+)\(((?:[^()]|\((?:[^()]|\([^()]*\))*\))*)\)( -> ([\w.\[\], ]+))?:(.*)$')


def names(args):
    out, depth, cur = [], 0, ''
    for c in args + ',':
        depth += c in '([{'
        depth -= c in ')]}'
        if c == ',' and depth == 0:
            if cur.strip():
                out.append(re.match(r'\s*(\w+)', cur)[1])
            cur = ''
        else:
            cur += c
    return out


for f in sys.argv[2:]:
    lines = open(f'{repo}/{f}').read().split('\n')
    body_await = set()
    cur = None
    for l in lines:   # functions that wait can't be timed this way
        m = HEAD.match(l)
        if m:
            cur = m[2]
        if cur and re.search(r'\bawait\b', l):
            body_await.add(cur)
    out = ['']
    tag = os.path.basename(f)[:-3]
    for l in lines:
        m = HEAD.match(l)
        if not m or m[2] in body_await or m[2] in ('_init', '_get', '_set') or 'super(' in l:
            out.append(l)
            continue
        st, name, args, ret = m[1] or '', m[2], m[3], m[5]
        call = f'_tr_{name}({", ".join(names(args))})'
        out.append(f'{st}func {name}({args}){m[4] or ""}:')
        out.append('\tvar _tr0 := Time.get_ticks_usec()')
        if ret and ret.strip() != 'void':
            out += [f'\tvar _trr: {ret} = {call}' if ret.strip() != 'Variant' else f'\tvar _trr: Variant = {call}', f'\t_KsTrace.add(&"{tag}.{name}", _tr0)', '\treturn _trr']
        elif ret:
            out += [f'\t{call}', f'\t_KsTrace.add(&"{tag}.{name}", _tr0)']
        else:
            out += [f'\t@warning_ignore("untyped_declaration") var _trr = {call}', f'\t_KsTrace.add(&"{tag}.{name}", _tr0)', '\treturn _trr']
        out.append(f'{st}func _tr_{name}({args}){m[4] or ""}:{m[6]}')
    s = '\n'.join(out[1:])
    # after class_name / extends / the class's notes
    k = re.search(r'(?m)^extends .*$', s)
    at = k.end() if k else (re.search(r'(?m)^class_name .*$', s) or re.match('', s)).end()   # (a script may name no base)
    s = s[:at] + '\nconst _KsTrace := preload("res://scripts/ks_trace.gd")' + s[at:]
    open(f'{dst}/{f}', 'w').write(s)
