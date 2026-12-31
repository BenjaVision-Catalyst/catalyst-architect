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
		'beacons',
		'permissions',
		'lastActivity',
		'displayColour'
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

{ #category : 'private' }
BVCArchitectPlottedArea >> checkIndexes: byPlot beacons: byBeacon [
	(beacons notEmpty and: [ lastActivity isNumber ])
		ifFalse: [ self error: 'Invalid beacon or activity record' ].
	beacons
		keysAndValuesDo: [ :id :anchor |
			((byBeacon at: id) == self and: [ (byPlot at: anchor) == self ])
				ifFalse: [ self error: 'Inconsistent plotted beacon' ] ].
	permissions
		ifNotNil: [ permissions
				keysAndValuesDo: [ :key :rule |
					((#(connect reserve) identityIncludes: key first)
						and: [ #(allow deny) identityIncludes: rule ])
						ifFalse: [ self error: 'Invalid standing permission' ] ] ]
]

{ #category : 'accessing' }
BVCArchitectPlottedArea >> displayColour [
    "Packed sRGB. Existing areas use the Survey cyan until configured."
    ^ displayColour ifNil: [ 16r39C9ED ]
]

{ #category : 'plotting' }
BVCArchitectPlottedArea >> displayColour: rgb by: actor [
    actor = owner ifFalse: [ ^ false ].
    (rgb isInteger and: [rgb between: 0 and: 16rFFFFFF]) ifFalse: [ ^ false ].
    displayColour := rgb.
    ^ true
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

{ #category : 'accessing' }
BVCArchitectPlottedArea >> permissionFor: player action: action [
	(#(connect reserve) includes: action)
		ifFalse: [ self error: 'Unknown plotting permission' ].
	player = owner ifTrue: [ ^ #allow ].
	permissions ifNil: [ ^ #ask ].
	^ permissions
		at: {action.
				player}
		ifAbsent: [ #ask ]
]

{ #category : 'private' }
BVCArchitectPlottedArea >> recordActivityAt: seconds [
	lastActivity := (lastActivity ifNil: [ seconds ]) max: seconds
]

{ #category : 'accessing' }
BVCArchitectPlottedArea >> remainingWidth: width at: seconds [
	| remaining |
	remaining := 120 * 86400 - (seconds - lastActivity) min: 90 * 86400.
	^ (width * (remaining max: 0) / (90 * 86400)) ceiling
]

{ #category : 'private' }
BVCArchitectPlottedArea >> restorePermissionIndex [
	permissions ifNotNil: [ permissions rehash ]
]

{ #category : 'private' }
BVCArchitectPlottedArea >> set: action for: player to: rule [
	| key |
	key := {action.
			player copy}.
	permissions ifNil: [ permissions := Dictionary new ].
	rule = #ask
		ifTrue: [ permissions removeKey: key ifAbsent: [  ] ]
		ifFalse: [ permissions at: key put: rule ]
]

{ #category : 'private' }
BVCArchitectPlottedArea >> shiftActivityBy: seconds [
	lastActivity := lastActivity + seconds
]

{ #category : 'private' }
BVCArchitectPlottedArea >> uninstall: beaconId [
	beacons removeKey: beaconId
]
