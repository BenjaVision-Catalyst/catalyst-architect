"
GT checkpoint and authenticated session delivery across restart and reconnect.
"
Class {
	#name : 'BVCArchitectPlotRecoveryTest',
	#superclass : 'TestCase',
	#instVars : [
		'grid',
		'now',
		'devices',
		'world',
		'sessions',
		'store',
		'saved',
		'events'
	],
	#category : 'BVC-Architect-Tests',
	#package : 'BVC-Architect-Tests'
}

{ #category : 'helpers' }
BVCArchitectPlotRecoveryTest >> cell: x [
	^ grid
		addressAtFace: #pz
		course: 1324
		u: 800 + (8 * x)
		v: 800
]

{ #category : 'helpers' }
BVCArchitectPlotRecoveryTest >> checkpointing: persist [
	^ BVCArchitectPlotStore new
		devices: devices
		world: world
		grid: grid
		clock: [ now ]
		sessions: sessions
		checkpoint: persist
]

{ #category : 'helpers' }
BVCArchitectPlotRecoveryTest >> connect: number as: player [
	self
		assert: (sessions authenticate: player forConnection: number)
		equals: player.
	self
		assert: (store
				connect: number
				receive: [ :event :details |
					events
						add: {number.
								event.
								details} ])
]

{ #category : 'helpers' }
BVCArchitectPlotRecoveryTest >> newStore [
	^ self checkpointing: [ saved := STON toString: devices ]
]

{ #category : 'helpers' }
BVCArchitectPlotRecoveryTest >> pending [
	store
		write: [ :m |
			self
				assert: (m
						found: 'west'
						named: 'West'
						owner: 'Ada'
						beacon: 'w'
						at: (self cell: 0)) isAllowed.
			self
				assert: (m
						found: 'east'
						named: 'East'
						owner: 'Jupiter'
						beacon: 'e'
						at: (self cell: 2)) isAllowed.
			self
				assert: (m
						propose: (self cell: 1)
						found: 'mill'
						named: 'Mill'
						beacon: 'm'
						as: 'plan'
						by: 'Grace')
				equals: #draft.
			self assert: (m submit: 'plan' by: 'Grace') equals: #pending ]
]

{ #category : 'helpers' }
BVCArchitectPlotRecoveryTest >> restart [
	devices := STON reader
			on: saved readStream;
			allowComplexMapKeys: true;
			next.
	store := self newStore.
	store recover
]

{ #category : 'running' }
BVCArchitectPlotRecoveryTest >> setUp [
	super setUp.
	now := 100.
	grid := BVCArchitectPlanetGridTest new referenceGrid.
	world := #('writer' 'FirstPlanet').
	devices := Dictionary new.
	events := OrderedCollection new.
	sessions := (Smalltalk globals at: #CUConnectUserSessions)
			verifyingWith: [ :proof :connection |
				(Smalltalk globals at: #CUUser) new
					userIdentifier: proof;
					yourself ].
	store := self newStore.
	store create
]

{ #category : 'tests' }
BVCArchitectPlotRecoveryTest >> testBoundedDeliveryAdvancesOnAcknowledgement [
	store
		write: [ :m |
			1
				to: 33
				do: [ :i |
					| id |
					id := i asString.
					m
						propose: (self cell: 0)
						found: id
						named: id
						beacon: id
						as: id
						by: 'Ada'.
					m
						withdraw: (self cell: 0)
						from: id
						by: 'Ada' ] ].
	self connect: 1 as: 'Ada'.
	self assert: events size equals: 32.
	store progress.
	self assert: events size equals: 32.
	self assert: (store acknowledge: events first second on: 1).
	store progress.
	self assert: events size equals: 33.
	self assert: events last second equals: #('33' withdrawn 'Ada')
]

{ #category : 'tests' }
BVCArchitectPlotRecoveryTest >> testChangedInterestsRetireAtRecovery [
	self pending.
	store write: [ :m | m removeBeacon: 'w' ].
	self restart.
	self assert: (store read: [ :m | m statusOf: 'plan' ]) equals: #stale.
	self connect: 1 as: 'Ada'.
	self assert: events first second equals: #('plan' stale 'Ada')
]

{ #category : 'tests' }
BVCArchitectPlotRecoveryTest >> testCheckpointFailureRollsBackBeforeDelivery [
	| revision |
	store := self checkpointing: [ self error: 'Simulated checkpoint failure' ].
	store recover.
	revision := store revision.
	self connect: 7 as: 'Ada'.
	self should: [ self pending ] raise: Error.
	self assert: events isEmpty.
	self assert: store revision equals: revision.
	self assert: (store read: [ :m | m areaAt: (self cell: 0) ]) isNil.
	self restart.
	self assert: (store read: [ :m | m statusOf: 'plan' ]) equals: #unknownProposal
]

{ #category : 'tests' }
BVCArchitectPlotRecoveryTest >> testCompactIndexKeepsCoreAndSubdividedContacts [
	| parent child |
	parent := grid
			addressAtFace: #px
			course: 4
			u: 0
			v: 0.
	grid plotsAbove: parent do: [ :p | child := p ].
	store
		write: [ :m |
			m
				found: 'a'
				named: 'City'
				owner: 'Ada'
				beacon: 'w'
				at: grid coreAddress.
			m add: parent to: 'a'.
			m add: child to: 'a' ].
	self restart.
	self
		assert: (store read: [ :m | m plotsIn: 'a' ])
		equals: {grid coreAddress.
				parent.
				child} asSet
]

{ #category : 'tests' }
BVCArchitectPlotRecoveryTest >> testConnectedRetryAndDurableReceipt [
	| notice |
	self connect: 3 as: 'Ada'.
	self connect: 4 as: 'Grace'.
	self pending.
	self assert: events size equals: 1.
	notice := events first second.
	self assert: notice equals: #('plan' pending 'Ada').
	self assert: events first third first equals: 'Grace'.
	self deny: (store acknowledge: notice on: 4).
	sessions retireConnection: 3.
	self deny: (store acknowledge: notice on: 3).
	self restart.
	self connect: 5 as: 'Ada'.
	self assert: events last second equals: notice.
	self assert: (store acknowledge: notice on: 5).
	self restart.
	self connect: 6 as: 'Ada'.
	self assert: events size equals: 2.
	self
		assert: (store read: [ :m | (m proposalAt: 'plan') unanswered ]) size
		equals: 2
]

{ #category : 'tests' }
BVCArchitectPlotRecoveryTest >> testDeliveryFailureIsIndependentOfPublication [
	self assert: (sessions authenticate: 'Ada' forConnection: 7) equals: 'Ada'.
	store
		connect: 7
		receive: [ :event :details | self error: 'Simulated disconnect' ].
	self connect: 8 as: 'Jupiter'.
	self pending.
	self assert: events size equals: 1.
	self assert: events first first equals: 8.
	self restart.
	self connect: 9 as: 'Ada'.
	self assert: events last second equals: #('plan' pending 'Ada')
]

{ #category : 'tests' }
BVCArchitectPlotRecoveryTest >> testDowntimeExpiresOnce [
	| revision |
	self pending.
	now := now + 604800.
	self restart.
	revision := store revision.
	self restart.
	self assert: store revision equals: revision.
	self assert: (store read: [ :m | m statusOf: 'plan' ]) equals: #expired.
	self assert: (store read: [ :m | m areaAt: (self cell: 1) ]) isNil.
	self connect: 1 as: 'Ada'.
	self assert: events size equals: 1.
	self assert: events first second equals: #('plan' expired 'Ada').
	self assert: events first last isNil
]

{ #category : 'tests' }
BVCArchitectPlotRecoveryTest >> testEveryoneAndPersonalRulesSurviveRestart [
    store write:[:m|
        m found:'a' named:'Home' owner:'Ada' beacon:'one' at:(self cell:0).
        m addBeacon:'two' at:(self cell:0) in:'a'.
        m setPermission:#connect for:nil to:#allow in:'a' by:'Ada'.
        m setPermission:#connect for:'Grace' to:#ask in:'a' by:'Ada'.
        m setPermission:#manage for:'Grace' to:#allow in:'a' by:'Ada'.
        m setPermission:#mine for:'Grace' to:#deny in:'a' by:'Ada'].
    self restart.
    store read:[:m| | area |
        area:=m areaForBeacon:'two'.
        self assert:area == (m areaForBeacon:'one').
        self assert:(area permissionFor:'Other' action:#connect) equals:#allow.
        self assert:(area permissionFor:'Grace' action:#connect) equals:#ask.
        self assert:(area explicitPermissionFor:'Grace' action:#mine) equals:#deny.
        self assert:(area canManage:'Grace').
        self assert:area permissionPlayers equals:#('Grace')].
    store write:[:m|m setPermission:#connect for:'Grace' to:#inherit in:'a' by:'Ada'].
    self restart.
    store read:[:m| self assert:((m areaForBeacon:'one') permissionFor:'Grace' action:#connect) equals:#allow]
]

{ #category : 'tests' }
BVCArchitectPlotRecoveryTest >> testExpiryOnActiveOwnerTurn [
	self connect: 1 as: 'Ada'.
	self pending.
	now := now + 604799.
	store progress.
	self assert: events size equals: 1.
	now := now + 1.
	store progress.
	self assert: events last second equals: #('plan' expired 'Ada').
	store progress.
	self assert: events size equals: 2.
	self restart.
	self assert: (store read: [ :m | m statusOf: 'plan' ]) equals: #expired
]

{ #category : 'tests' }
BVCArchitectPlotRecoveryTest >> testExplicitRetryKeepsStableEvent [
	self connect: 4 as: 'Ada'.
	self pending.
	store retry.
	self assert: events size equals: 2.
	self assert: events first second equals: events last second.
	self assert: (store acknowledge: events last second on: 4).
	store retry.
	self assert: events size equals: 2
]

{ #category : 'tests' }
BVCArchitectPlotRecoveryTest >> testLegacyGTSecondsPreserveExpiry [
	| instant legacy cell key |
	instant := DateAndTime now asUnixTime asInteger.
	legacy := BVCArchitectPlotMap on: grid clock: [ instant + 2177452800 ].
	cell := self cell: 0.
	legacy
		found: 'farm'
		named: 'Farm'
		owner: 'Ada'
		beacon: 'a'
		at: cell.
	legacy
		propose: (self cell: 1)
		found: 'city'
		named: 'City'
		beacon: 'b'
		as: 'id'
		by: 'Grace'.
	legacy submit: 'id' by: 'Grace'.
	key := world copyWith: #plotsV1.
	devices
		at: key
		put: {1.
				world.
				4.
				legacy checkpointText}.
	store := BVCArchitectPlotStore new
			devices: devices
			world: world
			grid: grid
			clock: nil
			sessions: sessions
			checkpoint: [ true ].
	store recover.
	self
		assert: (store read: [ :m | (m proposalAt: 'id') deadline ])
		equals: instant + 604800.
	self
		assert: (store
				read: [ :m | (m areaAt: cell) remainingWidth: 1 at: instant + (120 * 86400) ])
		equals: 0.
	store
		write: [ :m |
			m
				setPermission: #reserve
				for: 'Grace'
				to: #allow
				in: 'farm'
				by: 'Ada' ].
	self assert: (devices at: key) first equals: 2.
	store recover.
	self
		assert: (store read: [ :m | (m proposalAt: 'id') deadline ])
		equals: instant + 604800
]

{ #category : 'tests' }
BVCArchitectPlotRecoveryTest >> testMissingUnknownOrWrongScopeFailsClosed [
	| key original |
	key := world copyWith: #plotsV1.
	original := devices removeKey: key.
	self should: [ self newStore recover ] raise: Error.
	devices
		at: key
		put: (original copy
				at: 1 put: 999;
				yourself).
	self should: [ self newStore recover ] raise: Error.
	devices
		at: key
		put: (original copy
				at: 2 put: #('another' 'FirstPlanet');
				yourself).
	self should: [ self newStore recover ] raise: Error.
	devices
		at: key
		put: (original copy
				at: 4 put: 'bad checkpoint';
				yourself).
	self should: [ self newStore recover ] raise: Error.
	devices at: key put: original.
	grid := BVCArchitectPlanetGrid
			planet: 'other'
			version: 1
			coreRadiusMeters: 1.
	self should: [ self newStore recover ] raise: Error.
	self assert: (devices at: key) == original
]

{ #category : 'tests' }
BVCArchitectPlotRecoveryTest >> testPendingReplayBudgetFailsBeforePublication [
	| before neighbour |
	neighbour := grid
			addressAtFace: #px
			course: 4
			u: 0
			v: 0.
	store
		write: [ :m |
			m
				found: 'core'
				named: 'Core'
				owner: 'Ada'
				beacon: 'w'
				at: grid coreAddress.
			1
				to: 256
				do: [ :i |
					| id |
					id := i asString.
					m
						propose: neighbour
						found: id
						named: id
						beacon: id
						as: id
						by: 'Grace'.
					m submit: id by: 'Grace' ] ].
	before := saved.
	self
		should: [ store
				write: [ :m |
					m
						propose: neighbour
						found: 'new'
						named: 'New'
						beacon: 'n'
						as: 'more'
						by: 'Grace'.
					m submit: 'more' by: 'Grace' ] ]
		raise: Error.
	self assert: saved equals: before.
	self restart.
	self assert: (store read: [ :m | m statusOf: '256' ]) equals: #pending.
	self assert: (store read: [ :m | m statusOf: 'more' ]) equals: #unknownProposal
]

{ #category : 'tests' }
BVCArchitectPlotRecoveryTest >> testPlotPermissionsBeaconsAndDraftSurvive [
	store
		write: [ :m |
			m
				found: 'west'
				named: 'West'
				owner: 'Ada'
				beacon: 'w'
				at: (self cell: 0).
			m add: (self cell: 1) to: 'west'.
			m
				addBeacon: 'second'
				at: (self cell: 1)
				in: 'west'.
			m
				setPermission: #connect
				for: 'Grace'
				to: #deny
				in: 'west'
				by: 'Ada'.
			m stewardshipFor: 'Ada' stars: 5.
			m
				propose: (self cell: 2)
				to: 'west'
				as: 'plan'
				by: 'Ada'.
			m
				extend: 'plan'
				with: (self cell: 3)
				by: 'Ada' ].
	now := (now + 120) * 86400.
	self restart.
	store
		read: [ :m |
			self assert: (m areaForBeacon: 'second') == (m areaAt: (self cell: 0)).
			self assert: (m areaForBeacon: 'w') beaconCount equals: 2.
			self assert: (m plotsIn: 'west') size equals: 2.
			self
				assert: ((m areaForBeacon: 'w') permissionFor: 'Grace' action: #connect)
				equals: #deny.
			self assert: (m starsFor: 'Ada') equals: 5.
			self assert: ((m areaForBeacon: 'w') remainingWidth: 6 at: now) equals: 0.
			self assert: (m statusOf: 'plan') equals: #draft ].
	self
		assert: (store write: [ :m | m submit: 'plan' by: 'Ada' ])
		equals: #approved.
	self restart.
	self assert: (store read: [ :m | (m plotsIn: 'west') size ]) equals: 4
]

{ #category : 'tests' }
BVCArchitectPlotRecoveryTest >> testReadEmbeddedVersionOne [
	| old |
	old := BVCArchitectPlotMap on: grid.
	old
		found: 'old'
		named: 'Old'
		owner: 'Ada'
		beacon: 'w'
		at: (self cell: 0).
	devices
		at: (world copyWith: #plotsV1)
		put: {1.
				world.
				8.
				STON toString: old}.
	store := self newStore recover.
	self assert: store revision equals: 8.
	store write: [ :m | m add: (self cell: 1) to: 'old' ].
	self restart.
	self assert: (store read: [ :m | m plotsIn: 'old' ]) size equals: 2
]

{ #category : 'tests' }
BVCArchitectPlotRecoveryTest >> testReceiptFailureRetriesAfterRestart [
	self pending.
	store := self checkpointing: [ false ].
	store recover.
	self connect: 1 as: 'Ada'.
	self should: [ store acknowledge: events first second on: 1 ] raise: Error.
	self restart.
	self connect: 2 as: 'Ada'.
	self assert: events size equals: 2.
	self assert: events first second equals: events last second
]

{ #category : 'tests' }
BVCArchitectPlotRecoveryTest >> testRestartWithPartialVote [
	self pending.
	store
		write: [ :m |
			self
				assert: (m
						respond: #approve
						to: 'plan'
						by: 'Ada')
				equals: #pending ].
	now := now + 604799.
	self restart.
	self
		assert: (store read: [ :m | (m proposalAt: 'plan') unanswered ])
		equals: (Set with: 'Jupiter').
	self
		assert: (store
				write: [ :m |
					m
						respond: #approve
						to: 'plan'
						by: 'Jupiter' ])
		equals: #approved.
	self restart.
	self
		assert: (store read: [ :m | (m areaForBeacon: 'm') owner ])
		equals: 'Grace'.
	self assert: (store read: [ :m | m statusOf: 'plan' ]) equals: #approved.
	self
		assert: (store read: [ :m | m noticesFor: 'Ada' limit: 1 ])
		equals: #(#('plan' approved 'Ada'))
]

{ #category : 'tests' }
BVCArchitectPlotRecoveryTest >> testSnapshotBudgetCountsUtf8AndRollsBack [
	| before value |
	before := saved.
	value := String
			new: store snapshotByteLimit // 2
			withAll: (Character value: 233).
	self
		should: [ store
				write: [ :m |
					m
						found: 'a'
						named: value
						owner: 'Ada'
						beacon: 'w'
						at: grid coreAddress ] ]
		raise: Error.
	self assert: saved = before.
	self restart.
	self assert: (store read: [ :m | m areaAt: grid coreAddress ]) isNil
]

{ #category : 'tests' }
BVCArchitectPlotRecoveryTest >> testStaleWriterCannotOverwriteLaterSave [
	| old |
	old := self newStore.
	old recover.
	self pending.
	self should: [ old write: [ :m | m removeBeacon: 'w' ] ] raise: Error.
	self restart.
	self assert: (store read: [ :m | m statusOf: 'plan' ]) equals: #pending
]

{ #category : 'tests' }
BVCArchitectPlotRecoveryTest >> testSupersededNoticeCannotAcknowledgeOutcome [
	| old |
	self connect: 1 as: 'Ada'.
	self pending.
	old := events first second.
	store
		write: [ :m |
			m
				respond: #refuse
				to: 'plan'
				by: 'Jupiter' ].
	self deny: (store acknowledge: old on: 1).
	self restart.
	self connect: 2 as: 'Ada'.
	self assert: events last second equals: #('plan' refused 'Ada')
]
