"
One serialized writer for a world in the existing editor device dictionary. The host checkpoints before publication and supplies authenticated Connect sessions. Listeners and clock never enter a checkpoint.
"
Class {
	#name : 'BVCArchitectPlotStore',
	#superclass : 'Object',
	#instVars : [
		'devices',
		'world',
		'grid',
		'clock',
		'sessions',
		'checkpoint',
		'map',
		'record',
		'listeners',
		'sending',
		'busy',
		'nextDeadline',
		'more'
	],
	#category : 'BVC-Architect-Core',
	#package : 'BVC-Architect-Core'
}

{ #category : 'sessions' }
BVCArchitectPlotStore >> acknowledge: event on: connection [
	| listener player |
	self expireDue.
	listener := listeners at: connection ifAbsent: [ ^ false ].
	player := sessions userIdentifierForConnection: connection.
	player = listener first
		ifFalse: [ self disconnect: connection.
			^ false ].
	(listener last includes: event) ifFalse: [ ^ false ].
	((map queuedFor: player limit: 32) includes: event) ifFalse: [ ^ false ].
	(self apply: [ :state | state acknowledge: event for: player ])
		ifFalse: [ ^ false ].
	listener last remove: event ifAbsent: [  ].
	more := true.
	^ true
]

{ #category : 'private' }
BVCArchitectPlotStore >> apply: change [
	| candidate result |
	self requireCurrent.
	busy ifTrue: [ self error: 'Nested plot mutation' ].
	busy := true.
	[ candidate := self decode: record.
	candidate expireProposals.
	result := change value: candidate.
	self commit: candidate ] ensure: [ busy := false ].
	^ result
]

{ #category : 'private' }
BVCArchitectPlotStore >> checkPayload: text [
	(text isString
		and: [ text size <= self snapshotByteLimit
				and: [ text utf8Encoded size <= self snapshotByteLimit ] ])
		ifFalse: [ self error: 'Plot snapshot exceeds GT byte budget' ]
]

{ #category : 'private' }
BVCArchitectPlotStore >> commit: candidate [
	"Install in the existing world checkpoint. Roll back before sending if the host cannot persist."

	| next restored committed |
	candidate checkReplayBudget.
	next := {2.
			world.
			self revision + 1.
			candidate checkpointText}.
	restored := self decode: next.
	(devices at: self key ifAbsent: [ nil ]) == record
		ifFalse: [ self error: 'Stale plot writer' ].
	committed := false.
	devices at: self key put: next.
	[ checkpoint value == false
		ifTrue: [ self error: 'Plot checkpoint was refused' ].
	committed := true ]
		ensure: [ committed
				ifFalse: [ record
						ifNil: [ devices removeKey: self key ]
						ifNotNil: [ devices at: self key put: record ] ] ].
	record := next.
	map := restored.
	nextDeadline := map nextDeadline
]

{ #category : 'sessions' }
BVCArchitectPlotStore >> connect: connection receive: receiver [
	"Only register a sink on the authenticated GT session. Reconnecting retries outstanding messages."

	| player |
	player := sessions userIdentifierForConnection: connection.
	player ifNil: [ ^ false ].
	listeners
		at: connection
		put: {player copy.
				receiver.
				Set new}.
	self deliver.
	^ true
]

{ #category : 'initialization' }
BVCArchitectPlotStore >> create [
	"Explicit allocation only. A missing key on reopen is an error."

	((devices includesKey: self key) or: [ record notNil ])
		ifTrue: [ self error: 'Plot store exists' ].
	self commit: (BVCArchitectPlotMap on: grid clock: clock)
]

{ #category : 'private' }
BVCArchitectPlotStore >> decode: snapshot [
	| restored |
	self checkPayload: snapshot fourth.
	restored := STON reader
			on: snapshot fourth readStream;
			allowComplexMapKeys: true;
			next.
	restored class = BVCArchitectPlotMap
		ifFalse: [ self error: 'Invalid plot checkpoint' ].
	restored checkGrid: grid.
	restored
		restoreIndex;
		checkReplayBudget.
	(snapshot first = 1 and: [ clock isNil ]) ifTrue: [ restored migrateGTSeconds ].
	restored clock: clock.
	^ restored
]

{ #category : 'sessions' }
BVCArchitectPlotStore >> deliver [
	"Run from the serialized GT owner. A receiver failure leaves the event queued."

	sending ifTrue: [ ^ self ].
	self expireDue.
	more := false.
	sending := true.
	[ listeners keys asArray
		do: [ :connection |
			listeners
				at: connection
				ifPresent: [ :listener | self sendTo: listener on: connection ] ] ]
		ensure: [ sending := false ]
]

{ #category : 'initialization' }
BVCArchitectPlotStore >> devices: editorDevices world: worldKey grid: aGrid clock: secondsBlock sessions: connected checkpoint: persist [
	(worldKey size = 2
		and: [ worldKey allSatisfy: [ :s | s isString and: [ s notEmpty ] ] ])
		ifFalse: [ self error: 'Expected editor owner and device' ].
	devices := editorDevices.
	world := worldKey collect: [ :s | s copy ].
	grid := aGrid.
	clock := secondsBlock.
	sessions := connected.
	checkpoint := persist.
	listeners := Dictionary new.
	busy := sending := false
]

{ #category : 'sessions' }
BVCArchitectPlotStore >> disconnect: connection [
	listeners removeKey: connection ifAbsent: [  ]
]

{ #category : 'sessions' }
BVCArchitectPlotStore >> disconnectAll [
	listeners removeAll
]

{ #category : 'private' }
BVCArchitectPlotStore >> expireDue [
	self requireCurrent.
	(nextDeadline notNil and: [ map now >= nextDeadline ])
		ifTrue: [ self apply: [ :state | state expireProposals ].
			more := true ]
]

{ #category : 'private' }
BVCArchitectPlotStore >> key [
	^ world copyWith: #plotsV1
]

{ #category : 'sessions' }
BVCArchitectPlotStore >> progress [
	"Follow the existing GT owner turn. Only page after acknowledgements or on an elapsed deadline."

	(more == true or: [ nextDeadline notNil and: [ map now >= nextDeadline ] ])
		ifTrue: [ self deliver ]
]

{ #category : 'accessing' }
BVCArchitectPlotStore >> read: query [
	"Never hand the saved state to a caller."

	self expireDue.
	^ query value: (self decode: record)
]

{ #category : 'initialization' }
BVCArchitectPlotStore >> recover [
	| saved restored |
	saved := devices at: self key.
	(saved isArray
		and: [ saved size = 4
				and: [ (#(1 2) includes: saved first)
						and: [ saved second = world and: [ saved third isInteger and: [ saved third > 0 ] ] ] ] ])
		ifFalse: [ self error: 'Unsupported plot checkpoint' ].
	restored := self decode: saved.
	restored
		checkMembership;
		checkApplications.
	record := saved.
	map := nil.
	restored recoverApplications
		ifTrue: [ self commit: restored ]
		ifFalse: [ map := restored.
			nextDeadline := map nextDeadline ]
]

{ #category : 'private' }
BVCArchitectPlotStore >> requireCurrent [
	(map notNil and: [ (devices at: self key ifAbsent: [ nil ]) == record ])
		ifFalse: [ self error: 'Reopen the plot store' ]
]

{ #category : 'sessions' }
BVCArchitectPlotStore >> retry [
	listeners valuesDo: [ :listener | listener at: 3 put: Set new ].
	self deliver
]

{ #category : 'accessing' }
BVCArchitectPlotStore >> revision [
	^ record ifNil: [ 0 ] ifNotNil: [ record third ]
]

{ #category : 'private' }
BVCArchitectPlotStore >> sendTo: listener on: connection [
	| player batch sent |
	player := listener first.
	sent := listener last.
	(sessions userIdentifierForConnection: connection) = player
		ifFalse: [ ^ self disconnect: connection ].
	batch := map queuedFor: player limit: 32.
	sent removeAll: (sent difference: batch asSet).
	batch
		do: [ :event |
			((listeners at: connection ifAbsent: [ nil ]) == listener
				and: [ (sessions userIdentifierForConnection: connection) = player ])
				ifFalse: [ ^ self ].
			((sent includes: event)
				or: [ ((map queuedFor: player limit: 32) includes: event) not ])
				ifFalse: [ sent add: event.
					[ listener second
						value: (event collect: [ :item | item copy ])
						value: (map detailsFor: event) ]
						on: Error
						do: [ :error |
							sent remove: event ifAbsent: [  ].
							^ self ] ] ]
]

{ #category : 'accessing' }
BVCArchitectPlotStore >> snapshotByteLimit [
	"Initial GT deployment envelope. No truncation or retention by eviction."

	^ 524288
]

{ #category : 'transactions' }
BVCArchitectPlotStore >> write: change [
	| result |
	result := self apply: change.
	self deliver.
	^ result
]
