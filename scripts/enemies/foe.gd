class_name Foe
extends KsFoe
## One foe on the field (V6.2's enemy object, Enemies.spawn, game.js 12290-12360), with V6.2's field names in snake_case.
## Every field has its starting value (V6.2 batch 46 "one shape"): a fresh Foe is a freshly spawned one.
## Combat / Towers / Captain / Bosses read and write these directly.
## The fields the C++ steps read (life, statuses, traits, castle, body, crowd, gait) are KsFoe's: native/src/ks_rec.h lists them with
## their starting values. Here are only the ones GDScript alone uses. What some of KsFoe's mean:
##   s: distance along the path
##   hide: hidden-part bits (plates broken off...)
##   bombed: towers a kite already bombed (keys)
##   dist: distance walked (drives legs / wheels in the shader)
##   spawn_t: 0..1 pop-in
##   cdx: Crowd: the push still to apply (eased in over steps)
##   lod: distance mesh drawn last frame (0 full, 1, 2)
##   _len: Enemies.render: size_len(size), cached while size is _len_sz

var titan := false
var dread := false
var relic := false
var rush := false
var swarm := false            # one of Game.swarm's
var lead := false             # it comes for the captain (Game.swarm: a hunter, or a swarm's leader)
var bar_name := ""
var wave_idx := 0
var lk := 1.0               # lean-horde share this foe stands for (rewards x1/lk)
var gold := -1.0

# life
var cap_pool := -1.0
var cap_at := 0.0
var cap_fx := 0.0
var leak_dmg := 1.0

# statuses (written by Combat, ticked by Enemies.update)
var void_t := 0.0
var void_at := 0.0
var lodge_acc := 0.0
var lodge_t := 0.0
var decay_t := 0.0
var webbed := false
var tags := 0
var ignore_block := false
var rewind_n := 0
var knock_dmg_src: Variant = null
var fx_val := 0.0

# traits
var tk_fx := 0.0
var regen_dummy := 0.0

# the castle
var siege_t := 2.0
var sg := 0                  # Siege director bits (1 reached the walls, 2 came near, 4 came close)

# body / locomotion
# flung by the captain's hammer
var fl_d := 1.0
var fl_r := 0.0
# a boss's own state (Bosses)
var boss_state: Variant = null
var _siege := false   # attacks towers / the captain in pass 3 (Enemies._cache_def)

func visible_to(detect: bool) -> bool:
	return detect or not smoke or reveal_t > 0.0
