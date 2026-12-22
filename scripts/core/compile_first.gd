extends Node
## Autoload `CompileFirst`, the first one. Written by tests/load_test.gd -- --names; it does nothing when the game runs.
## Godot forgets a script's parsed form once nobody being compiled needs it, and parses it again for the next script that does.
## A script that names them all keeps every one until the last is compiled: a quarter off the start-up (2.9 -> 2.3 s, cloud).

var _c0: BossMarks
var _c1: CapArms
var _c2: CapArt
var _c3: CapBlock
var _c4: CapBody
var _c5: CapCape
var _c6: CapCloth
var _c7: CapDual
var _c8: CapFPV
var _c9: CapGunFx
var _c10: CapMoves
var _c11: CapPA
var _c12: CapPose
var _c13: CapRig
var _c14: CapRocks
var _c15: CapShadow
var _c16: CapSnd
var _c17: CapSrc
var _c18: CapTPA
var _c19: CapThrow
var _c20: CapTipLine
var _c21: CapTrail
var _c22: CapWaves
var _c23: CastleAsc
var _c24: CastleSrc
var _c25: CastleStub
var _c26: CastleView
var _c27: CombatLines
var _c28: Crowd
var _c29: DreadKeeper
var _c30: Foe
var _c31: FoeMath
var _c32: FoeWaves
var _c33: Forge
var _c34: FracGen
var _c35: FxDebris
var _c36: FxPool
var _c37: FxRibbons
var _c38: GamePath
var _c39: Kit
var _c40: KsAu
var _c41: KsBlackSun
var _c42: KsBot
var _c43: KsChainSaw
var _c44: KsCine
var _c45: KsDevMode
var _c46: KsDress
var _c47: KsHordeMesh
var _c48: KsInterp
var _c49: KsLoading
var _c50: KsLook
var _c51: KsMath
var _c52: KsPicSet
var _c53: KsStory
var _c54: KsStorySet
var _c55: KsTake
var _c56: KsThreat
var _c57: KsTowerMesh
var _c58: KsU
var _c59: KsWarm
var _c60: Meadow
var _c61: Nb
var _c62: RoyalMark
var _c63: SiegeDirector
var _c64: Tower
var _c65: Unit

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
