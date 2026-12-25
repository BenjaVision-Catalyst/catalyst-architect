Class {
	#name : 'BVCArchitectVaultMigration',
	#superclass : 'Object',
	#instVars : [
		'grid',
		'world',
		'acceptsDefinition'
	],
	#category : 'BVC-Architect-Core',
	#package : 'BVC-Architect-Core'
}

{ #category : 'instance creation' }
BVCArchitectVaultMigration class >> world: worldId grid: planetGrid accepting: definitionCheck [
	^ self new initializeWorld: worldId grid: planetGrid accepting: definitionCheck
]

{ #category : 'private' }
BVCArchitectVaultMigration >> guidKey: id [
	"Compare GUID values while retaining the original spelling in the checkpoint."
	| digits |
	id isString ifFalse: [ self error: 'Expected a GUID' ].
	digits := id copyWithout: $-.
	(digits size = 32 and: [
		(id size = 32 or: [ id size = 36 and: [
			#(9 14 19 24) allSatisfy: [ :i | (id at: i) = $- ] ] ]) and: [
			(digits anySatisfy: [ :c | c ~= $0 ]) and: [
				digits allSatisfy: [ :c | '0123456789abcdefABCDEF' includes: c ] ] ] ])
		ifFalse: [ self error: 'Invalid construction GUID' ].
	^ digits asUppercase
]

{ #category : 'private' }
BVCArchitectVaultMigration >> header [
	^ Dictionary new
		at: 'schema' put: 1;
		at: 'world' put: world;
		at: 'planet' put: grid coreAddress planetId;
		at: 'gridVersion' put: grid coreAddress gridVersion;
		at: 'coreRadiusMeters' put: grid coreRadiusMeters;
		yourself
]

{ #category : 'private' }
BVCArchitectVaultMigration >> importRow: row [
	| address face radius |
	(row isArray and: [ row size = 6 ]) ifFalse: [ self error: 'Expected six building fields' ].
	face := row first.
	radius := row second.
	(face isInteger and: [ (face between: 0 and: 5) and: [
		radius isInteger and: [ radius between: grid coreRadiusMeters and: 100000000 ] ] ])
		ifFalse: [ self error: 'Invalid legacy shell' ].
	address := grid addressAtFace: (grid faces at: face + 1)
		course: radius - grid coreRadiusMeters u: row third v: row fourth.
	^ Dictionary new
		at: 'id' put: row sixth;
		at: 'definition' put: row fifth;
		at: 'cell' put: { address face asString. address course. address u. address v };
		at: 'revision' put: 1;
		yourself
]

{ #category : 'initialization' }
BVCArchitectVaultMigration >> initializeWorld: worldId grid: planetGrid accepting: definitionCheck [
	(worldId isString and: [ worldId notEmpty ]) ifFalse: [ self error: 'Missing world' ].
	world := worldId copy.
	grid := planetGrid.
	acceptsDefinition := definitionCheck
]

{ #category : 'migrating' }
BVCArchitectVaultMigration >> migrate: checkpoint [
	"Return a candidate checkpoint. Never write to the source or settle stock."
	| result rows construction |
	result := checkpoint deepCopy.
	(result at: 'players') isDictionary ifFalse: [ self error: 'Expected player map' ].
	(result at: 'format') = 7
		ifTrue: [
			(result includesKey: 'construction') ifTrue: [ self error: 'Conflicting construction records' ].
			rows := result removeKey: 'building' ifAbsent: [ #() ].
			rows isArray ifFalse: [ self error: 'Expected building rows' ].
			construction := self header.
			construction at: 'pieces' put: (rows collect: [ :row | self importRow: row ]).
			result at: 'format' put: 8; at: 'construction' put: construction ]
		ifFalse: [
			((result at: 'format') = 8 and: [ (result includesKey: 'building') not ])
				ifFalse: [ self error: 'Unsupported or ambiguous checkpoint' ].
			construction := result at: 'construction' ].
	self validate: construction devices: (result at: 'devices').
	^ result
]

{ #category : 'private' }
BVCArchitectVaultMigration >> validate: construction devices: devices [
	| ids cells pieces |
	self header keysAndValuesDo: [ :key :value |
		(construction at: key) = value ifFalse: [ self error: 'Incompatible construction frame' ] ].
	pieces := construction at: 'pieces'.
	pieces isArray ifFalse: [ self error: 'Expected construction records' ].
	ids := Set new.
	cells := Set new.
	pieces do: [ :record |
		| key cell face address definition |
		key := self guidKey: (record at: 'id').
		definition := record at: 'definition'.
		(definition isString and: [ acceptsDefinition value: definition ])
			ifFalse: [ self error: 'Unknown block definition' ].
		(record at: 'revision') = 1 ifFalse: [ self error: 'Expected initial revision' ].
		cell := record at: 'cell'.
		(cell isArray and: [ cell size = 4 ]) ifFalse: [ self error: 'Invalid grid cell' ].
		face := grid faces detect: [ :each | each asString = cell first ]
			ifNone: [ self error: 'Invalid grid face' ].
		address := grid addressAtFace: face course: cell second u: cell third v: cell fourth.
		(grid innerRadiusMetersForCourse: cell second) > 100000000
			ifTrue: [ self error: 'Unsupported shell' ].
		(ids includes: key) ifTrue: [ self error: 'Duplicate piece' ].
		(cells includes: address) ifTrue: [ self error: 'Duplicate cell' ].
		ids add: key.
		cells add: address ].
	devices isDictionary ifFalse: [ self error: 'Expected device map' ].
	devices valuesDo: [ :device |
		device isDictionary ifFalse: [ self error: 'Invalid device' ].
		device at: 'support' ifPresent: [ :id |
			(ids includes: (self guidKey: id)) ifFalse: [ self error: 'Missing device support' ] ] ]
]
