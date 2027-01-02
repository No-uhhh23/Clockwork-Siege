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
var _c23: CapStorm
var _c24: CapTPA
var _c25: CapThrow
var _c26: CapTipLine
var _c27: CapTrail
var _c28: CapWaves
var _c29: CastleAsc
var _c30: CastleSrc
var _c31: CastleStub
var _c32: CastleView
var _c33: CombatLines
var _c34: Crowd
var _c35: DreadKeeper
var _c36: Foe
var _c37: FoeMath
var _c38: FoeWaves
var _c39: Forge
var _c40: FracGen
var _c41: FxBeams
var _c42: FxDebris
var _c43: FxPool
var _c44: FxRibbons
var _c45: FxWisps
var _c46: GamePath
var _c47: HamJets
var _c48: Kit
var _c49: KsAu
var _c50: KsBall
var _c51: KsBirds
var _c52: KsBlackSun
var _c53: KsBossRun
var _c54: KsBot
var _c55: KsCampaign
var _c56: KsChainSaw
var _c57: KsCine
var _c58: KsCoop
var _c59: KsDevMode
var _c60: KsDress
var _c61: KsFell
var _c62: KsField
var _c63: KsFooting
var _c64: KsGlyphs
var _c65: KsHanabi
var _c66: KsHitFx
var _c67: KsHordeMesh
var _c68: KsInterp
var _c69: KsLoading
var _c70: KsLobby
var _c71: KsLook
var _c72: KsMapLand
var _c73: KsMate
var _c74: KsMateShow
var _c75: KsMath
var _c76: KsMuzzle
var _c77: KsNet
var _c78: KsNetLink
var _c79: KsPhoto
var _c80: KsPicSet
var _c81: KsRelicCarry
var _c82: KsRival
var _c83: KsRivalBot
var _c84: KsRivalHud
var _c85: KsRivalRules
var _c86: KsRockShape
var _c87: KsScope
var _c88: KsShow
var _c89: KsSolids
var _c90: KsStory
var _c91: KsStorySet
var _c92: KsTake
var _c93: KsThreat
var _c94: KsTowerMesh
var _c95: KsTrial
var _c96: KsTrialNow
var _c97: KsTriumph
var _c98: KsU
var _c99: KsWarm
var _c100: KsWeather
var _c101: Meadow
var _c102: Nb
var _c103: RoyalMark
var _c104: SiegeDirector
var _c105: StormBolts
var _c106: Tower
var _c107: TowerFire
var _c108: Unit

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
