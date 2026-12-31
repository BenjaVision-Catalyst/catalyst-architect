"
Isolated area membership, beacon, contact and compactness examples.
"
Class {
	#name : 'BVCArchitectPlotMapTest',
	#superclass : 'TestCase',
	#instVars : [
		'grid',
		'map'
	],
	#category : 'BVC-Architect-Tests',
	#package : 'BVC-Architect-Tests'
}

{ #category : 'fixtures' }
BVCArchitectPlotMapTest >> addX: x y: y [
	self assert: (map add: (self x: x y: y) to: 'farm') isAllowed
]

{ #category : 'fixtures' }
BVCArchitectPlotMapTest >> fieldOfLength: n [
	self foundAt: (self x: 0 y: 0).
	self addX: 0 y: 1.
	1
		to: n - 1
		do: [ :x |
			self addX: x y: 0.
			self addX: x y: 1 ]
]

{ #category : 'fixtures' }
BVCArchitectPlotMapTest >> foundAt: cell [
	self
		assert: (map
				found: 'farm'
				named: 'Riverside Farm'
				owner: 'Jupiter'
				beacon: 'first'
				at: cell) isAllowed
]

{ #category : 'running' }
BVCArchitectPlotMapTest >> setUp [
	super setUp.
	grid := BVCArchitectPlanetGrid
			planet: 'FirstPlanet'
			version: 1
			coreRadiusMeters: 1.
	map := BVCArchitectPlotMap on: grid
]

{ #category : 'fixtures' }
BVCArchitectPlotMapTest >> stripOfLength: n [
	self fieldOfLength: n.
	n - 1
		to: 0
		by: -1
		do: [ :x | self assert: (map remove: (self x: x y: 1) from: 'farm') isAllowed ]
]

{ #category : 'tests' }
BVCArchitectPlotMapTest >> testAllSeamsPreserveAFlatSquare [
	| a b c d |
	grid faces
		do: [ :face |
			#(positiveU negativeU positiveV negativeV)
				do: [ :edge |
					| u v |
					map := BVCArchitectPlotMap on: grid.
					u := v := 1024.
					edge = #positiveU ifTrue: [ u := 2040 ].
					edge = #negativeU ifTrue: [ u := 0 ].
					edge = #positiveV ifTrue: [ v := 2040 ].
					edge = #negativeV ifTrue: [ v := 0 ].
					a := grid
							addressAtFace: face
							course: 1324
							u: u
							v: v.
					b := grid plotNeighbourOf: a across: edge.
					c := grid
							plotNeighbourOf: a
							across: (u = 1024 ifTrue: [ #positiveU ] ifFalse: [ #positiveV ]).
					d := grid plotNeighbourOf: c across: edge.
					self foundAt: a.
					{b.
						c.
						d} do: [ :p | self assert: (map add: p to: 'farm') isAllowed ].
					self assert: (map compactnessAt: d) = 100.
					self assert: (map remove: b from: 'farm') isAllowed.
					self assert: (map remove: c from: 'farm') reason equals: #disconnected ] ]
]

{ #category : 'tests' }
BVCArchitectPlotMapTest >> testBeaconPermissions [
    | area change cell |
    self foundAt:(self x:0 y:0).
    cell := self x:1 y:0.
    area := map areaForBeacon:'first'.
    change := [:action :player :value |
        map setPermission:action for:player to:value in:'farm' by:'Jupiter'].
    area permissionActions do:[:a|
        self assert:(area permissionFor:'Ada' action:a) equals:((#(connect reserve) includes:a) ifTrue:[#ask] ifFalse:[#deny]).
        self assert:(area permissionFor:'Jupiter' action:a) equals:#allow].
    self deny:(change value:#manage value:nil value:#allow) isAllowed.
    self deny:(change value:#mine value:'Ada' value:#ask) isAllowed.
    self deny:(change value:#build value:'Jupiter' value:#deny) isAllowed.
    self assert:(change value:#build value:nil value:#allow) isAllowed.
    self assert:(change value:#build value:'Ada' value:#deny) isAllowed.
    self assert:(area permissionFor:'Ada' action:#build) equals:#deny.
    self assert:(area permissionFor:'Grace' action:#build) equals:#allow.
    self assert:(change value:#build value:'Ada' value:#inherit) isAllowed.
    self assert:(area permissionFor:'Ada' action:#build) equals:#allow.
    self assert:(area permissionFor:'Ada' action:#fixtures) equals:#deny.
    self assert:(change value:#connect value:nil value:#deny) isAllowed.
    self assert:(change value:#connect value:'Ada' value:#ask) isAllowed.
    self assert:(area permissionFor:'Ada' action:#connect) equals:#ask.
    self assert:(area permissionFor:'Grace' action:#connect) equals:#deny.
    self assert:(change value:#manage value:'Ada' value:#allow) isAllowed.
    self deny:(map setPermission:#build for:'Grace' to:#allow in:'farm' by:'Ada') isAllowed.
    self assert:(area displayColour:123 by:'Ada').
    self assert:(map surveyEdit:cell standing:cell by:'Ada' adding:true area:'farm' request:'add') equals:#allowed.
    self assert:(area owner) equals:'Jupiter'.
    self assert:(change value:#manage value:'Ada' value:#inherit) isAllowed.
    self deny:(area displayColour:456 by:'Ada').
    self deny:(map surveyTarget:cell standing:cell by:'Ada' adding:false) second isAllowed
]

{ #category : 'tests' }
BVCArchitectPlotMapTest >> testBeaconRelocationAndRelease [
	| a b area |
	a := self x: 0 y: 0.
	b := self x: 1 y: 0.
	self foundAt: a.
	area := map areaAt: a.
	self assert: area name equals: 'Riverside Farm'.
	self assert: area owner equals: 'Jupiter'.
	self assert: (map areaForBeacon: 'first') == area.
	self
		assert: (map
				addBeacon: 'second'
				at: b
				in: 'farm') reason
		equals: #notMember.
	self addX: 1 y: 0.
	self
		assert: (map
				addBeacon: 'second'
				at: b
				in: 'farm') isAllowed.
	self assert: (map areaForBeacon: 'second') == area.
	self assert: area beaconCount equals: 2.
	self
		assert: (map
				addBeacon: 'first'
				at: b
				in: 'farm') reason
		equals: #duplicateBeacon.
	self assert: (map remove: a from: 'farm') reason equals: #beaconPresent.
	self assert: (map removeBeacon: 'first') isAllowed.
	self assert: (map areaAt: a) == area.
	self assert: (map remove: a from: 'farm') isAllowed.
	self assert: (map areaAt: a) isNil.
	self addX: 0 y: 0.
	self assert: (map removeBeacon: 'second') isAllowed.
	self assert: (map areaAt: b) isNil.
	self assert: (map areaAt: a) isNil.
	self assert: (map areaForBeacon: 'second') isNil.
	self assert: (map areaNamedById: 'farm') isNil.
	self assert: (map removeBeacon: 'second') reason equals: #unknownBeacon
]

{ #category : 'tests' }
BVCArchitectPlotMapTest >> testBridgeCannotMergeIntoRestrictedStrip [
	| gap |
	self foundAt: (self x: 0 y: 0).
	1 to: 4 do: [ :i | self addX: i y: 0 ].
	gap := self x: 5 y: 0.
	self
		assert: (map
				found: 'mill'
				named: 'Mill'
				owner: 'Jupiter'
				beacon: 'second'
				at: (self x: 6 y: 0)) isAllowed.
	7
		to: 10
		do: [ :i | self assert: (map add: (self x: i y: 0) to: 'mill') isAllowed ].
	self assert: (map add: gap to: 'farm') reason equals: #compactness.
	self assert: (map areaAt: gap) isNil.
	self assert: (map holdingAt: (self x: 10 y: 0)) size equals: 5
]

{ #category : 'tests' }
BVCArchitectPlotMapTest >> testCoreAndAllOutwardContacts [
	| parents children parent child |
	self foundAt: grid coreAddress.
	self assert: (map compactnessAt: grid coreAddress) equals: 100.
	parents := OrderedCollection new.
	grid
		plotsAbove: grid coreAddress
		do: [ :p |
			parents add: p.
			self assert: (map add: p to: 'farm') reason equals: #vertical ].
	self assert: (map holdingAt: parents first) size equals: 6.
	self assert: (map compactnessAt: parents first) equals: 100.
	parent := parents first.
	children := OrderedCollection new.
	grid plotsAbove: parent do: [ :p | children add: p ].
	self assert: children size equals: 16.
	child := children last.
	self assert: (map add: child to: 'farm') reason equals: #vertical.
	self assert: (map remove: parent from: 'farm') reason equals: #disconnected.
	self assert: (map remove: child from: 'farm') isAllowed.
	self assert: (map remove: parent from: 'farm') isAllowed.
	self assert: (map plotsIn: 'farm') size equals: 6
]

{ #category : 'tests' }
BVCArchitectPlotMapTest >> testCourtyardAndDiagonal [
	| plots |
	plots := Set new.
	0
		to: 4
		do: [ :x |
			0
				to: 4
				do: [ :y |
					((#(0 4) includes: x) or: [ #(0 4) includes: y ])
						ifTrue: [ plots add: (self x: x y: y) ] ] ].
	self assert: plots size equals: 16.
	self assert: (BVCArchitectPlotSpan new compactnessOf: plots on: grid) = 80.
	plots := Set new.
	0
		to: 7
		do: [ :i |
			plots
				add: (self x: i y: i);
				add: (self x: i + 1 y: i) ].
	self
		assert: ((BVCArchitectPlotSpan new compactnessOf: plots on: grid) - 46.9776) abs < 0.001
]

{ #category : 'plotting' }
BVCArchitectPlotMapTest >> testEditFootprintAcrossSeamAndCore [
    | point |
    self foundAt: (grid addressAtX: 936.8 y: 0 z: 937.1).
    point := #(937.1 0 936.8).
    self assert: (map allows: #mine by: 'Grace' at: (grid addressAtX: point first y: 0 z: point last)).
    self deny: (map allows: #mine by: 'Grace' around: point extent: #(0.5 0.5 0.5)).
    self assert: (map allows: #mine by: 'Jupiter' around: point extent: #(0.5 0.5 0.5)).
    self assert: (map allows: #mine by: 'Grace' around: #(0 0 0) extent: #(1 1 1)).
    self assert: (map found: 'core' named: 'Core' owner: 'Jupiter' beacon: 'second' at: grid coreAddress) isAllowed.
    self deny: (map allows: #mine by: 'Grace' around: #(0 0 5.1) extent: #(0.25 0.25 0.25))
]

{ #category : 'plotting' }
BVCArchitectPlotMapTest >> testEditPermissionsAcrossResolutionChange [
    | inner outer |
    inner := grid addressAtX: 0 y: 0 z: 1365.5.
    outer := grid addressAtX: 0 y: 0 z: 1366.5.
    self foundAt: inner.
    self assert: (map areaAt: outer) == (map areaAt: inner).
    self deny: (map allows: #mine by: 'Grace' around: #(0 0 1366) extent: #(0.5 0.5 0.5)).
    self assert: (map setPermission: #fixtures for: nil to: #allow in: 'farm' by: 'Jupiter') isAllowed.
    self deny: (map allows: #fixtures by: 'Grace' at: outer).
    self assert: (map setPermission: #build for: 'Grace' to: #allow in: 'farm' by: 'Jupiter') isAllowed.
    self assert: (map allows: #fixtures by: 'Grace' at: outer).
    self deny: (map allows: #mine by: 'Grace' at: outer).
    self assert: (map allows: #mine by: 'Grace' around: #(0 0 1380) extent: #(1 1 1))
]

{ #category : 'tests' }
BVCArchitectPlotMapTest >> testIndependentAreasWithOneOwner [
	| end bridge |
	self foundAt: (self x: 0 y: 0).
	self addX: 1 y: 0.
	self addX: 2 y: 0.
	end := self x: 2 y: 1.
	bridge := self x: 1 y: 0.
	self
		assert: (map
				found: 'mill'
				named: 'Riverside Mill'
				owner: 'Jupiter'
				beacon: 'second'
				at: end) isAllowed.
	#(1 0)
		do: [ :i | self assert: (map add: (self x: i y: 1) to: 'mill') isAllowed ].
	self assert: (map holdingAt: end) size equals: 6.
	self assert: (map remove: bridge from: 'farm') reason equals: #disconnected.
	self assert: (map remove: bridge from: 'mill') reason equals: #notMember.
	self
		assert: (map add: (self x: 1 y: 2) to: 'farm') reason
		equals: #disconnected.
	self assert: (map removeBeacon: 'second') isAllowed.
	self assert: (map holdingAt: bridge) size equals: 3.
	self assert: (map areaAt: end) isNil
]

{ #category : 'tests' }
BVCArchitectPlotMapTest >> testOnlyFaceContactsJoinAndBridgesMustRemain [
	| a b c |
	a := self x: 0 y: 0.
	b := self x: 1 y: 0.
	c := self x: 2 y: 0.
	self foundAt: a.
	self
		assert: (map add: (self x: 1 y: 1) to: 'farm') reason
		equals: #disconnected.
	self assert: (map add: c to: 'farm') reason equals: #disconnected.
	self addX: 1 y: 0.
	self addX: 2 y: 0.
	self
		assert: (map
				addBeacon: 'last'
				at: c
				in: 'farm') isAllowed.
	self assert: (map previewRemoval: b from: 'farm') reason equals: #disconnected.
	self assert: (map remove: b from: 'farm') reason equals: #disconnected.
	self assert: (map plotsIn: 'farm') size equals: 3.
	0 to: 2 do: [ :i | self addX: i y: 1 ].
	self assert: (map remove: b from: 'farm') isAllowed.
	self assert: (map plotsIn: 'farm') size equals: 5
]

{ #category : 'tests' }
BVCArchitectPlotMapTest >> testPreviewAndWarningThresholds [
	| candidate decision |
	self foundAt: (self x: 0 y: 0).
	1
		to: 8
		do: [ :x |
			candidate := self x: x y: 0.
			decision := map previewAddition: candidate to: 'farm'.
			self assert: (map areaAt: candidate) isNil.
			self assert: decision warns equals: x >= 7.
			self assert: decision isAllowed.
			self
				assert: (map add: candidate to: 'farm') compactness
				equals: decision compactness ].
	self assert: (decision compactness - 46.8521) abs < 0.001.
	candidate := self x: 9 y: 0.
	decision := map add: candidate to: 'farm'.
	self assert: decision reason equals: #compactness.
	self assert: decision isRestricted.
	self assert: (decision compactness - 44.4994) abs < 0.001.
	self assert: (map areaAt: candidate) isNil.
	self assert: (map plotsIn: 'farm') size equals: 9.
	self
		assert: (map
				found: 'end'
				named: 'End'
				owner: 'Jupiter'
				beacon: 'end'
				at: candidate) reason
		equals: #compactness.
	self
		assert: (map
				found: 'end'
				named: 'End'
				owner: 'Ada'
				beacon: 'end'
				at: candidate) reason
		equals: #conditional.
	self
		assert: (map
				setPermission: #connect
				for: 'Ada'
				to: #allow
				in: 'farm'
				by: 'Jupiter') isAllowed.
	self
		assert: (map
				found: 'end'
				named: 'End'
				owner: 'Ada'
				beacon: 'end'
				at: candidate) isAllowed.
	self assert: (map holdingAt: candidate) size equals: 1.
	self assert: (map holdingAt: (self x: 0 y: 0)) size equals: 9
]

{ #category : 'tests' }
BVCArchitectPlotMapTest >> testRecoveryAndVerticalExemption [
	| start before decision outer |
	self stripOfLength: 14.
	start := self x: 0 y: 0.
	before := map compactnessAt: start.
	self assert: before < 45.
	self
		assert: (map add: (self x: 14 y: 0) to: 'farm') reason
		equals: #compactness.
	decision := map add: (self x: 6 y: 1) to: 'farm'.
	self assert: decision isAllowed.
	self assert: decision isRestricted.
	self assert: decision compactness > before.
	0
		to: 13
		do: [ :i |
			grid
				plotsAbove: (self x: i y: 0)
				do: [ :a |
					outer := a.
					decision := map add: a to: 'farm'.
					self assert: decision reason equals: #vertical ] ].
	self assert: decision isRestricted.
	self assert: (map holdingAt: outer) size equals: 14.
	self assert: (map holdingAt: start) size equals: 15.
	self
		assert: (map add: (grid plotBelow: start) to: 'farm') reason
		equals: #vertical.
	self assert: (map holdingAt: (grid plotBelow: start)) size equals: 1
]

{ #category : 'tests' }
BVCArchitectPlotMapTest >> testRemovalReportsWorstSurvivingScore [
	| middle preview |
	self foundAt: (self x: 0 y: 0).
	1 to: 8 do: [ :x | self addX: x y: 0 ].
	middle := self x: 2 y: 0.
	1
		to: 3
		do: [ :x |
			grid
				plotsAbove: (self x: x y: 0)
				do: [ :p | self assert: (map add: p to: 'farm') isAllowed ] ].
	preview := map previewRemoval: middle from: 'farm'.
	self assert: preview isAllowed.
	self assert: (map holdingAt: middle) size equals: 9.
	self
		assert: (map remove: middle from: 'farm') compactness
		equals: preview compactness.
	self assert: preview compactness equals: (map compactnessAt: (self x: 8 y: 0)).
	self assert: preview compactness < (map compactnessAt: (self x: 0 y: 0))
]

{ #category : 'tests' }
BVCArchitectPlotMapTest >> testScopeAndSubdividedMembership [
	| a fine wrong |
	a := grid
			addressAtFace: #pz
			course: 1364
			u: 896
			v: 1208.
	fine := grid
			addressAtFace: #pz
			course: 1371
			u: 1807
			v: 2431.
	self foundAt: fine.
	self assert: (map areaAt: a) == (map areaAt: fine).
	self assert: (map plotsIn: 'farm') equals: (Set with: a).
	self
		assert: (map
				found: 'other'
				named: 'Field'
				owner: 'Ada'
				beacon: 'second'
				at: a) reason
		equals: #occupied.
	self assert: (map areaForBeacon: 'second') isNil.
	self assert: (map add: a to: 'farm') reason equals: #occupied.
	wrong := BVCArchitectPlanetGrid
			planet: 'FirstPlanet'
			version: 2
			coreRadiusMeters: 1.
	self should: [ map add: wrong coreAddress to: 'farm' ] raise: Error.
	self assert: (map plotsIn: 'farm') size equals: 1
]

{ #category : 'tests' }
BVCArchitectPlotMapTest >> testShortestUnfoldingAroundCornersAndOppositeFaces [
	| s |
	s := BVCArchitectPlotSpan new grid: grid course: 12.	"Two adjacent 4-wide faces. The direct strip gives 36, but the third face yields 32."
	self
		assert: (s
				from: #px
				corners: #(#(1 1))
				to: #py
				corners: #(#(3 1))
				improving: 0)
		equals: 32.
	self
		assert: (s
				from: #px
				corners: #(#(1 2))
				to: #py
				corners: #(#(3 2))
				improving: 0)
		equals: 36.
	self
		assert: (s
				from: #px
				corners: #(#(0 0))
				to: #nx
				corners: #(#(0 4))
				improving: 0)
		equals: 80.
	self
		assert: (s
				from: #px
				corners: #(#(2 2))
				to: #nx
				corners: #(#(2 2))
				improving: 0)
		equals: 64.
	self
		assert: (s
				from: #px
				corners: #(#(4 0))
				to: #py
				corners: #(#(0 0))
				improving: 0)
		equals: 0
]

{ #category : 'tests' }
BVCArchitectPlotMapTest >> testSplitAndRejoinHorizontalHoldings [
	| middle above |
	self foundAt: (self x: 0 y: 0).
	1 to: 8 do: [ :x | self addX: x y: 0 ].
	middle := self x: 4 y: 0.
	3
		to: 5
		do: [ :x |
			grid
				plotsAbove: (self x: x y: 0)
				do: [ :p |
					self assert: (map add: p to: 'farm') isAllowed.
					above := p ] ].
	self assert: (map remove: middle from: 'farm') isAllowed.
	self assert: (map holdingAt: (self x: 0 y: 0)) size equals: 4.
	self assert: (map holdingAt: (self x: 8 y: 0)) size equals: 4.
	self assert: (map holdingAt: above) size equals: 3.
	self assert: (map add: middle to: 'farm') isAllowed.
	self assert: (map holdingAt: middle) size equals: 9
]

{ #category : 'tests' }
BVCArchitectPlotMapTest >> testStalePreviewAfterRelease [
	| a b |
	a := self x: 0 y: 0.
	b := self x: 1 y: 0.
	self foundAt: a.
	self assert: (map previewAddition: b to: 'farm') isAllowed.
	self assert: (map removeBeacon: 'first') isAllowed.
	self assert: (map add: b to: 'farm') reason equals: #unknownArea.
	self assert: (map previewRemoval: a from: 'farm') reason equals: #unknownArea.
	self assert: (map areaAt: b) isNil
]

{ #category : 'tests' }
BVCArchitectPlotMapTest >> testSurveyAreaSelection [
    | west east centre pick area seen |
    west := self x: 0 y: 0.
    centre := self x: 1 y: 0.
    east := self x: 2 y: 0.
    self foundAt: west.
    self assert: (map found: 'mill' named: 'Mill' owner: 'Jupiter' beacon: 'b' at: east) isAllowed.
    pick := [:foot | map surveyTarget: centre standing: foot by: 'Jupiter' adding: true].
    self assert: (pick value: centre) second reason equals: #ambiguous.
    self assert: (pick value: east) first identifier equals: 'mill'.
    area := (pick value: west) first.
    self assert: area identifier equals: 'farm'.
    self deny: (area displayColour: 123 by: 'Ada').
    self assert: (area displayColour: 123 by: 'Jupiter').
    self assert: (map add: centre to: 'farm') isAllowed.
    self assert: (map addBeacon: 'another' at: centre in: 'farm') isAllowed.
    self assert: (map areaForBeacon: 'another') displayColour equals: 123.
    self assert: (map surveyTarget: centre standing: east by: 'Jupiter' adding: false) first == area.
    self assert: (map surveyTarget: centre standing: east by: 'Ada' adding: false) second reason equals: #denied.
    seen := Set new.
    map surveyAround: west and: centre do: [:anchor :each | each ifNotNil: [seen add: anchor]].
    self assert: seen size equals: 3
]

{ #category : 'tests' }
BVCArchitectPlotMapTest >> testSurveyBoundaryContext [
    | foot target seen |
    foot := self x: 0 y: 0.
    target := self x: 16 y: 0.
    seen := Set new.
    map surveyAround: target and: foot do: [:anchor :area | seen add: anchor].
    self assert: (seen includes: (self x: 4 y: 0)).
    self assert: (seen includes: (self x: 16 y: 4)).
    self deny: (seen includes: (self x: 5 y: 0)).
    self deny: (seen includes: (self x: 16 y: 5))
]

{ #category : 'tests' }
BVCArchitectPlotMapTest >> testThresholdEquality [
	| decision |
	decision := BVCArchitectPlotDecision new reason: #allowed score: 50.
	self assert: decision warns.
	decision := BVCArchitectPlotDecision new reason: #allowed score: 45.
	self assert: decision warns.
	self deny: decision isRestricted
]

{ #category : 'fixtures' }
BVCArchitectPlotMapTest >> x: x y: y [
	^ grid
		addressAtFace: #pz
		course: 1324
		u: (x + 100) * 8
		v: (y + 100) * 8
]
