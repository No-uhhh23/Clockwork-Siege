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
var _c11: CapHam
var _c12: CapMove
var _c13: CapMoves
var _c14: CapPA
var _c15: CapPose
var _c16: CapRescue
var _c17: CapRig
var _c18: CapRocks
var _c19: CapShadow
var _c20: CapSnd
var _c21: CapSrc
var _c22: CapTPA
var _c23: CapThrow
var _c24: CapTipLine
var _c25: CapTrail
var _c26: CapWaves
var _c27: CastleAsc
var _c28: CastleSrc
var _c29: CastleStub
var _c30: CastleView
var _c31: CombatLines
var _c32: Crowd
var _c33: DreadKeeper
var _c34: Foe
var _c35: FoeMath
var _c36: FoeWaves
var _c37: Forge
var _c38: FracGen
var _c39: FxBeams
var _c40: FxDebris
var _c41: FxPool
var _c42: FxRibbons
var _c43: FxWisps
var _c44: GamePath
var _c45: HamJets
var _c46: Kit
var _c47: KsAu
var _c48: KsBall
var _c49: KsBirds
var _c50: KsBlackSun
var _c51: KsBossRun
var _c52: KsBot
var _c53: KsCampaign
var _c54: KsChainSaw
var _c55: KsCine
var _c56: KsCoop
var _c57: KsDevMode
var _c58: KsDress
var _c59: KsField
var _c60: KsFooting
var _c61: KsGlyphs
var _c62: KsHitFx
var _c63: KsHordeMesh
var _c64: KsInterp
var _c65: KsLoading
var _c66: KsLobby
var _c67: KsLook
var _c68: KsMapLand
var _c69: KsMate
var _c70: KsMath
var _c71: KsMuzzle
var _c72: KsNet
var _c73: KsNetLink
var _c74: KsPicSet
var _c75: KsRelicCarry
var _c76: KsRival
var _c77: KsRivalBot
var _c78: KsRivalHud
var _c79: KsRivalRules
var _c80: KsRockShape
var _c81: KsScope
var _c82: KsSolids
var _c83: KsStory
var _c84: KsStorySet
var _c85: KsTake
var _c86: KsThreat
var _c87: KsTowerMesh
var _c88: KsTrial
var _c89: KsTrialNow
var _c90: KsU
var _c91: KsWarm
var _c92: Meadow
var _c93: Nb
var _c94: RoyalMark
var _c95: SiegeDirector
var _c96: Tower
var _c97: TowerFire
var _c98: Unit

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
