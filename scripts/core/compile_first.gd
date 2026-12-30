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
var _c10: CapMove
var _c11: CapMoves
var _c12: CapPA
var _c13: CapPose
var _c14: CapRig
var _c15: CapRocks
var _c16: CapShadow
var _c17: CapSnd
var _c18: CapSrc
var _c19: CapTPA
var _c20: CapThrow
var _c21: CapTipLine
var _c22: CapTrail
var _c23: CapWaves
var _c24: CastleAsc
var _c25: CastleSrc
var _c26: CastleStub
var _c27: CastleView
var _c28: CombatLines
var _c29: Crowd
var _c30: DreadKeeper
var _c31: Foe
var _c32: FoeMath
var _c33: FoeWaves
var _c34: Forge
var _c35: FracGen
var _c36: FxBeams
var _c37: FxDebris
var _c38: FxPool
var _c39: FxRibbons
var _c40: FxWisps
var _c41: GamePath
var _c42: Kit
var _c43: KsAu
var _c44: KsBirds
var _c45: KsBlackSun
var _c46: KsBossRun
var _c47: KsBot
var _c48: KsCampaign
var _c49: KsChainSaw
var _c50: KsCine
var _c51: KsCoop
var _c52: KsDevMode
var _c53: KsDress
var _c54: KsGlyphs
var _c55: KsHitFx
var _c56: KsHordeMesh
var _c57: KsInterp
var _c58: KsLoading
var _c59: KsLobby
var _c60: KsLook
var _c61: KsMapLand
var _c62: KsMate
var _c63: KsMath
var _c64: KsMuzzle
var _c65: KsNet
var _c66: KsNetLink
var _c67: KsOmenNow
var _c68: KsOmens
var _c69: KsPicSet
var _c70: KsRival
var _c71: KsRivalBot
var _c72: KsRivalHud
var _c73: KsRivalRules
var _c74: KsSolids
var _c75: KsStory
var _c76: KsStorySet
var _c77: KsTake
var _c78: KsThreat
var _c79: KsTowerMesh
var _c80: KsTrial
var _c81: KsU
var _c82: KsWarm
var _c83: Meadow
var _c84: Nb
var _c85: RoyalMark
var _c86: SiegeDirector
var _c87: Tower
var _c88: Unit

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
