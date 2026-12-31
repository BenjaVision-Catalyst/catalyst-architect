"
Recovery of application state, permissions and outstanding events from an in-memory model snapshot.
"
Class {
	#name : 'BVCArchitectPlotRecoveryTest',
	#superclass : 'TestCase',
	#instVars : [
		'grid',
		'now',
		'map'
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
BVCArchitectPlotRecoveryTest >> pending [
	map in: [ :m |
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
	map clock: nil.
	map := STON reader on: (STON toString: map) readStream; allowComplexMapKeys: true; next.
	map restoreIndex; checkGrid: grid; checkMembership; checkApplications; clock: [now].
	^ map recoverApplications
]

{ #category : 'running' }
BVCArchitectPlotRecoveryTest >> setUp [
	super setUp.
	now := 100.
	grid := BVCArchitectPlanetGridTest new referenceGrid.
	map := BVCArchitectPlotMap on: grid clock: [now]
]

{ #category : 'tests' }
BVCArchitectPlotRecoveryTest >> testChangedInterestsRetireAtRecovery [
	self pending.
	map in: [ :m | m removeBeacon: 'w' ].
	self restart.
	self assert: (map in: [ :m | m statusOf: 'plan' ]) equals: #stale.
	self assert: (map queuedFor:'Ada' limit:1) first equals: #('plan' stale 'Ada')
]

{ #category : 'tests' }
BVCArchitectPlotRecoveryTest >> testDowntimeExpiresOnce [
	self pending.
	now := now + 604800.
	self assert: self restart.
	self deny: self restart.
	self assert: (map statusOf: 'plan') equals: #expired.
	self assert: (map areaAt: (self cell: 1)) isNil.
	self assert: (map queuedFor: 'Ada' limit: 2) equals: #(#('plan' expired 'Ada'))
]

{ #category : 'tests' }
BVCArchitectPlotRecoveryTest >> testEveryoneAndPersonalRulesSurviveRestart [
    map in:[:m|
        m found:'a' named:'Home' owner:'Ada' beacon:'one' at:(self cell:0).
        m addBeacon:'two' at:(self cell:0) in:'a'.
        m setPermission:#connect for:nil to:#allow in:'a' by:'Ada'.
        m setPermission:#connect for:'Grace' to:#ask in:'a' by:'Ada'.
        m setPermission:#manage for:'Grace' to:#allow in:'a' by:'Ada'.
        m setPermission:#mine for:'Grace' to:#deny in:'a' by:'Ada'].
    self restart.
    map in:[:m| | area |
        area:=m areaForBeacon:'two'.
        self assert:area == (m areaForBeacon:'one').
        self assert:(area permissionFor:'Other' action:#connect) equals:#allow.
        self assert:(area permissionFor:'Grace' action:#connect) equals:#ask.
        self assert:(area explicitPermissionFor:'Grace' action:#mine) equals:#deny.
        self assert:(area canManage:'Grace').
        self assert:area permissionPlayers equals:#('Grace')].
    map in:[:m|m setPermission:#connect for:'Grace' to:#inherit in:'a' by:'Ada'].
    self restart.
    map in:[:m| self assert:((m areaForBeacon:'one') permissionFor:'Grace' action:#connect) equals:#allow]
]

{ #category : 'tests' }
BVCArchitectPlotRecoveryTest >> testPlotPermissionsBeaconsAndDraftSurvive [
	map in: [ :m |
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
	map in: [ :m |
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
		assert: (map in: [ :m | m submit: 'plan' by: 'Ada' ])
		equals: #approved.
	self restart.
	self assert: (map in: [ :m | (m plotsIn: 'west') size ]) equals: 4
]

{ #category : 'tests' }
BVCArchitectPlotRecoveryTest >> testReceipt [
	| event |
	self pending.
	event := (map queuedFor: 'Ada' limit: 1) first.
	self restart.
	self assert: (map queuedFor: 'Ada' limit: 1) first equals: event.
	self deny: (map acknowledge: event for: 'Grace').
	self assert: (map acknowledge: event for: 'Ada').
	self restart.
	self assert: (map queuedFor: 'Ada' limit: 1) isEmpty
]

{ #category : 'tests' }
BVCArchitectPlotRecoveryTest >> testRestartWithPartialVote [
	self pending.
	map in: [ :m |
			self
				assert: (m
						respond: #approve
						to: 'plan'
						by: 'Ada')
				equals: #pending ].
	now := now + 604799.
	self restart.
	self
		assert: (map in: [ :m | (m proposalAt: 'plan') unanswered ])
		equals: (Set with: 'Jupiter').
	self
		assert: (map in: [ :m |
					m
						respond: #approve
						to: 'plan'
						by: 'Jupiter' ])
		equals: #approved.
	self restart.
	self
		assert: (map in: [ :m | (m areaForBeacon: 'm') owner ])
		equals: 'Grace'.
	self assert: (map in: [ :m | m statusOf: 'plan' ]) equals: #approved.
	self
		assert: (map in: [ :m | m noticesFor: 'Ada' limit: 1 ])
		equals: #(#('plan' approved 'Ada'))
]
