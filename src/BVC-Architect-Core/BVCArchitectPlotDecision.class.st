"
The result of checking a proposed plot. Compactness is the projected percentage when a footprint was measured.
"
Class {
	#name : 'BVCArchitectPlotDecision',
	#superclass : 'Object',
	#instVars : [
		'reason',
		'compactness',
		'interests'
	],
	#category : 'BVC-Architect-Core',
	#package : 'BVC-Architect-Core'
}

{ #category : 'private' }
BVCArchitectPlotDecision >> applyInterests: affected [
	"Keyed by named area. Refusal takes precedence over unanswered interests."

	interests := affected.
	interests
		valuesDo: [ :entry |
			entry last = #deny ifTrue: [ reason := #denied ].
			(entry last = #ask and: [ reason ~= #denied ])
				ifTrue: [ reason := #conditional ] ]
]

{ #category : 'accessing' }
BVCArchitectPlotDecision >> compactness [
	^ compactness
]

{ #category : 'accessing' }
BVCArchitectPlotDecision >> interests [
	"Each pair of area ID and action maps to its owner and standing response."

	| result |
	result := Dictionary new.
	interests
		ifNotNil: [ interests
				keysAndValuesDo: [ :key :entry |
					result
						at: {key first copy.
								key last}
						put: {entry first copy.
								entry last} ] ].
	^ result
]

{ #category : 'accessing' }
BVCArchitectPlotDecision >> isAllowed [
	^ #(allowed vertical) includes: reason
]

{ #category : 'accessing' }
BVCArchitectPlotDecision >> isRestricted [
	^ compactness notNil and: [ compactness < 45 ]
]

{ #category : 'accessing' }
BVCArchitectPlotDecision >> reason [
	^ reason
]

{ #category : 'initialization' }
BVCArchitectPlotDecision >> reason: aSymbol score: percentage [
	reason := aSymbol.
	compactness := percentage
]

{ #category : 'accessing' }
BVCArchitectPlotDecision >> stakeholders [
	| players |
	players := Set new.
	self interests
		valuesDo: [ :entry | entry last = #ask ifTrue: [ players add: entry first ] ].
	^ players
]

{ #category : 'accessing' }
BVCArchitectPlotDecision >> warns [
	^ compactness notNil and: [ compactness <= 50 ]
]
