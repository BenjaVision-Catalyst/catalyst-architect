"
Measures the greatest shortest cube-surface distance between occupied plot corners in one radial band.
"
Class {
	#name : 'BVCArchitectPlotSpan',
	#superclass : 'Object',
	#instVars : [
		'grid',
		'side'
	],
	#category : 'BVC-Architect-Core',
	#package : 'BVC-Architect-Core'
}

{ #category : 'private' }
BVCArchitectPlotSpan >> boundsFor: corners via: strip [
	"The shortest face sequence is a straight strip, giving an upper bound on every geodesic."

	| left right top bottom |
	corners
		do: [ :corner |
			| p |
			p := strip project: corner side: side.
			left
				ifNil: [ left := right := p first.
					top := bottom := p second ].
			left := left min: p first.
			right := right max: p first.
			top := top min: p second.
			bottom := bottom max: p second ].
	^ {left.
		right.
		top.
		bottom}
]

{ #category : 'measuring' }
BVCArchitectPlotSpan >> compactnessOf: plots on: aGrid [
	"One nonempty lateral component in canonical plot anchors."

	| first squared |
	first := plots anyOne.
	first isCore ifTrue: [ ^ 100 ].
	self grid: aGrid course: first course.
	squared := self spanSquared: plots.
	^ 100 min: 100 * (2 * plots size / squared) asFloat sqrt
]

{ #category : 'private' }
BVCArchitectPlotSpan >> cubeCorner: pair axes: axes [
	| point |
	point := Array new: 3.
	axes
		with: {side.
				pair first.
				pair second}
		do: [ :axis :value | point at: axis abs put: (axis > 0 ifTrue: [ value ] ifFalse: [ side - value ]) ].
	^ point
]

{ #category : 'private' }
BVCArchitectPlotSpan >> distanceFrom: origin to: corner routes: routes improving: lower [
	| shortest |
	routes
		do: [ :path |
			shortest := path
					distanceFrom: origin
					to: corner
					side: side
					improving: shortest.
			(shortest notNil and: [ shortest <= lower ]) ifTrue: [ ^ lower ] ].
	^ shortest
]

{ #category : 'measuring' }
BVCArchitectPlotSpan >> from: face corners: points to: other corners: targets improving: lower [
	| routes axes best corners bounds |
	axes := grid axesForFace: other.
	routes := self routesFrom: face to: other.
	corners := targets asArray collect: [ :p | self cubeCorner: p axes: axes ].
	bounds := self boundsFor: corners via: routes first.
	best := lower.
	points
		do: [ :origin |
			| dx dy |
			dx := origin first - bounds first max: bounds second - origin first.
			dy := origin second - bounds third max: bounds fourth - origin second.
			dx squared + dy squared > best
				ifTrue: [ corners
						do: [ :corner |
							best := self
									distanceFrom: origin
									to: corner
									routes: routes
									improving: best ] ] ].
	^ best
]

{ #category : 'initialization' }
BVCArchitectPlotSpan >> grid: aGrid course: course [
	grid := aGrid.
	side := (grid resolutionForCourse: course) // 8
]

{ #category : 'measuring' }
BVCArchitectPlotSpan >> planarSpan: points improving: lower [
	"For a fixed column only its two extrema can realise the greatest planar distance."

	| columns best |
	columns := Dictionary new.
	points
		do: [ :p |
			| bounds |
			bounds := columns
					at: p first
					ifAbsentPut: [ {p second.
							p second} ].
			bounds at: 1 put: (bounds first min: p second).
			bounds at: 2 put: (bounds second max: p second) ].
	best := lower.
	columns
		keysAndValuesDo: [ :u :a |
			columns
				keysAndValuesDo: [ :v :b |
					u <= v
						ifTrue: [ | dy |
							dy := a last - b first max: b last - a first.
							best := best max: (u - v) squared + dy squared ] ] ].
	^ best
]

{ #category : 'private' }
BVCArchitectPlotSpan >> routesFrom: face to: other [
	| start routes |
	routes := OrderedCollection new.
	start := BVCArchitectPlotUnfolding new
			axes: (grid axesForFace: face)
			x: 0
			y: 0
			crossings: #().
	start
		routesTo: (grid axesForFace: other) first
		side: side
		visited: #()
		into: routes.
	^ routes asSortedCollection: [ :a :b | a length < b length ]
]

{ #category : 'measuring' }
BVCArchitectPlotSpan >> spanSquared: plots [
	| faces best |
	faces := Dictionary new.
	plots
		do: [ :plot |
			| u v points |
			u := plot u // 8.
			v := plot v // 8.
			points := faces at: plot face ifAbsentPut: [ Set new ].
			points
				add: {u.
						v};
				add: {u + 1.
						v};
				add: {u + 1.
						v + 1};
				add: {u.
						v + 1} ].
	best := 0.
	faces
		keysAndValuesDo: [ :face :points |
			best := self planarSpan: points improving: best.
			faces
				keysAndValuesDo: [ :other :targets |
					(grid faces indexOf: face) < (grid faces indexOf: other)
						ifTrue: [ best := self
									from: face
									corners: points
									to: other
									corners: targets
									improving: best ] ] ].
	^ best
]
