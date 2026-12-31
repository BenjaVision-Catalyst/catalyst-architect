"
One ordered draft or frozen application. The plot map owns its lifecycle. Coverage binds consent to each anchor, affected area instance and action.
"
Class {
	#name : 'BVCArchitectPlotProposal',
	#superclass : 'Object',
	#instVars : [
		'identifier',
		'applicant',
		'areaId',
		'target',
		'title',
		'beacon',
		'anchors',
		'deadline',
		'coverage',
		'approvals'
	],
	#category : 'BVC-Architect-Core',
	#package : 'BVC-Architect-Core'
}

{ #category : 'accessing' }
BVCArchitectPlotProposal >> anchors [
	^ anchors copy
]

{ #category : 'accessing' }
BVCArchitectPlotProposal >> applicant [
	^ applicant copy
]

{ #category : 'private' }
BVCArchitectPlotProposal >> approve: player [
	approvals := approvals asArray copyWith: player copy
]

{ #category : 'accessing' }
BVCArchitectPlotProposal >> areaId [
	^ areaId copy
]

{ #category : 'accessing' }
BVCArchitectPlotProposal >> beacon [
	^ beacon ifNotNil: [ beacon copy ]
]

{ #category : 'private' }
BVCArchitectPlotProposal >> checkOn: grid [
	(anchors notEmpty and: [ anchors asSet size = anchors size ])
		ifFalse: [ self error: 'Invalid proposal geometry' ].
	anchors
		do: [ :a | (grid plotAnchorFor: a) = a ifFalse: [ self error: 'Invalid proposal anchor' ] ].
	(approvals asSet difference: self stakeholders) isEmpty
		ifFalse: [ self error: 'Invalid recorded consent' ].
	self isPending
		ifTrue: [ (deadline isNumber and: [ self unanswered notEmpty ])
				ifFalse: [ self error: 'Invalid pending proposal' ] ]
		ifFalse: [ approvals isEmpty
				ifFalse: [ self error: 'Draft cannot have approvals' ] ]
]

{ #category : 'accessing' }
BVCArchitectPlotProposal >> deadline [
	^ deadline
]

{ #category : 'private' }
BVCArchitectPlotProposal >> geometry: cells coverage: interests [
	anchors := cells asArray copy.
	coverage := interests
]

{ #category : 'initialization' }
BVCArchitectPlotProposal >> id: requestId applicant: player area: id target: existing named: aName beacon: beaconId [
	identifier := requestId copy.
	applicant := player copy.
	areaId := id copy.
	target := existing.
	title := aName copy.
	beacon := beaconId ifNotNil: [ beaconId copy ].
	anchors := #().
	approvals := #()
]

{ #category : 'accessing' }
BVCArchitectPlotProposal >> identifier [
	^ identifier copy
]

{ #category : 'accessing' }
BVCArchitectPlotProposal >> interests [
	"Anchor, named area, owner, permission and standing rule at review."

	| result |
	result := OrderedCollection new.
	coverage
		keysAndValuesDo: [ :key :rule |
			| area |
			area := key second.
			result
				add: {key first.
						area identifier.
						area name.
						area owner.
						key last.
						rule} ].
	^ result asArray
]

{ #category : 'accessing' }
BVCArchitectPlotProposal >> isPending [
	^ deadline notNil
]

{ #category : 'private' }
BVCArchitectPlotProposal >> matches: current [
	"An Allow may replace an Ask. No new interests or newly required votes."

	coverage size = current size ifFalse: [ ^ false ].
	^ current keys
		allSatisfy: [ :key |
			(coverage includesKey: key)
				and: [ (current at: key) = #allow or: [ (coverage at: key) = #ask ] ] ]
]

{ #category : 'accessing' }
BVCArchitectPlotProposal >> name [
	^ title copy
]

{ #category : 'private' }
BVCArchitectPlotProposal >> restoreCoverageIndex [
	"Composite keys may have been inserted while STON references were unresolved."

	coverage rehash
]

{ #category : 'private' }
BVCArchitectPlotProposal >> shiftDeadlineBy: seconds [
	deadline ifNotNil: [ deadline := deadline + seconds ]
]

{ #category : 'accessing' }
BVCArchitectPlotProposal >> stakeholders [
	| result |
	result := Set new.
	coverage
		keysAndValuesDo: [ :key :rule | rule = #ask ifTrue: [ result add: key second owner ] ].
	^ result
]

{ #category : 'private' }
BVCArchitectPlotProposal >> submittedAt: seconds [
	deadline := seconds + (7 * 86400)
]

{ #category : 'accessing' }
BVCArchitectPlotProposal >> target [
	^ target
]

{ #category : 'accessing' }
BVCArchitectPlotProposal >> unanswered [
	^ self stakeholders difference: approvals
]
