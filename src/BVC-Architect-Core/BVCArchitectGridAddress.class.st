"
Stable address of a construction cell in one version of a planet's body-fixed grid. The core uses its own address. Angular resolution is derived from the grid definition and course.
"
Class {
	#name : 'BVCArchitectGridAddress',
	#superclass : 'Object',
	#instVars : [
		'planetId',
		'gridVersion',
		'face',
		'course',
		'u',
		'v'
	],
	#category : 'BVC-Architect-Core',
	#package : 'BVC-Architect-Core'
}

{ #category : 'instance creation' }
BVCArchitectGridAddress class >> planet: aPlanetId version: aVersion face: aFace course: aCourse u: aU v: aV [
	^ self new
		initializePlanet: aPlanetId
		version: aVersion
		face: aFace
		course: aCourse
		u: aU
		v: aV
]

{ #category : 'comparing' }
BVCArchitectGridAddress >> = another [
	^ self class = another class and: [ self asArray = another asArray ]
]

{ #category : 'converting' }
BVCArchitectGridAddress >> asArray [
	^ {self planetId.
		gridVersion.
		face.
		course.
		u.
		v}
]

{ #category : 'accessing' }
BVCArchitectGridAddress >> course [
	^ course
]

{ #category : 'accessing' }
BVCArchitectGridAddress >> face [
	^ face
]

{ #category : 'accessing' }
BVCArchitectGridAddress >> gridVersion [
	^ gridVersion
]

{ #category : 'comparing' }
BVCArchitectGridAddress >> hash [
	^ self asArray hash
]

{ #category : 'initialization' }
BVCArchitectGridAddress >> initializePlanet: aPlanetId version: aVersion face: aFace course: aCourse u: aU v: aV [
	planetId := aPlanetId copy.
	gridVersion := aVersion.
	face := aFace.
	course := aCourse.
	u := aU.
	v := aV
]

{ #category : 'testing' }
BVCArchitectGridAddress >> isCore [
	^ face = #core
]

{ #category : 'accessing' }
BVCArchitectGridAddress >> planetId [
	^ planetId copy
]

{ #category : 'accessing' }
BVCArchitectGridAddress >> u [
	^ u
]

{ #category : 'accessing' }
BVCArchitectGridAddress >> v [
	^ v
]
