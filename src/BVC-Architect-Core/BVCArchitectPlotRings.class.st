"
Visit distinct horizontal positions in successive complete rings on the Architect grid.
"
Class {
	#name : 'BVCArchitectPlotRings',
	#superclass : 'Object',
	#instVars : [
		'grid'
	],
	#category : 'BVC-Architect-Core',
	#package : 'BVC-Architect-Core'
}

{ #category : 'private' }
BVCArchitectPlotRings >> around: anchor do: visit [
	"Step along U then parallel to the original V edge, even when the adjacent face rotates."

	| vAxis |
	anchor isCore ifTrue: [ ^ self ].
	vAxis := (grid axesForFace: anchor face) third abs.
	#(positiveV negativeV)
		do: [ :edge | visit value: (grid plotNeighbourOf: anchor across: edge) ].
	#(positiveU negativeU)
		do: [ :edge |
			| side parallel |
			side := grid plotNeighbourOf: anchor across: edge.
			visit value: side.
			parallel := (grid axesForFace: side face) third abs = vAxis
					ifTrue: [ #(positiveV negativeV) ]
					ifFalse: [ #(positiveU negativeU) ].
			parallel
				do: [ :along | visit value: (grid plotNeighbourOf: side across: along) ] ]
]

{ #category : 'enumerating' }
BVCArchitectPlotRings >> from: anchors through: limit do: visit [
	| seen frontier |
	seen := anchors asSet copy.
	frontier := anchors.
	1
		to: limit
		do: [ :distance |
			| next |
			next := Set new.
			frontier
				do: [ :a | self around: a do: [ :p | (seen includes: p) ifFalse: [ next add: p ] ] ].
			next isEmpty ifTrue: [ ^ self ].
			visit value: next value: distance.
			seen addAll: next.
			frontier := next ]
]

{ #category : 'initialization' }
BVCArchitectPlotRings >> grid: aGrid [
	grid := aGrid
]

{ #category : 'measuring' }
BVCArchitectPlotRings >> widthFor: plots stars: stars [
	"The first ring is automatic. Charge only whole additional rings."

	| remaining width |
	remaining := plots size * (stars + 1) // 4.
	width := 0.
	self
		from: plots
		through: stars + 2
		do: [ :ring :distance |
			distance > 1
				ifTrue: [ remaining := remaining - ring size.
					remaining < 0 ifTrue: [ ^ width ].
					width := width + 1 ] ].
	^ width
]
