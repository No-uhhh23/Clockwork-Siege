extends Node
## Autoload `CompileFirst`, the first one. Written by tests/load_test.gd -- --names; it does nothing when the game runs.
## Godot forgets a script's parsed form once nobody being compiled needs it, and parses it again for the next script that does.
## A script that names them all keeps every one until the last is compiled: a quarter off the start-up (2.9 -> 2.3 s, cloud).

var _c0: BossMarks
var _c1: CapArms
var _c2: CapArt
var _c3: CapAxe
var _c4: CapBlock
var _c5: CapBody
var _c6: CapCape
var _c7: CapCloth
var _c8: CapDual
var _c9: CapFPV
var _c10: CapGunFx
var _c11: CapMove
var _c12: CapMoves
var _c13: CapPA
var _c14: CapPose
var _c15: CapRescue
var _c16: CapRig
var _c17: CapRocks
var _c18: CapShadow
var _c19: CapSnd
var _c20: CapSrc
var _c21: CapTPA
var _c22: CapThrow
var _c23: CapTipLine
var _c24: CapTrail
var _c25: CapWaves
var _c26: CastleAsc
var _c27: CastleSrc
var _c28: CastleStub
var _c29: CastleView
var _c30: CombatLines
var _c31: Crowd
var _c32: DreadKeeper
var _c33: Foe
var _c34: FoeMath
var _c35: FoeWaves
var _c36: Forge
var _c37: FracGen
var _c38: FxBeams
var _c39: FxDebris
var _c40: FxPool
var _c41: FxRibbons
var _c42: FxWisps
var _c43: GamePath
var _c44: Kit
var _c45: KsAu
var _c46: KsBall
var _c47: KsBirds
var _c48: KsBlackSun
var _c49: KsBossRun
var _c50: KsBot
var _c51: KsCampaign
var _c52: KsChainSaw
var _c53: KsCine
var _c54: KsCoop
var _c55: KsDevMode
var _c56: KsDress
var _c57: KsField
var _c58: KsFooting
var _c59: KsGlyphs
var _c60: KsHitFx
var _c61: KsHordeMesh
var _c62: KsInterp
var _c63: KsLoading
var _c64: KsLobby
var _c65: KsLook
var _c66: KsMapLand
var _c67: KsMate
var _c68: KsMath
var _c69: KsMuzzle
var _c70: KsNet
var _c71: KsNetLink
var _c72: KsPicSet
var _c73: KsRelicCarry
var _c74: KsRival
var _c75: KsRivalBot
var _c76: KsRivalHud
var _c77: KsRivalRules
var _c78: KsRockShape
var _c79: KsScope
var _c80: KsSolids
var _c81: KsStory
var _c82: KsStorySet
var _c83: KsTake
var _c84: KsThreat
var _c85: KsTowerMesh
var _c86: KsTrial
var _c87: KsTrialNow
var _c88: KsU
var _c89: KsWarm
var _c90: Meadow
var _c91: Nb
var _c92: RoyalMark
var _c93: SiegeDirector
var _c94: Tower
var _c95: TowerFire
var _c96: Unit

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
