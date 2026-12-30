"
Body-fixed cubed-sphere construction grid. Radial courses are one metre. Dyadic angular resolution increases outward, with exact face coordinates shared between seams and radial subdivisions.
"
Class {
	#name : 'BVCArchitectPlanetGrid',
	#superclass : 'Object',
	#instVars : [
		'planetId',
		'gridVersion',
		'coreRadiusMeters'
	],
	#category : 'BVC-Architect-Core',
	#package : 'BVC-Architect-Core'
}

{ #category : 'instance creation' }
BVCArchitectPlanetGrid class >> planet: aPlanetId version: aVersion coreRadiusMeters: aRadius [
	^ self new
		initializePlanet: aPlanetId
		version: aVersion
		coreRadiusMeters: aRadius
]

{ #category : 'addresses' }
BVCArchitectPlanetGrid >> addressAtFace: aFace course: aCourse u: aU v: aV [
	self
		validateFace: aFace
		course: aCourse
		u: aU
		v: aV.
	^ self
		newAddressAtFace: aFace
		course: aCourse
		u: aU
		v: aV
]

{ #category : 'addresses' }
BVCArchitectPlanetGrid >> addressAtX: x y: y z: z [
	| point magnitudes largest axis face coordinates cubePoint radius course resolution |
	point := {x.
			y.
			z}.
	radius := (x squared + y squared + z squared) asFloat sqrt.
	radius < coreRadiusMeters ifTrue: [ ^ self coreAddress ].
	magnitudes := point collect: [ :coordinate | coordinate abs ].
	largest := magnitudes max.
	axis := magnitudes indexOf: largest.
	face := self faceForAxis: axis * (point at: axis) sign.
	cubePoint := point collect: [ :coordinate | coordinate / largest ].
	coordinates := self coordinatesOf: cubePoint onFace: face.
	course := radius floor - coreRadiusMeters.
	resolution := self resolutionForCourse: course.
	^ self
		newAddressAtFace: face
		course: course
		u: (self indexForCoordinate: coordinates first resolution: resolution)
		v: (self indexForCoordinate: coordinates second resolution: resolution)
]

{ #category : 'contacts' }
BVCArchitectPlanetGrid >> addressBelow: address [
	| course ratio |
	self validateAddress: address.
	address isCore ifTrue: [ ^ nil ].
	address course = 0 ifTrue: [ ^ self coreAddress ].
	course := address course - 1.
	ratio := (self resolutionForCourse: address course)
			// (self resolutionForCourse: course).
	^ self
		newAddressAtFace: address face
		course: course
		u: address u // ratio
		v: address v // ratio
]

{ #category : 'addresses' }
BVCArchitectPlanetGrid >> addressFromArray: fields [
	(fields size = 6
		and: [ fields first = planetId and: [ fields second = gridVersion ] ])
		ifFalse: [ self error: 'Address belongs to a different planet or grid version' ].
	^ self
		addressAtFace: fields third
		course: fields fourth
		u: (fields at: 5)
		v: (fields at: 6)
]

{ #category : 'contacts' }
BVCArchitectPlanetGrid >> addressesAbove: address do: aBlock [
	| course resolution ratio |
	self validateAddress: address.
	course := address course + 1.
	resolution := self resolutionForCourse: course.
	address isCore
		ifTrue: [ self faces
				do: [ :face |
					0
						to: resolution - 1
						do: [ :row |
							0
								to: resolution - 1
								do: [ :column |
									aBlock
										value: (self
												newAddressAtFace: face
												course: course
												u: column
												v: row) ] ] ].
			^ self ].
	ratio := resolution // (self resolutionForCourse: address course).
	0
		to: ratio - 1
		do: [ :row |
			0
				to: ratio - 1
				do: [ :column |
					aBlock
						value: (self
								newAddressAtFace: address face
								course: course
								u: address u * ratio + column
								v: address v * ratio + row) ] ]
]

{ #category : 'private projection' }
BVCArchitectPlanetGrid >> axesForFace: aFace [
	"Signed axis indices for the normal, u and v. Positive v is planet north on the equatorial faces."

	^ #(#(1 2 3) #(-1 -2 3) #(2 -1 3) #(-2 1 3) #(3 1 2) #(-3 1 -2))
		at: (self faces indexOf: aFace)
]

{ #category : 'private projection' }
BVCArchitectPlanetGrid >> coordinateForEdge: anIndex resolution: resolution [
	^ (2 * anIndex - resolution) / resolution
]

{ #category : 'private projection' }
BVCArchitectPlanetGrid >> coordinatesOf: cubePoint onFace: aFace [
	| axes |
	axes := self axesForFace: aFace.
	^ {(cubePoint at: axes second abs) * axes second sign.
		(cubePoint at: axes third abs) * axes third sign}
]

{ #category : 'addresses' }
BVCArchitectPlanetGrid >> coreAddress [
	^ self
		newAddressAtFace: #core
		course: -1
		u: 0
		v: 0
]

{ #category : 'accessing' }
BVCArchitectPlanetGrid >> coreRadiusMeters [
	^ coreRadiusMeters
]

{ #category : 'geometry' }
BVCArchitectPlanetGrid >> cornersOf: address atOuterBoundary: isOuter [
	| radius resolution |
	self validateAddress: address.
	address isCore ifTrue: [ self error: 'The core is a sphere with no corners' ].
	radius := (self innerRadiusMetersForCourse: address course)
			+ (isOuter ifTrue: [ 1 ] ifFalse: [ 0 ]).
	resolution := self resolutionForCourse: address course.
	^ #(#(0 0) #(1 0) #(1 1) #(0 1))
		collect: [ :offset |
			| cubePoint lengthSquared scale |
			cubePoint := self
					cubePointOnFace: address face
					u: (self coordinateForEdge: address u + offset first resolution: resolution)
					v: (self
							coordinateForEdge: address v + offset second
							resolution: resolution).
			lengthSquared := cubePoint
					inject: 0
					into: [ :sum :coordinate | sum + coordinate squared ].
			scale := radius / lengthSquared asFloat sqrt.
			cubePoint collect: [ :coordinate | coordinate * scale ] ]
]

{ #category : 'private projection' }
BVCArchitectPlanetGrid >> cubePointOnFace: aFace u: uCoordinate v: vCoordinate [
	| axes point |
	axes := self axesForFace: aFace.
	point := Array new: 3.
	axes
		with: {1.
				uCoordinate.
				vCoordinate}
		do: [ :axis :coordinate | point at: axis abs put: axis sign * coordinate ].
	^ point
]

{ #category : 'private projection' }
BVCArchitectPlanetGrid >> faceForAxis: aSignedAxis [
	^ self faces
		at: 2 * aSignedAxis abs - (aSignedAxis > 0 ifTrue: [ 1 ] ifFalse: [ 0 ])
]

{ #category : 'accessing' }
BVCArchitectPlanetGrid >> faces [
	^ #(#px #nx #py #ny #pz #nz)
]

{ #category : 'private projection' }
BVCArchitectPlanetGrid >> indexForCoordinate: coordinate resolution: resolution [
	^ (((coordinate + 1) * resolution / 2) floor max: 0) min: resolution - 1
]

{ #category : 'initialization' }
BVCArchitectPlanetGrid >> initializePlanet: aPlanetId version: aVersion coreRadiusMeters: aRadius [
	(aPlanetId isString and: [ aPlanetId notEmpty ])
		ifFalse: [ self error: 'A planet identifier is required' ].
	(aVersion isInteger and: [ aVersion > 0 ])
		ifFalse: [ self error: 'Grid version must be a positive integer' ].
	(aRadius isInteger and: [ aRadius > 0 ])
		ifFalse: [ self error: 'Core radius must be a positive whole metre' ].
	planetId := aPlanetId copy.
	gridVersion := aVersion.
	coreRadiusMeters := aRadius
]

{ #category : 'radial courses' }
BVCArchitectPlanetGrid >> innerRadiusMetersForCourse: aCourse [
	(aCourse isInteger and: [ aCourse >= 0 ])
		ifFalse: [ self error: 'A shell course must be a nonnegative integer' ].
	^ coreRadiusMeters + aCourse
]

{ #category : 'contacts' }
BVCArchitectPlanetGrid >> neighbourOf: address across: edge [
	| index delta axes face resolution uIndex vIndex corner neighbourFace coordinates |
	self validateAddress: address.
	address isCore ifTrue: [ self error: 'The core has no lateral edge' ].
	index := #(#positiveU #negativeU #positiveV #negativeV) indexOf: edge.
	index = 0 ifTrue: [ self error: 'Unknown lateral edge' ].
	delta := #(#(1 0) #(-1 0) #(0 1) #(0 -1)) at: index.
	uIndex := address u + delta first.
	vIndex := address v + delta second.
	face := address face.
	resolution := self resolutionForCourse: address course.
	((uIndex between: 0 and: resolution - 1)
		and: [ vIndex between: 0 and: resolution - 1 ])
		ifTrue: [ ^ self
				newAddressAtFace: face
				course: address course
				u: uIndex
				v: vIndex ].
	axes := self axesForFace: face.
	neighbourFace := self
			faceForAxis: axes second * delta first + (axes third * delta second).
	corner := self
			cubePointOnFace: face
			u: (delta first = 0
					ifTrue: [ self coordinateForEdge: address u + (1 / 2) resolution: resolution ]
					ifFalse: [ delta first ])
			v: (delta second = 0
					ifTrue: [ self coordinateForEdge: address v + (1 / 2) resolution: resolution ]
					ifFalse: [ delta second ]).
	coordinates := self coordinatesOf: corner onFace: neighbourFace.
	^ self
		newAddressAtFace: neighbourFace
		course: address course
		u: (self indexForCoordinate: coordinates first resolution: resolution)
		v: (self indexForCoordinate: coordinates second resolution: resolution)
]

{ #category : 'private addresses' }
BVCArchitectPlanetGrid >> newAddressAtFace: aFace course: aCourse u: aU v: aV [
	^ BVCArchitectGridAddress
		planet: planetId
		version: gridVersion
		face: aFace
		course: aCourse
		u: aU
		v: aV
]

{ #category : 'plotting' }
BVCArchitectPlanetGrid >> plotAnchorFor: address [
	"Identify a plot by its innermost low-U, low-V cell. The core and first four shell courses form one plot."

	| start span |
	self validateAddress: address.
	address course < 4 ifTrue: [ ^ self coreAddress ].
	start := (address course - 4) // 8 * 8 + 4.
	span := 8
			* ((self resolutionForCourse: address course) // (self resolutionForCourse: start)).
	^ self
		addressAtFace: address face
		course: start
		u: address u // span * 8
		v: address v // span * 8
]

{ #category : 'plotting' }
BVCArchitectPlanetGrid >> plotBelow: address [
	"Accept any cell in the plot, including a descendant of its inner footprint."

	| anchor |
	anchor := self plotAnchorFor: address.
	anchor isCore ifTrue: [ ^ nil ].
	^ self plotAnchorFor: (self addressBelow: anchor)
]

{ #category : 'plotting' }
BVCArchitectPlanetGrid >> plotNeighbourOf: address across: edge [
	"Cross the outer edge of the eight-cell footprint using ordinary seam navigation."

	| anchor boundary |
	anchor := self plotAnchorFor: address.
	anchor isCore ifTrue: [ self error: 'The core plot has no lateral edge' ].
	boundary := self
			addressAtFace: anchor face
			course: anchor course
			u: anchor u + (edge = #positiveU ifTrue: [ 7 ] ifFalse: [ 0 ])
			v: anchor v + (edge = #positiveV ifTrue: [ 7 ] ifFalse: [ 0 ]).
	^ self plotAnchorFor: (self neighbourOf: boundary across: edge)
]

{ #category : 'plotting' }
BVCArchitectPlanetGrid >> plotsAbove: address do: aBlock [
	"Visit each touching plot once, even across several resolution changes."

	| anchor course resolution ratio |
	anchor := self plotAnchorFor: address.
	anchor isCore
		ifTrue: [ resolution := self resolutionForCourse: 4.
			self faces
				do: [ :face |
					0
						to: resolution - 1
						by: 8
						do: [ :v |
							0
								to: resolution - 1
								by: 8
								do: [ :u |
									aBlock
										value: (self
												addressAtFace: face
												course: 4
												u: u
												v: v) ] ] ].
			^ self ].
	course := anchor course + 8.
	ratio := (self resolutionForCourse: course)
			// (self resolutionForCourse: anchor course).
	0
		to: ratio - 1
		do: [ :row |
			0
				to: ratio - 1
				do: [ :column |
					aBlock
						value: (self
								addressAtFace: anchor face
								course: course
								u: anchor u * ratio + (column * 8)
								v: anchor v * ratio + (row * 8)) ] ]
]

{ #category : 'radial courses' }
BVCArchitectPlanetGrid >> resolutionForCourse: aCourse [
	| scaledRadius resolution |
	scaledRadius := 3 * (self innerRadiusMetersForCourse: aCourse).
	resolution := 1.
	[ scaledRadius >= (2 * resolution) ]
		whileTrue: [ resolution := resolution * 2 ].
	^ resolution
]

{ #category : 'private addresses' }
BVCArchitectPlanetGrid >> validateAddress: address [
	(address class = BVCArchitectGridAddress
		and: [ address planetId = planetId and: [ address gridVersion = gridVersion ] ])
		ifFalse: [ self error: 'Address belongs to a different planet or grid version' ].
	self
		validateFace: address face
		course: address course
		u: address u
		v: address v
]

{ #category : 'private addresses' }
BVCArchitectPlanetGrid >> validateFace: aFace course: aCourse u: aU v: aV [
	| resolution |
	{aCourse.
		aU.
		aV}
		do: [ :index | index isInteger ifFalse: [ self error: 'Address indices must be integers' ] ].
	aFace = #core
		ifTrue: [ (aCourse = -1 and: [ aU = 0 and: [ aV = 0 ] ])
				ifFalse: [ self error: 'Invalid core address' ].
			^ self ].
	(self faces includes: aFace) ifFalse: [ self error: 'Unknown cube face' ].
	resolution := self resolutionForCourse: aCourse.
	{aU.
		aV}
		do: [ :index |
			(index between: 0 and: resolution - 1)
				ifFalse: [ self error: 'Cell lies outside its cube face' ] ]
]
