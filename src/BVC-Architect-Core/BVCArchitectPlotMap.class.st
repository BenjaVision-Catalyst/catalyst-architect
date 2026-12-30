"
Permanent plot membership for one world and one versioned planet grid. All changes run on the owning writer after authorization.
"
Class {
	#name : 'BVCArchitectPlotMap',
	#superclass : 'Object',
	#instVars : [
		'grid',
		'areas',
		'byPlot',
		'byBeacon'
	],
	#category : 'BVC-Architect-Core',
	#package : 'BVC-Architect-Core'
}

{ #category : 'instance creation' }
BVCArchitectPlotMap class >> on: aGrid [
	^ self new initializeOn: aGrid
]

{ #category : 'private' }
BVCArchitectPlotMap >> accepted [
	^ BVCArchitectPlotDecision new reason: #allowed score: nil
]

{ #category : 'editing' }
BVCArchitectPlotMap >> add: cell to: areaId [
	| anchor area decision |
	area := areas at: areaId ifAbsent: [ ^ self reject: #unknownArea ].
	anchor := grid plotAnchorFor: cell.
	decision := self checkAddition: anchor to: area.
	decision isAllowed ifTrue: [ byPlot at: anchor put: area ].
	^ decision
]

{ #category : 'beacons' }
BVCArchitectPlotMap >> addBeacon: beaconId at: cell in: areaId [
	| area anchor |
	self requireString: beaconId.
	area := areas at: areaId ifAbsent: [ ^ self reject: #unknownArea ].
	anchor := grid plotAnchorFor: cell.
	(byBeacon includesKey: beaconId) ifTrue: [ ^ self reject: #duplicateBeacon ].
	(byPlot at: anchor ifAbsent: [ nil ]) == area
		ifFalse: [ ^ self reject: #notMember ].
	self
		install: beaconId
		at: anchor
		in: area.
	^ self accepted
]

{ #category : 'accessing' }
BVCArchitectPlotMap >> areaAt: cell [
	^ byPlot at: (grid plotAnchorFor: cell) ifAbsent: [ nil ]
]

{ #category : 'accessing' }
BVCArchitectPlotMap >> areaForBeacon: beaconId [
	^ byBeacon at: beaconId ifAbsent: [ nil ]
]

{ #category : 'accessing' }
BVCArchitectPlotMap >> areaNamedById: areaId [
	^ areas at: areaId ifAbsent: [ nil ]
]

{ #category : 'private' }
BVCArchitectPlotMap >> assessmentAt: anchor owner: ownerId vertical: vertical [
	| projected decision |
	projected := self horizontalFrom: anchor owner: ownerId.
	decision := BVCArchitectPlotDecision new
			reason: (vertical ifTrue: [ #vertical ] ifFalse: [ #allowed ])
			score: (self score: projected).
	(vertical or: [ decision isRestricted not ]) ifTrue: [ ^ decision ].	"For a restricted merge every contributing holding must already be restricted and improve."
	projected remove: anchor.
	[ projected isEmpty ]
		whileFalse: [ | prior |
			prior := self horizontalFrom: projected anyOne owner: ownerId.
			(self score: prior) >= decision compactness
				ifTrue: [ ^ BVCArchitectPlotDecision new
						reason: #compactness
						score: decision compactness ].
			projected removeAll: prior ].
	^ decision
]

{ #category : 'private' }
BVCArchitectPlotMap >> checkAddition: anchor to: area [
	(byPlot includesKey: anchor) ifTrue: [ ^ self reject: #occupied ].
	self
		radialTo: anchor
		do: [ :a |
			(byPlot at: a ifAbsent: [ nil ]) == area
				ifTrue: [ ^ self
						assessmentAt: anchor
						owner: area owner
						vertical: true ] ].
	self
		lateralTo: anchor
		do: [ :a |
			(byPlot at: a ifAbsent: [ nil ]) == area
				ifTrue: [ ^ self
						assessmentAt: anchor
						owner: area owner
						vertical: false ] ].
	^ self reject: #disconnected
]

{ #category : 'private' }
BVCArchitectPlotMap >> checkRemoval: anchor from: area [
	| remaining |
	(byPlot at: anchor ifAbsent: [ nil ]) == area
		ifFalse: [ ^ self reject: #notMember ].
	(area hasBeaconAt: anchor) ifTrue: [ ^ self reject: #beaconPresent ].	"In a connected area every component after removal must touch the removed plot."
	remaining := self
			connectedTo: area beaconPlot
			in: area
			excluding: anchor.
	self
		lateralTo: anchor
		do: [ :a |
			((byPlot at: a ifAbsent: [ nil ]) == area and: [ (remaining includes: a) not ])
				ifTrue: [ ^ self reject: #disconnected ] ].
	self
		radialTo: anchor
		do: [ :a |
			((byPlot at: a ifAbsent: [ nil ]) == area and: [ (remaining includes: a) not ])
				ifTrue: [ ^ self reject: #disconnected ] ].
	^ BVCArchitectPlotDecision new
		reason: #allowed
		score: (self scoreAfterRemoving: anchor owner: area owner)
]

{ #category : 'accessing' }
BVCArchitectPlotMap >> compactnessAt: cell [
	| plots |
	plots := self holdingAt: cell.
	plots isEmpty ifTrue: [ ^ nil ].
	^ self score: plots
]

{ #category : 'private' }
BVCArchitectPlotMap >> componentFrom: seed adjacent: visit accepting: accepts [
	"Visit only the affected connected component. Include the proposed seed even before publication."

	| result queue |
	result := Set with: seed.
	queue := OrderedCollection with: seed.
	[ queue isEmpty ]
		whileFalse: [ visit
				value: queue removeFirst
				value: [ :each |
					((result includes: each) not and: [ accepts value: each ])
						ifTrue: [ result add: each.
							queue addLast: each ] ] ].
	^ result
]

{ #category : 'private' }
BVCArchitectPlotMap >> connectedTo: seed in: area excluding: omitted [
	^ self
		componentFrom: seed
		adjacent: [ :a :visit |
			self lateralTo: a do: visit.
			self radialTo: a do: visit ]
		accepting: [ :a | a ~= omitted and: [ (byPlot at: a ifAbsent: [ nil ]) == area ] ]
]

{ #category : 'beacons' }
BVCArchitectPlotMap >> found: areaId named: aName owner: ownerId beacon: beaconId at: cell [
	| anchor area decision |
	{areaId.
		aName.
		ownerId.
		beaconId} do: [ :each | self requireString: each ].
	anchor := grid plotAnchorFor: cell.
	(areas includesKey: areaId) ifTrue: [ ^ self reject: #duplicateArea ].
	(byBeacon includesKey: beaconId) ifTrue: [ ^ self reject: #duplicateBeacon ].
	(byPlot includesKey: anchor) ifTrue: [ ^ self reject: #occupied ].
	decision := self
			assessmentAt: anchor
			owner: ownerId
			vertical: false.
	decision isAllowed ifFalse: [ ^ decision ].
	area := BVCArchitectPlottedArea new
			identifier: areaId
			named: aName
			owner: ownerId.
	self
		install: beaconId
		at: anchor
		in: area.
	areas at: areaId copy put: area.
	byPlot at: anchor put: area.
	^ decision
]

{ #category : 'accessing' }
BVCArchitectPlotMap >> holdingAt: cell [
	"Only this owner's contiguous horizontal component at this elevation."

	| anchor area |
	anchor := grid plotAnchorFor: cell.
	area := byPlot at: anchor ifAbsent: [ ^ Set new ].
	^ self horizontalFrom: anchor owner: area owner
]

{ #category : 'private' }
BVCArchitectPlotMap >> horizontalFrom: seed owner: ownerId [
	^ self
		horizontalFrom: seed
		owner: ownerId
		excluding: nil
]

{ #category : 'private' }
BVCArchitectPlotMap >> horizontalFrom: seed owner: ownerId excluding: omitted [
	^ self
		componentFrom: seed
		adjacent: [ :a :visit | self lateralTo: a do: visit ]
		accepting: [ :a |
			| area |
			area := byPlot at: a ifAbsent: [ nil ].
			a ~= omitted and: [ area notNil and: [ area owner = ownerId ] ] ]
]

{ #category : 'initialization' }
BVCArchitectPlotMap >> initializeOn: aGrid [
	grid := aGrid.
	areas := Dictionary new.
	byPlot := Dictionary new.
	byBeacon := Dictionary new
]

{ #category : 'private' }
BVCArchitectPlotMap >> install: beaconId at: anchor in: area [
	area install: beaconId at: anchor.
	byBeacon at: beaconId copy put: area
]

{ #category : 'private' }
BVCArchitectPlotMap >> lateralTo: anchor do: aBlock [
	anchor isCore ifTrue: [ ^ self ].
	#(positiveU negativeU positiveV negativeV)
		do: [ :edge | aBlock value: (grid plotNeighbourOf: anchor across: edge) ]
]

{ #category : 'accessing' }
BVCArchitectPlotMap >> plotsIn: areaId [
	| area |
	area := areas at: areaId.
	^ self
		connectedTo: area beaconPlot
		in: area
		excluding: nil
]

{ #category : 'checking' }
BVCArchitectPlotMap >> previewAddition: cell to: areaId [
	^ self
		checkAddition: (grid plotAnchorFor: cell)
		to: (areas at: areaId ifAbsent: [ ^ self reject: #unknownArea ])
]

{ #category : 'checking' }
BVCArchitectPlotMap >> previewRemoval: cell from: areaId [
	^ self
		checkRemoval: (grid plotAnchorFor: cell)
		from: (areas at: areaId ifAbsent: [ ^ self reject: #unknownArea ])
]

{ #category : 'private' }
BVCArchitectPlotMap >> radialTo: anchor do: aBlock [
	(grid plotBelow: anchor) ifNotNil: [ :below | aBlock value: below ].
	grid plotsAbove: anchor do: aBlock
]

{ #category : 'private' }
BVCArchitectPlotMap >> reject: reason [
	^ BVCArchitectPlotDecision new reason: reason score: nil
]

{ #category : 'editing' }
BVCArchitectPlotMap >> remove: cell from: areaId [
	| anchor decision |
	anchor := grid plotAnchorFor: cell.
	decision := self
			checkRemoval: anchor
			from: (areas at: areaId ifAbsent: [ ^ self reject: #unknownArea ]).
	decision isAllowed ifTrue: [ byPlot removeKey: anchor ].
	^ decision
]

{ #category : 'beacons' }
BVCArchitectPlotMap >> removeBeacon: beaconId [
	| area released |
	area := byBeacon at: beaconId ifAbsent: [ ^ self reject: #unknownBeacon ].
	area beaconCount = 1
		ifTrue: [ released := self plotsIn: area identifier.
			released do: [ :a | byPlot removeKey: a ].
			areas removeKey: area identifier ].
	area uninstall: beaconId.
	byBeacon removeKey: beaconId.
	^ self accepted
]

{ #category : 'private' }
BVCArchitectPlotMap >> requireString: value [
	(value isString and: [ value trimBoth notEmpty ])
		ifFalse: [ self error: 'Expected a nonempty identifier or name' ]
]

{ #category : 'private' }
BVCArchitectPlotMap >> score: anchors [
	^ BVCArchitectPlotSpan new compactnessOf: anchors on: grid
]

{ #category : 'private' }
BVCArchitectPlotMap >> scoreAfterRemoving: anchor owner: ownerId [
	"Report the lowest score among horizontal components affected by this removal."

	| neighbours lowest |
	neighbours := Set new.
	self
		lateralTo: anchor
		do: [ :a |
			byPlot
				at: a
				ifPresent: [ :area | area owner = ownerId ifTrue: [ neighbours add: a ] ] ].
	[ neighbours isEmpty ]
		whileFalse: [ | component score |
			component := self
					horizontalFrom: neighbours anyOne
					owner: ownerId
					excluding: anchor.
			score := self score: component.
			lowest := lowest ifNil: [ score ] ifNotNil: [ lowest min: score ].
			neighbours := neighbours difference: component ].
	^ lowest
]
