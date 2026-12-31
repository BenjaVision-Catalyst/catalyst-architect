"
Plot border and reservation checks through the same map used for membership.
"
Class {
	#name : 'BVCArchitectPlotProtectionTest',
	#superclass : 'TestCase',
	#instVars : [
		'map',
		'grid',
		'now'
	],
	#category : 'BVC-Architect-Tests',
	#package : 'BVC-Architect-Tests'
}

{ #category : 'helpers' }
BVCArchitectPlotProtectionTest >> claim: cell [
	^ self
		found: 'new'
		owner: 'Grace'
		at: cell
]

{ #category : 'helpers' }
BVCArchitectPlotProtectionTest >> field: area owner: player x: offset size: n [
	"Grow in squares so the fixture always meets the compactness requirement."

	self
		assert: (self
				found: area
				owner: player
				at: (self x: offset y: 0)) isAllowed.
	1
		to: n - 1
		do: [ :k |
			0
				to: k - 1
				do: [ :i |
					self assert: (map add: (self x: offset + k y: i) to: area) isAllowed.
					self assert: (map add: (self x: offset + i y: k) to: area) isAllowed ].
			self assert: (map add: (self x: offset + k y: k) to: area) isAllowed ]
]

{ #category : 'helpers' }
BVCArchitectPlotProtectionTest >> found: area owner: player at: cell [
	^ map
		found: area
		named: area
		owner: player
		beacon: area
		at: cell
]

{ #category : 'helpers' }
BVCArchitectPlotProtectionTest >> in: area permit: action for: player rule: rule [
	self
		assert: (map
				setPermission: action
				for: player
				to: rule
				in: area
				by: (map areaNamedById: area) owner) isAllowed
]

{ #category : 'running' }
BVCArchitectPlotProtectionTest >> setUp [
	super setUp.
	now := 0.
	grid := BVCArchitectPlanetGridTest new referenceGrid.
	map := BVCArchitectPlotMap on: grid clock: [ now ]
]

{ #category : 'tests' }
BVCArchitectPlotProtectionTest >> testAllSeamsAndExhaustion [
	| rings |
	rings := BVCArchitectPlotRings new grid: grid.
	grid faces
		do: [ :face |
			#(0 8 16 24)
				do: [ :u |
					#(0 8 16 24)
						do: [ :v |
							| a seen |
							a := grid
									addressAtFace: face
									course: 12
									u: u
									v: v.
							seen := Set with: a.
							rings
								from: {a}
								through: 7
								do: [ :ring :distance |
									self assert: (seen intersection: ring) isEmpty.
									distance = 1
										ifTrue: [ self
												assert: ring size
												equals: (((#(0 24) includes: u) and: [ #(0 24) includes: v ])
														ifTrue: [ 7 ]
														ifFalse: [ 8 ]).
											ring
												do: [ :p |
													| back |
													back := Set new.
													rings around: p do: [ :q | back add: q ].
													self assert: (back includes: a) ] ].
									seen addAll: ring ].
							self assert: seen size equals: 96 ] ] ].
	self assert: (rings widthFor: {grid coreAddress} stars: 5) equals: 0
]

{ #category : 'tests' }
BVCArchitectPlotProtectionTest >> testAutomaticAndEarnedPermissionsBothApply [
	| target above |
	self
		field: 'farm'
		owner: 'Ada'
		x: 0
		size: 8.
	target := self x: 9 y: 3.
	7
		to: 9
		do: [ :x |
			grid
				plotsAbove: (self x: x y: 3)
				do: [ :p |
					self assert: (map add: p to: 'farm') isAllowed.
					above := p ] ].
	self assert: (grid plotBelow: above) equals: target.
	self assert: (self claim: target) interests size equals: 2.
	self
		in: 'farm'
		permit: #connect
		for: 'Grace'
		rule: #allow.
	self assert: (self claim: target) reason equals: #conditional.
	self
		in: 'farm'
		permit: #reserve
		for: 'Grace'
		rule: #deny.
	self assert: (self claim: target) reason equals: #denied
]

{ #category : 'tests' }
BVCArchitectPlotProtectionTest >> testCoreAndSplitFaces [
	| parent count |
	self
		assert: (self
				found: 'deep'
				owner: 'Ada'
				at: grid coreAddress) isAllowed.
	count := 0.
	grid
		plotsAbove: grid coreAddress
		do: [ :p |
			self assert: (self claim: p) reason equals: #conditional.
			count := count + 1.
			parent := p ].
	self assert: count equals: 6.
	self assert: (map add: parent to: 'deep') isAllowed.
	count := 0.
	grid
		plotsAbove: parent
		do: [ :p |
			self assert: (self claim: p) reason equals: #conditional.
			count := count + 1 ].
	self assert: count equals: 16.
	self assert: (map removeBeacon: 'deep') isAllowed.
	self
		assert: (self
				found: 'high'
				owner: 'Ada'
				at: parent) isAllowed.
	self assert: (self claim: grid coreAddress) reason equals: #conditional
]

{ #category : 'tests' }
BVCArchitectPlotProtectionTest >> testEarnedRingAcrossRotatedSeam [
	| a b c |
	self
		field: 'field'
		owner: 'Ada'
		x: -100
		size: 8.
	a := self x: -100 y: 4.
	b := grid plotNeighbourOf: a across: #negativeU.
	self deny: b face = a face.
	c := grid plotNeighbourOf: b across: #negativeV.
	self assert: c face = b face.
	self
		assert: ((self claim: b) interests at: #('field' connect)) last
		equals: #ask.
	self
		assert: ((self claim: c) interests at: #('field' reserve)) last
		equals: #ask
]

{ #category : 'tests' }
BVCArchitectPlotProtectionTest >> testGraceAndContinuousExpiry [
	| area |
	self
		field: 'farm'
		owner: 'Ada'
		x: 0
		size: 1.
	area := map areaAt: (self x: 0 y: 0).
	#(30 45 60 75 90 105 120)
		with: #(6 5 4 3 2 1 0)
		do: [ :day :width |
			self assert: (area remainingWidth: 6 at: day * 86400) equals: width.
			day > 30
				ifTrue: [ self assert: (area remainingWidth: 6 at: day * 86400 - 1) equals: width + 1 ] ].
	self assert: (area remainingWidth: 1 at: 120 * 86400 - 1) equals: 1.
	self assert: (area remainingWidth: 6 at: 150 * 86400) equals: 0
]

{ #category : 'tests' }
BVCArchitectPlotProtectionTest >> testMaximumWidthsAndRingCosts [
	| rings plots costs |
	rings := BVCArchitectPlotRings new grid: grid.
	plots := Set new.
	0 to: 7 do: [ :x | 0 to: 7 do: [ :y | plots add: (self x: x y: y) ] ].
	costs := OrderedCollection new.
	rings
		from: plots
		through: 3
		do: [ :ring :distance | costs add: ring size ].
	self assert: costs asArray equals: #(36 44 52).
	0 to: 31 do: [ :x | 0 to: 31 do: [ :y | plots add: (self x: x y: y) ] ].
	1
		to: 5
		do: [ :stars | self assert: (rings widthFor: plots stars: stars) equals: stars + 1 ]
]

{ #category : 'tests' }
BVCArchitectPlotProtectionTest >> testOverlapAndRevalidation [
	| target d |
	self
		field: 'west'
		owner: 'Ada'
		x: 0
		size: 8.
	self
		field: 'east'
		owner: 'Jupiter'
		x: 11
		size: 8.
	target := self x: 9 y: 3.
	d := self claim: target.
	self assert: d stakeholders equals: #('Ada' 'Jupiter') asSet.
	self assert: (d interests at: #('east' reserve)) last equals: #ask.
	self
		in: 'east'
		permit: #reserve
		for: 'Grace'
		rule: #deny.
	self assert: (self claim: target) reason equals: #denied.
	self
		in: 'east'
		permit: #reserve
		for: 'Grace'
		rule: #allow.
	self assert: (self claim: target) stakeholders equals: (Set with: 'Ada').
	self
		in: 'west'
		permit: #reserve
		for: 'Grace'
		rule: #allow.
	self assert: (self claim: target) isAllowed.
	self
		assert: (self
				found: 'late'
				owner: 'Ada'
				at: target) reason
		equals: #occupied
]

{ #category : 'tests' }
BVCArchitectPlotProtectionTest >> testOwnReservationCannotOverrideAnother [
	| target |
	self
		field: 'west'
		owner: 'Ada'
		x: 0
		size: 8.
	self
		field: 'east'
		owner: 'Jupiter'
		x: 11
		size: 8.
	target := self x: 9 y: 1.
	self
		in: 'east'
		permit: #reserve
		for: 'Ada'
		rule: #deny.
	self
		assert: (self
				found: 'centre'
				owner: 'Ada'
				at: target) reason
		equals: #denied.
	self assert: (map areaAt: target) isNil
]

{ #category : 'tests' }
BVCArchitectPlotProtectionTest >> testRecheckOnExpansion [
	| target |
	self
		field: 'west'
		owner: 'Ada'
		x: 0
		size: 1.
	self
		field: 'east'
		owner: 'Grace'
		x: 2
		size: 1.
	target := self x: 1 y: 0.
	self
		in: 'west'
		permit: #connect
		for: 'Grace'
		rule: #allow.
	self assert: (map previewAddition: target to: 'east') isAllowed.
	self
		in: 'west'
		permit: #connect
		for: 'Grace'
		rule: #deny.
	self assert: (map add: target to: 'east') reason equals: #denied.
	self assert: (map areaAt: target) isNil.
	self assert: (map removeBeacon: 'west') isAllowed.
	self assert: (map add: target to: 'east') isAllowed
]

{ #category : 'tests' }
BVCArchitectPlotProtectionTest >> testReputationAndCompleteRings [
	| cell |
	self
		field: 'field'
		owner: 'Ada'
		x: 0
		size: 8.
	cell := self x: 3 y: 3.
	self assert: (map reservationWidthAt: cell) equals: 1.
	#(1 2 3 4 5 new)
		with: #(0 1 1 1 2 1)
		do: [ :stars :width |
			map stewardshipFor: 'Ada' stars: stars.
			self assert: (map reservationWidthAt: cell) equals: width ].
	self assert: (self claim: (self x: 9 y: 9)) reason equals: #conditional.
	self assert: (self claim: (self x: 10 y: 3)) isAllowed
]

{ #category : 'tests' }
BVCArchitectPlotProtectionTest >> testReservationOverlapUsesOneVotePerOwner [
	self
		field: 'west'
		owner: 'Ada'
		x: 0
		size: 8.
	self
		field: 'east'
		owner: 'Jupiter'
		x: 11
		size: 8.
	self
		assert: (map
				propose: (self x: 9 y: 3)
				found: 'Grace'
				named: 'Grace'
				beacon: 'Grace'
				as: 'plan'
				by: 'Grace')
		equals: #draft.
	self
		assert: (map
				extend: 'plan'
				with: (self x: 9 y: 4)
				by: 'Grace')
		equals: #draft.
	self assert: (map submit: 'plan' by: 'Grace') equals: #pending.
	self
		assert: ((map proposalAt: 'plan') interests allSatisfy: [ :e | e fifth = #reserve ]).
	self assert: (map noticesFor: 'Ada' limit: 1) size equals: 1.
	self assert: (map noticesFor: 'Jupiter' limit: 1) size equals: 1.
	self
		assert: (map
				respond: #approve
				to: 'plan'
				by: 'Ada')
		equals: #pending.
	self
		assert: (map
				respond: #approve
				to: 'plan'
				by: 'Jupiter')
		equals: #approved.
	self assert: (map plotsIn: 'Grace') size equals: 2
]

{ #category : 'tests' }
BVCArchitectPlotProtectionTest >> testSharedBoundaryAndActivity [
	| west east shared |
	self
		field: 'west'
		owner: 'Ada'
		x: 0
		size: 5.
	self
		field: 'east'
		owner: 'Ada'
		x: 5
		size: 5.
	west := self x: 0 y: 0.
	east := self x: 5 y: 0.
	shared := self x: 4 y: 6.
	self assert: (map reservationWidthAt: west) equals: 1.
	self assert: (self claim: shared) interests size equals: 2.
	self assert: (self claim: shared) stakeholders size equals: 1.
	now := 119 * 86400.
	self
		deny: (map
				recordBuildActivityAt: west
				by: 'Grace'
				authorizedBy: [ :actor :area | false ]).
	self
		assert: (map
				recordBuildActivityAt: east
				by: 'Grace'
				authorizedBy: [ :actor :area | actor = 'Grace' and: [ area identifier = 'east' ] ]).
	now := 120 * 86400.
	self assert: (map reservationWidthAt: west) equals: 0.
	self assert: (map reservationWidthAt: east) equals: 1.
	self
		assert: (self claim: shared) interests keys asSet
		equals: (Set with: #('east' reserve)).
	self assert: (self claim: (self x: -1 y: 0)) reason equals: #conditional.
	self assert: (self claim: (self x: -2 y: 0)) isAllowed.
	self
		assert: (map
				recordBuildActivityAt: west
				by: 'Ada'
				authorizedBy: [ :actor :area | area owner = actor ]).
	self assert: (map reservationWidthAt: west) equals: 1.
	self assert: (map areaAt: (self x: -2 y: 0)) owner equals: 'Grace'
]

{ #category : 'tests' }
BVCArchitectPlotProtectionTest >> testStandingRulesAndCorner [
	| target d |
	self
		field: 'farm'
		owner: 'Ada'
		x: 0
		size: 1.
	target := self x: 1 y: 1.
	self assert: (map add: target to: 'farm') reason equals: #disconnected.
	d := self claim: target.
	self assert: d reason equals: #conditional.
	self assert: (d interests at: #('farm' connect)) equals: #('Ada' ask).
	self assert: (map areaAt: target) isNil.
	self
		deny: (map
				setPermission: #connect
				for: 'Grace'
				to: #allow
				in: 'farm'
				by: 'Grace') isAllowed.
	self
		in: 'farm'
		permit: #reserve
		for: 'Grace'
		rule: #allow.
	self
		in: 'farm'
		permit: #connect
		for: 'Grace'
		rule: #deny.
	self assert: (self claim: target) reason equals: #denied.
	self
		in: 'farm'
		permit: #connect
		for: 'Grace'
		rule: #ask.
	self assert: (self claim: target) reason equals: #conditional.
	self
		in: 'farm'
		permit: #connect
		for: 'Grace'
		rule: #allow.
	self assert: (self claim: target) isAllowed.
	self assert: (map removeBeacon: 'farm') isAllowed.
	self assert: (map areaAt: target) owner equals: 'Grace'
]

{ #category : 'tests' }
BVCArchitectPlotProtectionTest >> testVerticalExpansionStillChecksBorder [
	| target above |
	target := self x: 0 y: 0.
	grid plotsAbove: target do: [ :a | above := a ].
	self
		assert: (self
				found: 'high'
				owner: 'Grace'
				at: above) isAllowed.
	self
		assert: (self
				found: 'low'
				owner: 'Ada'
				at: (self x: 1 y: 0)) isAllowed.
	self assert: (map add: target to: 'high') reason equals: #conditional.
	self
		in: 'low'
		permit: #connect
		for: 'Grace'
		rule: #allow.
	self assert: (map add: target to: 'high') reason equals: #vertical
]

{ #category : 'helpers' }
BVCArchitectPlotProtectionTest >> x: x y: y [
	^ grid
		addressAtFace: #pz
		course: 1324
		u: (x + 100) * 8
		v: (y + 100) * 8
]
