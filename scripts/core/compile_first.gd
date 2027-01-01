extends Node
## Autoload `CompileFirst`, the first one. Written by tests/load_test.gd -- --names; it does nothing when the game runs.
## Godot forgets a script's parsed form once nobody being compiled needs it, and parses it again for the next script that does.
## A script that names them all keeps every one until the last is compiled: a quarter off the start-up (2.9 -> 2.3 s, cloud).

var _c0: BossMarks
var _c1: CapArms
var _c2: CapArt
var _c3: CapAxe
var _c4: CapBlade
var _c5: CapBlock
var _c6: CapBody
var _c7: CapCape
var _c8: CapCloth
var _c9: CapDual
var _c10: CapFPV
var _c11: CapGunFx
var _c12: CapHam
var _c13: CapMove
var _c14: CapMoves
var _c15: CapPA
var _c16: CapPose
var _c17: CapRescue
var _c18: CapRig
var _c19: CapRocks
var _c20: CapShadow
var _c21: CapSnd
var _c22: CapSrc
var _c23: CapTPA
var _c24: CapThrow
var _c25: CapTipLine
var _c26: CapTrail
var _c27: CapWaves
var _c28: CastleAsc
var _c29: CastleSrc
var _c30: CastleStub
var _c31: CastleView
var _c32: CombatLines
var _c33: Crowd
var _c34: DreadKeeper
var _c35: Foe
var _c36: FoeMath
var _c37: FoeWaves
var _c38: Forge
var _c39: FracGen
var _c40: FxBeams
var _c41: FxDebris
var _c42: FxPool
var _c43: FxRibbons
var _c44: FxWisps
var _c45: GamePath
var _c46: HamJets
var _c47: Kit
var _c48: KsAu
var _c49: KsBall
var _c50: KsBirds
var _c51: KsBlackSun
var _c52: KsBossRun
var _c53: KsBot
var _c54: KsCampaign
var _c55: KsChainSaw
var _c56: KsCine
var _c57: KsCoop
var _c58: KsDevMode
var _c59: KsDress
var _c60: KsFell
var _c61: KsField
var _c62: KsFooting
var _c63: KsGlyphs
var _c64: KsHanabi
var _c65: KsHitFx
var _c66: KsHordeMesh
var _c67: KsInterp
var _c68: KsLoading
var _c69: KsLobby
var _c70: KsLook
var _c71: KsMapLand
var _c72: KsMate
var _c73: KsMath
var _c74: KsMuzzle
var _c75: KsNet
var _c76: KsNetLink
var _c77: KsPhoto
var _c78: KsPicSet
var _c79: KsRelicCarry
var _c80: KsRival
var _c81: KsRivalBot
var _c82: KsRivalHud
var _c83: KsRivalRules
var _c84: KsRockShape
var _c85: KsScope
var _c86: KsSolids
var _c87: KsStory
var _c88: KsStorySet
var _c89: KsTake
var _c90: KsThreat
var _c91: KsTowerMesh
var _c92: KsTrial
var _c93: KsTrialNow
var _c94: KsTriumph
var _c95: KsU
var _c96: KsWarm
var _c97: KsWeather
var _c98: Meadow
var _c99: Nb
var _c100: RoyalMark
var _c101: SiegeDirector
var _c102: Tower
var _c103: TowerFire
var _c104: Unit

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
