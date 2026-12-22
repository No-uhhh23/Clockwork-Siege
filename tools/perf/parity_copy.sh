#!/bin/bash
# parity_copy.sh <git ref|WORK> <dst dir>: a scratch copy of the game whose effects follow game time, for parity.sh (two versions, number for number)
# (assets, bin and native in the copy are hard links to the repo: never write into them, replace the file)
R=$(cd "$(dirname "$0")/../.." && pwd); D=$2
if [ ! -d $D ]; then mkdir -p $D; cp -al $R/assets $R/data $R/scenes $R/shaders $R/bin $R/native $R/ksnative.gdextension $R/project.godot $R/icon.svg $R/icon.ico $R/icon.svg.import $D/; cp -r $R/.godot $D/.godot; fi
rm -rf $D/scripts $D/tests
if [ $1 = WORK ]; then cp -r $R/scripts $R/tests $D/; else git -C $R archive $1 scripts tests | tar x -C $D; fi
cp $R/tests/surge_fx_profile.gd $D/tests/
python3 - $D <<'P'
import sys,re
d=sys.argv[1]
import glob
for p in glob.glob(d+'/scripts/**/*.gd',recursive=True):
    s=open(p).read()
    if 'Time.get_ticks_msec()' in s: open(p,'w').write(s.replace('Time.get_ticks_msec()','(Engine.get_process_frames() * 16)'))
p=d+'/scripts/combat/ks.gd'; s=open(p).read().replace('var spread := true','var spread := false')
open(p,'w').write(s)
p=d+'/tests/surge_fx_profile.gd'; s=open(p).read(); s=s.replace('	G.paused = true\n','	while Engine.get_process_frames() < 200: await process_frame\n	G.paused = true\n	root.get_node("Sfx").quiet = true; root.get_node("Sfx").set_process(false); root.get_node("Music").set_process(false)\n',1)
s=s.replace('	for step in steps:\n		horde(n)\n','	for step in steps:\n		seed(step * 7 + 1); horde(n)\n		if step % 50 == 0:\n			var q := 0.0; var dd := 0.0; var hp := 0.0\n			for t in TW.list: dd += t.dmg_total + t.xp * 0.01 + t.res * 0.013\n			for e in E.list: hp += e.hp; q += e.x * 3.1 + e.z\n			for u in root.get_node("Units").list: hp += u.hp; q += u.x * 2.3 + u.z + u.yaw\n			var LT := root.get_node("Loot"); var cq := 0.0\n			for c in LT.coins: cq += c.x * 1.7 + c.y + c.z * 3.3 + c.v + c.st\n			print("PAR %d dmg %.6f hp %.6f pos %.6f shots %d kills %d rnd %d gold %.4f coins %d %.5f" % [step, dd, hp, q, C.projs.size(), B.stats.kills, randi(), LT.gold, LT.coins.size(), cq])\n',1)
s=s.replace('	print("SFX START")\n','	print("PAR start frame %d" % Engine.get_process_frames())\n	while Engine.get_process_frames() < 900: await process_frame\n	print("SFX START")\n',1)   # (the clock is the frame count: loader threads must not shift it)
s=s.replace('FR.want(null, KINDS)','var kk := KINDS.duplicate()\n	for k in kk:\n		FR.ready_now(k, "lo"); FR.ready_now(k, "hi")\n		var sp = E.defs[k].get("split")\n		if sp is Array: for q in sp: if not (q[0] in kk): kk.append(q[0])')
open(p,'w').write(s)
P
cd $D; godot --headless --import >/dev/null 2>&1
