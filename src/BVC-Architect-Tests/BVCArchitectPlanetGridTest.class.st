"
Portable acceptance checks for canonical addresses, closed rings, subdivision contacts and the bounded core.
"
Class {
	#name : 'BVCArchitectPlanetGridTest',
	#superclass : 'TestCase',
	#category : 'BVC-Architect-Tests',
	#package : 'BVC-Architect-Tests'
}

{ #category : 'fixtures' }
BVCArchitectPlanetGridTest >> referenceGrid [
	^ BVCArchitectPlanetGrid
		planet: 'reference-planet'
		version: 1
		coreRadiusMeters: 1
]

{ #category : 'tests' }
BVCArchitectPlanetGridTest >> testAddressesRoundTripWithPlanetAndGridVersion [
	| grid address restored otherGrid |
	grid := self referenceGrid.
	address := grid
			addressAtFace: #ny
			course: 49
			u: 63
			v: 64.
	restored := grid addressFromArray: address asArray.
	self assert: restored equals: address.
	self assert: restored hash equals: address hash.
	self
		assert: (grid addressFromArray: grid coreAddress asArray)
		equals: grid coreAddress.
	otherGrid := BVCArchitectPlanetGrid
			planet: 'reference-planet'
			version: 2
			coreRadiusMeters: 1.
	self should: [ otherGrid addressFromArray: address asArray ] raise: Error.
	self
		should: [ grid
				addressAtFace: #ny
				course: 49
				u: 128
				v: 0 ]
		raise: Error.
	self
		should: [ grid
				addressAtFace: #core
				course: 0
				u: 0
				v: 0 ]
		raise: Error
]

{ #category : 'tests' }
BVCArchitectPlanetGridTest >> testCoreAndShellShareTheSameRadius [
	| grid shell |
	grid := self referenceGrid.
	self
		assert: (grid
				addressAtX: 0
				y: 0
				z: 0)
		equals: grid coreAddress.
	self
		assert: (grid
				addressAtX: 1
				y: 0
				z: 0) course
		equals: 0.
	self assert: (grid addressBelow: grid coreAddress) isNil.
	shell := OrderedCollection new.
	grid addressesAbove: grid coreAddress do: [ :address | shell add: address ].
	self assert: shell size equals: 24.
	shell
		do: [ :address |
			self assert: (grid addressBelow: address) equals: grid coreAddress.
			(grid cornersOf: address atOuterBoundary: false)
				do: [ :corner |
					| lengthSquared |
					lengthSquared := corner
							inject: 0
							into: [ :sum :coordinate | sum + coordinate squared ].
					self assert: (lengthSquared - 1) abs < 1e-12 ] ]
]

{ #category : 'tests - plotting' }
BVCArchitectPlanetGridTest >> testCorePlotAndFirstBand [
	| grid core first |
	grid := self referenceGrid.
	core := grid coreAddress.
	self assert: (grid plotAnchorFor: core) equals: core.
	self assert: (grid plotBelow: core) isNil.
	self should: [ grid plotNeighbourOf: core across: #positiveU ] raise: Error.
	first := Set new.
	grid plotsAbove: core do: [ :a | first add: a ].
	self assert: first size equals: 6.
	grid faces
		do: [ :face |
			| anchor above |
			0
				to: 3
				do: [ :course |
					| last |
					last := (grid resolutionForCourse: course) - 1.
					self
						assert: (grid
								plotAnchorFor: (grid
										addressAtFace: face
										course: course
										u: last
										v: last))
						equals: core ].
			anchor := grid
					addressAtFace: face
					course: 4
					u: 0
					v: 0.
			self assert: (first includes: anchor).
			self assert: (grid plotBelow: anchor) equals: core.
			4
				to: 11
				do: [ :course |
					| last |
					last := (grid resolutionForCourse: course) - 1.
					self
						assert: (grid
								plotAnchorFor: (grid
										addressAtFace: face
										course: course
										u: last
										v: last))
						equals: anchor ].
			above := OrderedCollection new.
			grid plotsAbove: anchor do: [ :a | above add: a ].
			self assert: above size equals: 16.
			self assert: above asSet size equals: 16.
			above
				do: [ :a |
					self assert: a course equals: 12.
					self assert: (grid plotBelow: a) equals: anchor ] ]
]

{ #category : 'tests' }
BVCArchitectPlanetGridTest >> testEquatorialCoursesCloseInBothDirections [
	| grid |
	grid := self referenceGrid.
	#(50 1000 2000)
		do: [ :referenceRadius |
			#(0 500)
				do: [ :altitude |
					| course resolution start |
					course := referenceRadius + altitude - grid coreRadiusMeters.
					resolution := grid resolutionForCourse: course.
					start := grid
							addressAtFace: #px
							course: course
							u: 0
							v: resolution // 2.
					#(#positiveU #negativeU)
						do: [ :direction |
							| address |
							address := start.
							1
								to: 4 * resolution
								do: [ :step |
									address := grid neighbourOf: address across: direction.
									step < (4 * resolution) ifTrue: [ self deny: address = start ] ].
							self assert: address equals: start ] ] ]
]

{ #category : 'tests - plotting' }
BVCArchitectPlanetGridTest >> testPlotAnchorsThroughSubdivision [
	| grid anchor last above |
	grid := self referenceGrid.
	anchor := grid
			addressAtFace: #pz
			course: 1364
			u: 896
			v: 1208.
	last := grid
			addressAtFace: #pz
			course: 1371
			u: 1807
			v: 2431.
	self assert: (grid plotAnchorFor: last) equals: anchor.
	self
		assert: (grid
				plotAnchorFor: (grid
						addressAtFace: #pz
						course: 1364
						u: 903
						v: 1215))
		equals: anchor.
	self
		deny: (grid
				plotAnchorFor: (grid
						addressAtFace: #pz
						course: 1365
						u: 1808
						v: 2431)) = anchor.
	self
		deny: (grid
				plotAnchorFor: (grid
						addressAtFace: #pz
						course: 1365
						u: 1807
						v: 2432)) = anchor.
	above := OrderedCollection new.
	grid plotsAbove: last do: [ :a | above add: a ].
	self assert: above size equals: 4.
	self assert: above asSet size equals: 4.
	above
		do: [ :a |
			self assert: a course equals: 1372.
			self assert: (grid plotBelow: a) equals: anchor ].
	self
		assert: (above
				includes: (grid
						plotAnchorFor: (grid
								addressAtFace: #pz
								course: 1372
								u: 1807
								v: 2431)))
]

{ #category : 'tests - plotting' }
BVCArchitectPlanetGridTest >> testPlotContactsAcrossAllFaceSeams [
	| grid edges |
	grid := self referenceGrid.
	edges := #(positiveU negativeU positiveV negativeV).
	grid faces
		do: [ :face |
			0
				to: 24
				by: 8
				do: [ :u |
					0
						to: 24
						by: 8
						do: [ :v |
							| anchor neighbours |
							anchor := grid
									addressAtFace: face
									course: 12
									u: u
									v: v.
							neighbours := edges
									collect: [ :edge | grid plotNeighbourOf: anchor across: edge ].
							self assert: neighbours asSet size equals: 4.
							self deny: (neighbours includes: anchor).
							neighbours
								do: [ :other |
									self
										assert: (edges
												anySatisfy: [ :edge | (grid plotNeighbourOf: other across: edge) = anchor ]) ].
							0
								to: 7
								do: [ :i |
									{{0.
											i}.
										{7.
											i}.
										{i.
											0}.
										{i.
											7}}
										with: #(negativeU positiveU negativeV positiveV)
										do: [ :offset :edge |
											| cell |
											cell := grid
													addressAtFace: face
													course: 12
													u: u + offset first
													v: v + offset second.
											self
												assert: (grid plotAnchorFor: (grid neighbourOf: cell across: edge))
												equals: (grid plotNeighbourOf: anchor across: edge) ] ] ] ] ]
]

{ #category : 'tests - plotting' }
BVCArchitectPlanetGridTest >> testPlotScopeAndOrdinaryBands [
	| grid anchor other next |
	grid := self referenceGrid.
	anchor := grid
			addressAtFace: #pz
			course: 1324
			u: 896
			v: 1208.
	#(1325 1326)
		do: [ :course |
			self
				assert: (grid
						plotAnchorFor: (grid
								addressAtFace: #pz
								course: course
								u: 901
								v: 1211))
				equals: anchor ].
	next := OrderedCollection new.
	grid plotsAbove: anchor do: [ :a | next add: a ].
	self assert: next size equals: 1.
	self assert: (grid plotBelow: next first) equals: anchor.
	other := BVCArchitectPlanetGrid
			planet: 'reference-planet'
			version: 2
			coreRadiusMeters: 1.
	self should: [ other plotAnchorFor: anchor ] raise: Error.
	other := BVCArchitectPlanetGrid
			planet: 'another'
			version: 1
			coreRadiusMeters: 1.
	self should: [ other plotAnchorFor: grid coreAddress ] raise: Error.
	self should: [ grid plotNeighbourOf: anchor across: #unknown ] raise: Error
]

{ #category : 'tests' }
BVCArchitectPlanetGridTest >> testPointOnFaceTieUsesStableAxisPriority [
	| grid address |
	grid := self referenceGrid.
	address := grid
			addressAtX: 40
			y: 40
			z: 0.
	self assert: address face equals: #px.
	self assert: address u equals: (grid resolutionForCourse: address course) - 1.
	self assert: (grid neighbourOf: address across: #positiveU) face equals: #py
]

{ #category : 'tests' }
BVCArchitectPlanetGridTest >> testSixFaceEdgesShareExactCorners [
	| grid course resolution edges |
	grid := self referenceGrid.
	course := 49.
	resolution := grid resolutionForCourse: course.
	edges := {{#positiveU.
				resolution - 1.
				19}.
			{#negativeU.
				0.
				19}.
			{#positiveV.
				19.
				resolution - 1}.
			{#negativeV.
				19.
				0}}.
	grid faces
		do: [ :face |
			edges
				do: [ :edge |
					| address neighbour shared reverse |
					address := grid
							addressAtFace: face
							course: course
							u: edge second
							v: edge third.
					neighbour := grid neighbourOf: address across: edge first.
					self deny: neighbour face = face.
					reverse := edges
							anySatisfy: [ :candidate | (grid neighbourOf: neighbour across: candidate first) = address ].
					self assert: reverse.
					shared := (grid cornersOf: address atOuterBoundary: false)
							intersection: (grid cornersOf: neighbour atOuterBoundary: false).
					self assert: shared size equals: 2 ] ]
]

{ #category : 'tests' }
BVCArchitectPlanetGridTest >> testSubdividedCourseKeepsAllFourTowerContacts [
	| grid |
	grid := self referenceGrid.
	#(50 1000 2000)
		do: [ :referenceRadius |
			| course resolution lower children childCorners |
			course := referenceRadius - grid coreRadiusMeters.
			resolution := grid resolutionForCourse: course.
			[ (grid resolutionForCourse: course + 1) = resolution ]
				whileTrue: [ course := course + 1 ].
			lower := grid
					addressAtFace: #px
					course: course
					u: resolution // 2
					v: resolution // 2.
			children := OrderedCollection new.
			grid addressesAbove: lower do: [ :address | children add: address ].
			self assert: children size equals: 4.
			self assert: children asSet size equals: 4.
			childCorners := Set new.
			children
				do: [ :address |
					self assert: (grid addressBelow: address) equals: lower.
					childCorners addAll: (grid cornersOf: address atOuterBoundary: false) ].
			self assert: childCorners size equals: 9.
			self
				assert: ((grid cornersOf: lower atOuterBoundary: true)
						allSatisfy: [ :corner | childCorners includes: corner ]) ]
]

{ #category : 'tests' }
BVCArchitectPlanetGridTest >> testSurfacePhaseOnReferencePlanets [
	| grid |
	grid := self referenceGrid.
	#(50 1000 2000)
		with: #(128 2048 4096)
		do: [ :referenceRadius :expected |
			self
				assert: (grid resolutionForCourse: referenceRadius - grid coreRadiusMeters)
				equals: expected.
			0
				to: 500
				do: [ :altitude |
					| radius resolution width |
					radius := referenceRadius + altitude.
					resolution := grid resolutionForCourse: radius - grid coreRadiusMeters.
					width := 2 * radius / resolution.
					self assert: (width between: 2 / 3 and: 4 / 3) ] ]
]
