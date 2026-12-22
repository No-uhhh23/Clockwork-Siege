extends Node
## Autoload `CompileFirst`, the first one. Written by tests/load_test.gd -- --names; it does nothing when the game runs.
## Godot forgets a script's parsed form once nobody being compiled needs it, and parses it again for the next script that does.
## A script that names them all keeps every one until the last is compiled: a quarter off the start-up (2.9 -> 2.3 s, cloud).

var _c0: BossMarks
var _c1: CapArms
var _c2: CapArt
var _c3: CapBlock
var _c4: CapCape
var _c5: CapCloth
var _c6: CapDual
var _c7: CapFPV
var _c8: CapGunFx
var _c9: CapMoves
var _c10: CapPA
var _c11: CapPose
var _c12: CapRig
var _c13: CapRocks
var _c14: CapShadow
var _c15: CapSnd
var _c16: CapSrc
var _c17: CapTPA
var _c18: CapThrow
var _c19: CapTipLine
var _c20: CapTrail
var _c21: CapWaves
var _c22: CastleAsc
var _c23: CastleSrc
var _c24: CastleStub
var _c25: CastleView
var _c26: CombatLines
var _c27: Crowd
var _c28: DreadKeeper
var _c29: Foe
var _c30: FoeMath
var _c31: FoeWaves
var _c32: Forge
var _c33: FracGen
var _c34: FxDebris
var _c35: FxPool
var _c36: FxRibbons
var _c37: GamePath
var _c38: Kit
var _c39: KsAu
var _c40: KsBlackSun
var _c41: KsBot
var _c42: KsChainSaw
var _c43: KsCine
var _c44: KsDevMode
var _c45: KsDress
var _c46: KsHordeMesh
var _c47: KsInterp
var _c48: KsLoading
var _c49: KsLook
var _c50: KsMath
var _c51: KsPicSet
var _c52: KsStory
var _c53: KsStorySet
var _c54: KsTake
var _c55: KsThreat
var _c56: KsTowerMesh
var _c57: KsU
var _c58: KsWarm
var _c59: Meadow
var _c60: Nb
var _c61: RoyalMark
var _c62: SiegeDirector
var _c63: Tower
var _c64: Unit

func _all() -> void:
	var _ksdata := KsData.name
	var _bus := Bus.name
	var _save := Save.name
	var _meta := Meta.name
	var _armory := Armory.name
	var _gearfx := GearFX.name
	var _arms := Arms.name
	var _perf := Perf.name
	var _loot := Loot.name
	var _nav := Nav.name
	var _world := World.name
	var _cam := Cam.name
	var _enemies := Enemies.name
	var _waves := Waves.name
	var _battle := Battle.name
	var _captain := Captain.name
	var _sfx := Sfx.name
	var _music := Music.name
	var _combat := Combat.name
	var _towers := Towers.name
	var _possess := Possess.name
	var _bosses := Bosses.name
	var _spill := Spill.name
	var _heartboss := HeartBoss.name
	var _units := Units.name
	var _villagers := Villagers.name
	var _guards := Guards.name
	var _ui := UI.name
	var _hud := Hud.name
	var _fx := FX.name
	var _ground := Ground.name
	var _frac := Frac.name
	var _castle := Castle.name
	var _walls := Walls.name
	var _keep := Keep.name
	var _boons := Boons.name
	var _castlecards := CastleCards.name
	var _skymissiles := SkyMissiles.name
	var _game := Game.name
