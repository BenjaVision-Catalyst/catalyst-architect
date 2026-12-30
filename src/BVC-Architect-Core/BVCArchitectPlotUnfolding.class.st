"
A face laid flat in the initial face plane. Track the edges a straight route must cross in order.
"
Class {
	#name : 'BVCArchitectPlotUnfolding',
	#superclass : 'Object',
	#instVars : [
		'axes',
		'x',
		'y',
		'crossings'
	],
	#category : 'BVC-Architect-Core',
	#package : 'BVC-Architect-Core'
}

{ #category : 'enumerating' }
BVCArchitectPlotUnfolding >> across: axis sign: sign side: n [
	"Rotate around the shared edge. The previous normal becomes a tangent."

	| orientation offset edge |
	orientation := axes copy.
	orientation at: 1 put: (axes at: axis + 1) * sign.
	orientation at: axis + 1 put: axes first * sign negated.
	offset := {x.
			y}.
	edge := {axis.
			(offset at: axis) + (sign > 0 ifTrue: [ n ] ifFalse: [ 0 ]).
			offset at: 3 - axis}.
	offset at: axis put: (offset at: axis) + (sign * n).
	^ self class new
		axes: orientation
		x: offset first
		y: offset second
		crossings: (crossings copyWith: edge)
]

{ #category : 'initialization' }
BVCArchitectPlotUnfolding >> axes: orientation x: left y: bottom crossings: edges [
	axes := orientation.
	x := left.
	y := bottom.
	crossings := edges
]

{ #category : 'measuring' }
BVCArchitectPlotUnfolding >> coordinate: point along: axis side: n [
	| value |
	value := point at: axis abs.
	^ axis > 0 ifTrue: [ value ] ifFalse: [ n - value ]
]

{ #category : 'measuring' }
BVCArchitectPlotUnfolding >> distanceFrom: origin to: corner side: n improving: best [
	"Squared distances and seam intersections use only integers. Reject unfolded images whose straight line misses a finite edge."

	| dx dy squared |
	dx := x
			+ (self
					coordinate: corner
					along: axes second
					side: n) - origin first.
	dy := y
			+ (self
					coordinate: corner
					along: axes third
					side: n) - origin second.
	squared := dx * dx + (dy * dy).
	(best notNil and: [ squared >= best ]) ifTrue: [ ^ best ].
	crossings
		do: [ :edge |
			| across along offset start delta |
			across := edge first = 1 ifTrue: [ dx ] ifFalse: [ dy ].
			along := edge first = 1 ifTrue: [ dy ] ifFalse: [ dx ].
			offset := edge second - (origin at: edge first).
			start := (origin at: 3 - edge first) - edge third.
			delta := start * across + (offset * along).
			(delta between: (0 min: n * across) and: (0 max: n * across))
				ifFalse: [ ^ best ] ].
	^ squared
]

{ #category : 'accessing' }
BVCArchitectPlotUnfolding >> length [
	^ crossings size
]

{ #category : 'measuring' }
BVCArchitectPlotUnfolding >> project: point side: n [
	^ {x
			+ (self
					coordinate: point
					along: axes second
					side: n).
		y
			+ (self
					coordinate: point
					along: axes third
					side: n)}
]

{ #category : 'enumerating' }
BVCArchitectPlotUnfolding >> routesTo: normal side: n visited: visited into: routes [
	"A shortest straight segment in a net never revisits a face or reverses either planar direction."

	| next |
	axes first = normal
		ifTrue: [ routes add: self.
			^ self ].
	next := visited copyWith: axes first.
	#(-1 1)
		do: [ :sign |
			(sign * x >= 0 and: [ (next includes: sign * axes second) not ])
				ifTrue: [ (self
						across: 1
						sign: sign
						side: n)
						routesTo: normal
						side: n
						visited: next
						into: routes ].
			(sign * y >= 0 and: [ (next includes: sign * axes third) not ])
				ifTrue: [ (self
						across: 2
						sign: sign
						side: n)
						routesTo: normal
						side: n
						visited: next
						into: routes ] ]
]
