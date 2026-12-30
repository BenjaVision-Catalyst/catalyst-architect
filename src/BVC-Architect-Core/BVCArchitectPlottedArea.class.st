"
A named connected area. Its beacons address the same area. Only the plot map changes beacon membership.
"
Class {
	#name : 'BVCArchitectPlottedArea',
	#superclass : 'Object',
	#instVars : [
		'identifier',
		'name',
		'owner',
		'beacons'
	],
	#category : 'BVC-Architect-Core',
	#package : 'BVC-Architect-Core'
}

{ #category : 'accessing' }
BVCArchitectPlottedArea >> beaconCount [
	^ beacons size
]

{ #category : 'accessing' }
BVCArchitectPlottedArea >> beaconPlot [
	^ beacons values anyOne
]

{ #category : 'accessing' }
BVCArchitectPlottedArea >> hasBeaconAt: anchor [
	^ beacons values includes: anchor
]

{ #category : 'accessing' }
BVCArchitectPlottedArea >> identifier [
	^ identifier copy
]

{ #category : 'initialization' }
BVCArchitectPlottedArea >> identifier: areaId named: aName owner: ownerId [
	identifier := areaId copy.
	name := aName copy.
	owner := ownerId copy.
	beacons := Dictionary new
]

{ #category : 'private' }
BVCArchitectPlottedArea >> install: beaconId at: anchor [
	beacons at: beaconId copy put: anchor
]

{ #category : 'accessing' }
BVCArchitectPlottedArea >> name [
	^ name copy
]

{ #category : 'accessing' }
BVCArchitectPlottedArea >> owner [
	^ owner copy
]

{ #category : 'private' }
BVCArchitectPlottedArea >> uninstall: beaconId [
	beacons removeKey: beaconId
]
