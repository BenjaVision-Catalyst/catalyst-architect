"
The result of checking a proposed plot. Compactness is the projected percentage when a footprint was measured.
"
Class {
	#name : 'BVCArchitectPlotDecision',
	#superclass : 'Object',
	#instVars : [
		'reason',
		'compactness'
	],
	#category : 'BVC-Architect-Core',
	#package : 'BVC-Architect-Core'
}

{ #category : 'accessing' }
BVCArchitectPlotDecision >> compactness [
	^ compactness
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
BVCArchitectPlotDecision >> warns [
	^ compactness notNil and: [ compactness <= 50 ]
]
