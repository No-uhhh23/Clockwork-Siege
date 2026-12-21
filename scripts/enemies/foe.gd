class_name Foe
extends RefCounted
## One foe on the field (V6.2's enemy object, Enemies.spawn, game.js 12290-12360), with V6.2's field names in snake_case.
## Every field has its starting value here (V6.2 batch 46 "one shape"): a fresh Foe is a freshly spawned one.
## Combat / Towers / Captain / Bosses read and write these directly.

var uid := 0
var id := ""
var def: Dictionary = {}
var size := "M"
var path: GamePath
var s := 0.0                # distance along the path
var lane := 0.0
var lane0 := 0.0
var alive := true
var boss := false
var warlord := false
var brute := false
var titan := false
var dread := false
var relic := false
var heart_boss := 0
var rush := false
var bar_name := ""
var scale := 1.0
var wave_idx := 0
var lk := 1.0               # lean-horde share this foe stands for (rewards x1/lk)
var gold := -1.0

# life
var hp := 1.0
var max_hp := 1.0
var hp_mul := 1.0
var spd_mul := 1.0
var plates := 0.0
var plate_max := 0.0
var hide := 0               # hidden-part bits (plates broken off...)
var dmg_taken_mul := 1.0
var cap_pool := -1.0
var cap_at := 0.0
var cap_fx := 0.0
var hurt_t := -99.0
var last_hit_t := 0.0
var last_src: Variant = null
var die_type := ""
var leak_dmg := 1.0
var untargetable := false

# statuses (written by Combat, ticked by Enemies.update)
var slow_t := 0.0
var slow_mul := 1.0
var stun_t := 0.0
var stagger_t := 0.0
var burn_t := 0.0
var burn_dps := 0.0
var burn_src: Variant = null
var mark_t := 0.0
var mark_amt := 0.0
var poison_t := 0.0
var poison_dps := 0.0
var poison_src: Variant = null
var bleed_n := 0.0
var bleed_t := 0.0
var bleed_per := 0.0
var bleed_src: Variant = null
var bleed_hemo := 0.0
var rot_n := 0.0
var rot_t := 0.0
var rot_per := 0.0
var rot_src: Variant = null
var doom_t := 0.0
var doom_acc := 0.0
var doom_frac := 0.5
var doom_src: Variant = null
var void_t := 0.0
var void_at := 0.0
var lodge_acc := 0.0
var lodge_t := 0.0
var decay_t := 0.0
var webbed := false
var t_ast: Array = []
var kb_v := 0.0
var kb_heat := 0.0
var reveal_t := 0.0
var charm_t := 0.0
var charm_tick := 0.0
var haste_t := 0.0
var smoke := false
var smoke_until := 0.0
var unwind := 0.0
var frenzy := false
var tags := 0
var ignore_block := false
var rewind_n := 0
var knock_dmg_src: Variant = null
var fx_val := 0.0

# traits
var kite := false
var train := false
var flanker := false
var big := 0
var tuck_t := 0.0
var tuck_cd := 0.0
var tuck := 0.0
var tk_fx := 0.0
var regen_dummy := 0.0
var mech_t := 1.0
var hop_t := 0.0
var hop_cd := 1.0
var burst_t := 0.0
var burst_cd := 2.0
var dive_t := 0.0
var dive_cd := 0.0
var bombed: Dictionary = {}   # towers a kite already bombed (keys)

# blocking (soldiers, the captain)
var blocker: Object = null
var block_t := 0.0
var u_atk_t := 0.0

# the castle
var at_wall := false
var wall_t := 0.0
var wall_off := 0.5
var thrust_t := 0.0
var past_outer := false
var outer_sec: Variant = null
var in_hole := false
var hole_k := 0.0
var siege_t := 2.0
var press_t := 0.0
var sg := 0                  # Siege director bits (1 reached the walls, 2 came near, 4 came close)

# body / locomotion
var x := 0.0
var y := 0.0
var z := 0.0
var yaw := 0.0
var pitch := 0.0
var roll := 0.0
var dist := 0.0              # distance walked (drives legs / wheels in the shader)
var phase := 0.0
var age := 0.0
var spawn_t := 0.0           # 0..1 pop-in
var flash := 0.0
var v := 0.0
var v_prev := 0.0
var v_want := 0.0
var gait: Dictionary = {}
var flank := 0.0
var w_ph := 0.0
var w_hz := 0.2
var g_ph := 0.0
var lean := 0.0
var bend := 0.0
var bend_k := 0.15
var pitch_a := 0.0
var recoil := 0.0
var lunge_t := 0.0
var lunge_cd := 1.0
var hunt_r := 0.0
var hmx := NAN
var hmz := NAN
var vxs := 0.0
var vzs := 0.0
var tx := NAN
var tz := NAN
var sep := 0.0
var cdx := 0.0               # Crowd: the push still to apply (eased in over steps)
var cdz := 0.0
var follow_v := INF
var herd_v := 0.0
var crowd_v := false
var tw_t := 0.0
var tw := 0.0
var tw_dir := 1.0
var tw_y := 0.0
var atk_y := 0.0
var atk_m := ""
var atk_t := 1.0
var atk_dir := 1.0
var tele_w := false
var rear_t := 0.0
var flinch := 0.0
var flinch_dir := 1.0
var step_acc := 0.0
var voice_t := 3.0
# a split child bursting out of its parent
var em_x := 0.0
var em_y := 0.0
var em_z := 0.0
var em_t := 1.0
var em_d := 0.0
var em_h := 0.0
# flung by the captain's hammer
var fl_t := 0.0
var fl_d := 1.0
var fl_r := 0.0
# a boss's own state (Bosses)
var boss_state: Variant = null
var lod := 0                 # distance mesh drawn last frame (0 full, 1, 2)
# Combat's hull cache (Combat.hull / is_big): good while def, scale and boss are what they were
var _hull: Dictionary = {}
var _hdef: Variant = null
var _hsc := -1.0
var _hboss := false
var _hbig := false
# Enemies' per-def cache (Enemies._cache_def) and the step's speed handed from pass 1 to pass 2
var _cdef: Variant = null
var _tr: Dictionary = {}
var _rad := 1.0
var _siege := false   # attacks towers / the captain in pass 3 (Enemies._cache_def)
var _center := 0.6
var _crad := 0.8
var _len := 2.0             # Enemies.render: size_len(size), cached while size is _len_sz
var _len_sz := ""
var _spd := 0.0
var _shell := false
var _fam := ""
var _regen := false
var _mech := 0
var _burst := false
var _hopper := false
var _charger := false
var _atk_style: Array = [0.0, 0.0, 0.0]
var _under: Variant = null
var _under_len := 0.0
var _sp := 0.0
# the long-body ground lift's cached slice heights (Enemies pass 2) and where they were read
var _lg := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])
var _lx := INF
var _lz := INF
var _lyaw := 0.0
var _lsc := 0.0

func visible_to(detect: bool) -> bool:
	return detect or not smoke or reveal_t > 0.0
