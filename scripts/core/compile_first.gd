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
var _c15: CapSrc
var _c16: CapTPA
var _c17: CapThrow
var _c18: CapTipLine
var _c19: CapTrail
var _c20: CapWaves
var _c21: CastleAsc
var _c22: CastleSrc
var _c23: CastleStub
var _c24: CastleView
var _c25: CombatLines
var _c26: Crowd
var _c27: DreadKeeper
var _c28: Foe
var _c29: FoeMath
var _c30: FoeWaves
var _c31: Forge
var _c32: FracGen
var _c33: FxDebris
var _c34: FxPool
var _c35: FxRibbons
var _c36: GamePath
var _c37: Kit
var _c38: KsAu
var _c39: KsBlackSun
var _c40: KsBot
var _c41: KsChainSaw
var _c42: KsCine
var _c43: KsDevMode
var _c44: KsDress
var _c45: KsHordeMesh
var _c46: KsInterp
var _c47: KsLook
var _c48: KsMath
var _c49: KsPicSet
var _c50: KsStory
var _c51: KsTake
var _c52: KsThreat
var _c53: KsTowerMesh
var _c54: KsU
var _c55: KsWarm
var _c56: Meadow
var _c57: Nb
var _c58: RoyalMark
var _c59: SiegeDirector
var _c60: Tower
var _c61: Unit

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
