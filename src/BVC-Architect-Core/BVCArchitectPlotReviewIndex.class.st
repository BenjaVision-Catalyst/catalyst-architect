"
An addition-only view of one plot map index during a serialized review. Existing entries stay in the source. Only accepted additions are copied back.
"
Class {
	#name : 'BVCArchitectPlotReviewIndex',
	#superclass : 'Object',
	#instVars : [
		'source',
		'additions'
	],
	#category : 'BVC-Architect-Core',
	#package : 'BVC-Architect-Core'
}

{ #category : 'accessing' }
BVCArchitectPlotReviewIndex >> at: key [
	^ self at: key ifAbsent: [ self error: 'Unknown plot index key' ]
]

{ #category : 'accessing' }
BVCArchitectPlotReviewIndex >> at: key ifAbsent: absent [
	^ additions at: key ifAbsent: [ source at: key ifAbsent: absent ]
]

{ #category : 'accessing' }
BVCArchitectPlotReviewIndex >> at: key ifPresent: present [
	^ present value: (self at: key ifAbsent: [ ^ nil ])
]

{ #category : 'accessing' }
BVCArchitectPlotReviewIndex >> at: key put: entry [
	(self includesKey: key)
		ifTrue: [ self error: 'Cannot replace an existing plot index entry' ].
	^ additions at: key put: entry
]

{ #category : 'accessing' }
BVCArchitectPlotReviewIndex >> includesKey: key [
	^ (additions includesKey: key) or: [ source includesKey: key ]
]

{ #category : 'accessing' }
BVCArchitectPlotReviewIndex >> isEmpty [
	^ source isEmpty and: [ additions isEmpty ]
]

{ #category : 'initialization' }
BVCArchitectPlotReviewIndex >> on: index [
	source := index.
	additions := Dictionary new
]

{ #category : 'private' }
BVCArchitectPlotReviewIndex >> publishTo: index [
	source == index ifFalse: [ self error: 'Foreign review index' ].
	additions keysAndValuesDo: [ :key :entry | index at: key put: entry ]
]

{ #category : 'accessing' }
BVCArchitectPlotReviewIndex >> size [
	^ source size + additions size
]

{ #category : 'accessing' }
BVCArchitectPlotReviewIndex >> values [
	"Only used for the single-area shortcut."

	^ source values asArray , additions values asArray
]
