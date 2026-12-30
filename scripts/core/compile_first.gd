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
var _c14: CapRescue
var _c15: CapRig
var _c16: CapRocks
var _c17: CapShadow
var _c18: CapSnd
var _c19: CapSrc
var _c20: CapTPA
var _c21: CapThrow
var _c22: CapTipLine
var _c23: CapTrail
var _c24: CapWaves
var _c25: CastleAsc
var _c26: CastleSrc
var _c27: CastleStub
var _c28: CastleView
var _c29: CombatLines
var _c30: Crowd
var _c31: DreadKeeper
var _c32: Foe
var _c33: FoeMath
var _c34: FoeWaves
var _c35: Forge
var _c36: FracGen
var _c37: FxBeams
var _c38: FxDebris
var _c39: FxPool
var _c40: FxRibbons
var _c41: FxWisps
var _c42: GamePath
var _c43: Kit
var _c44: KsAu
var _c45: KsBirds
var _c46: KsBlackSun
var _c47: KsBossRun
var _c48: KsBot
var _c49: KsCampaign
var _c50: KsChainSaw
var _c51: KsCine
var _c52: KsCoop
var _c53: KsDevMode
var _c54: KsDress
var _c55: KsGlyphs
var _c56: KsHitFx
var _c57: KsHordeMesh
var _c58: KsInterp
var _c59: KsLoading
var _c60: KsLobby
var _c61: KsLook
var _c62: KsMapLand
var _c63: KsMate
var _c64: KsMath
var _c65: KsMuzzle
var _c66: KsNet
var _c67: KsNetLink
var _c68: KsOmenNow
var _c69: KsOmens
var _c70: KsPicSet
var _c71: KsRival
var _c72: KsRivalBot
var _c73: KsRivalHud
var _c74: KsRivalRules
var _c75: KsSolids
var _c76: KsStory
var _c77: KsStorySet
var _c78: KsTake
var _c79: KsThreat
var _c80: KsTowerMesh
var _c81: KsTrial
var _c82: KsU
var _c83: KsWarm
var _c84: Meadow
var _c85: Nb
var _c86: RoyalMark
var _c87: SiegeDirector
var _c88: Tower
var _c89: Unit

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
