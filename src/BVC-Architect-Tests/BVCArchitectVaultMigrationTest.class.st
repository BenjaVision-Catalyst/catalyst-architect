Class {
	#name : 'BVCArchitectVaultMigrationTest',
	#superclass : 'TestCase',
	#instVars : [
		'migration',
		'vault',
		'piece'
	],
	#category : 'BVC-Architect-Tests',
	#package : 'BVC-Architect-Tests'
}

{ #category : 'running' }
BVCArchitectVaultMigrationTest >> setUp [
	super setUp.
	migration := BVCArchitectVaultMigration world: 'test'
		grid: (BVCArchitectPlanetGrid planet: 'FirstPlanet' version: 2 coreRadiusMeters: 10)
		accepting: [ :definition | definition = 'GraniteBlock' ].
	piece := '7E15B8F79C44E638CB66769870C3DECF'.
	vault := Dictionary new
		at: 'format' put: 7;
		at: 'building' put: { {4. 1338. 898. 1202. 'GraniteBlock'. piece} };
		at: 'players' put: Dictionary new;
		at: 'devices' put: (Dictionary new
			at: 'chest' put: (Dictionary new at: 'support' put: piece asLowercase; yourself);
			at: 'terrain' put: Dictionary new;
			yourself);
		yourself
]

{ #category : 'tests' }
BVCArchitectVaultMigrationTest >> testRejectConflictingIdentityOrCell [
	| other |
	other := 'AE8AD9265044C237271BF483C84806BB'.
	{ {4. 1338. 899. 1202. 'GraniteBlock'. '7e15b8f7-9c44-e638-cb66-769870c3decf'}.
		{4. 1338. 898. 1202. 'GraniteBlock'. other} } do: [ :row |
			| copy |
			copy := vault deepCopy.
			copy at: 'building' put: ((copy at: 'building') copyWith: row).
			self should: [ migration migrate: copy ] raise: Error ]
]

{ #category : 'tests' }
BVCArchitectVaultMigrationTest >> testRejectInvalidRows [
	vault at: 'devices' put: Dictionary new.
	{ {6. 1338. 898. 1202. 'GraniteBlock'. piece}.
		{4. 9. 0. 0. 'GraniteBlock'. piece}.
		{4. 1338. 2048. 0. 'GraniteBlock'. piece}.
		{4. 1338. 0. 0. 'Unknown'. piece}.
		{4. 1338. 0. 0. 'GraniteBlock'. '00000000000000000000000000000000'}.
		{4. 1338. 0. 0. 'GraniteBlock'} } do: [ :row |
			vault at: 'building' put: {row}.
			self should: [ migration migrate: vault ] raise: Error ]
]

{ #category : 'tests' }
BVCArchitectVaultMigrationTest >> testRejectOrphanAndAllowTerrain [
	vault removeKey: 'building'.
	self should: [ migration migrate: vault ] raise: Error.
	(vault at: 'devices') removeKey: 'chest'.
	self assert: (((migration migrate: vault) at: 'construction') at: 'pieces') isEmpty
]

{ #category : 'tests' }
BVCArchitectVaultMigrationTest >> testRoundTrip [
	| original result construction record |
	original := vault deepCopy.
	result := migration migrate: vault.
	self assert: vault equals: original.
	self deny: (result includesKey: 'building').
	self assert: (result at: 'devices') equals: (vault at: 'devices').
	construction := result at: 'construction'.
	record := (construction at: 'pieces') first.
	self assert: (record at: 'id') equals: piece.
	self assert: (record at: 'cell') equals: #('pz' 1328 898 1202).
	self assert: (migration migrate: result) equals: result.
	((result at: 'devices') at: 'chest') removeKey: 'support'.
	self assert: vault equals: original
]

{ #category : 'tests' }
BVCArchitectVaultMigrationTest >> testValidateOnRetry [
	| result |
	result := migration migrate: vault.
	result at: 'building' put: #().
	self should: [ migration migrate: result ] raise: Error.
	result removeKey: 'building'.
	(result at: 'construction') at: 'world' put: 'other'.
	self should: [ migration migrate: result ] raise: Error.
	(result at: 'construction') at: 'world' put: 'test'; at: 'pieces' put: #().
	self should: [ migration migrate: result ] raise: Error
]
