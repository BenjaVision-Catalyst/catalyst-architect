"
Conditional claims on isolated Architect maps with a controlled seconds clock.
"
Class {
	#name : 'BVCArchitectPlotProposalTest',
	#superclass : 'TestCase',
	#instVars : [
		'grid',
		'map',
		'now'
	],
	#category : 'BVC-Architect-Tests',
	#package : 'BVC-Architect-Tests'
}

{ #category : 'helpers' }
BVCArchitectPlotProposalTest >> betweenNeighbours [
	self
		found: 'Ada'
		x: 0
		y: 0.
	self
		found: 'Jupiter'
		x: 2
		y: 0.
	self
		assert: (self
				start: 'plan'
				by: 'Grace'
				x: 1
				y: 0)
		equals: #draft.
	self
		assert: (map
				extend: 'plan'
				with: (self x: 1 y: 1)
				by: 'Grace')
		equals: #draft.
	self assert: (map submit: 'plan' by: 'Grace') equals: #pending
]

{ #category : 'helpers' }
BVCArchitectPlotProposalTest >> found: player x: x y: y [
	self
		assert: (map
				found: player
				named: player
				owner: player
				beacon: player
				at: (self x: x y: y)) isAllowed
]

{ #category : 'helpers' }
BVCArchitectPlotProposalTest >> notices [
	^ #('Ada' 'Jupiter' 'Grace')
		flatCollect: [ :player | map noticesFor: player limit: 64 ]
]

{ #category : 'running' }
BVCArchitectPlotProposalTest >> setUp [
	super setUp.
	now := 0.
	grid := BVCArchitectPlanetGridTest new referenceGrid.
	map := BVCArchitectPlotMap on: grid clock: [ now ]
]

{ #category : 'helpers' }
BVCArchitectPlotProposalTest >> start: requestId by: player x: x y: y [
	^ map
		propose: (self x: x y: y)
		found: player
		named: player
		beacon: player
		as: requestId
		by: player
]

{ #category : 'tests' }
BVCArchitectPlotProposalTest >> testAutomaticSurveyApplication [
    | first second notice |
    self found: 'Ada' x: 0 y: 0.
    self found: 'Grace' x: 2 y: 0.
    first := self x: 1 y: 0.
    second := self x: 1 y: 1.
    self assert: (map surveyEdit: first standing: first by: 'Grace' adding: true area: 'Grace' request: 'plan') equals: #pending.
    notice := (map queuedFor: 'Ada' limit: 32) first.
    now := 3600.
    self assert: (map surveyEdit: second standing: first by: 'Grace' adding: true area: 'Grace' request: 'expanded') equals: #pending.
    self assert: (map queuedFor: 'Ada' limit: 32) size equals: 1.
    self deny: (map acknowledge: notice for: 'Ada').
    self assert: (map respond: #approve to: 'plan' by: 'Ada') equals: #superseded.
    self assert: (map proposalAt: 'expanded') deadline equals: 604800.
    self assert: (map proposalAt: 'expanded') anchors size equals: 2.
    self assert: (map plotsIn: 'Grace') size equals: 1.
    self assert: (map surveyEdit: second standing: first by: 'Grace' adding: false area: 'Grace' request: 'undo') equals: #pending.
    self assert: (map surveyEdit: first standing: first by: 'Grace' adding: false area: 'Grace' request: 'cancel') equals: #withdrawn.
    self assert: (map queuedFor: 'Ada' limit: 32) isEmpty
]

{ #category : 'tests' }
BVCArchitectPlotProposalTest >> testCompactnessRecheckedBeforeApproval [
	self
		found: 'Ada'
		x: 0
		y: 0.
	self
		found: 'Grace'
		x: 2
		y: 0.
	self
		assert: (map
				propose: (self x: 1 y: 0)
				to: 'Grace'
				as: 'plan'
				by: 'Grace')
		equals: #draft.
	self assert: (map submit: 'plan' by: 'Grace') equals: #pending.
	3
		to: 10
		do: [ :x | self assert: (map add: (self x: x y: 0) to: 'Grace') isAllowed ].
	self
		assert: (map
				respond: #approve
				to: 'plan'
				by: 'Ada')
		equals: #compactness.
	self assert: (map plotsIn: 'Grace') size equals: 9
]

{ #category : 'tests' }
BVCArchitectPlotProposalTest >> testConnectedDraftAndWithdrawal [
	self
		found: 'Ada'
		x: 0
		y: 0.
	self
		found: 'Grace'
		x: 2
		y: 0.
	self
		assert: (map
				propose: (self x: 1 y: 0)
				to: 'Grace'
				as: 'plan'
				by: 'Ada')
		equals: #notOwner.
	self
		assert: (map
				propose: (self x: 1 y: 0)
				to: 'Grace'
				as: 'plan'
				by: 'Grace')
		equals: #draft.
	self
		assert: (map
				extend: 'plan'
				with: (self x: 1 y: 2)
				by: 'Grace')
		equals: #disconnected.
	self
		assert: (map
				extend: 'plan'
				with: (self x: 1 y: 1)
				by: 'Grace')
		equals: #draft.
	self
		assert: (map
				extend: 'plan'
				with: (self x: 1 y: 2)
				by: 'Grace')
		equals: #draft.
	self
		assert: (map previewAddition: (self x: 1 y: 2) to: 'Grace') reason
		equals: #disconnected.
	self
		assert: (map
				withdraw: (self x: 1 y: 1)
				from: 'plan'
				by: 'Grace')
		equals: #disconnected.
	self
		assert: (map
				withdraw: (self x: 1 y: 2)
				from: 'plan'
				by: 'Ada')
		equals: #notApplicant.
	2
		to: 1
		by: -1
		do: [ :y |
			self
				assert: (map
						withdraw: (self x: 1 y: y)
						from: 'plan'
						by: 'Grace')
				equals: #draft ].
	self
		assert: (map
				withdraw: (self x: 1 y: 0)
				from: 'plan'
				by: 'Grace')
		equals: #withdrawn.
	self assert: (map plotsIn: 'Grace') size equals: 1
]

{ #category : 'tests' }
BVCArchitectPlotProposalTest >> testDraftBridgeCanBeRemovedWithAnotherPath [
	self
		found: 'Grace'
		x: 0
		y: 0.
	self
		assert: (map
				propose: (self x: 1 y: 0)
				to: 'Grace'
				as: 'plan'
				by: 'Grace')
		equals: #draft.
	self
		assert: (map
				extend: 'plan'
				with: (self x: 1 y: 1)
				by: 'Grace')
		equals: #draft.
	self
		assert: (map
				extend: 'plan'
				with: (self x: 0 y: 1)
				by: 'Grace')
		equals: #draft.
	self
		assert: (map
				withdraw: (self x: 1 y: 0)
				from: 'plan'
				by: 'Grace')
		equals: #draft.
	self assert: (map submit: 'plan' by: 'Grace') equals: #approved.
	self assert: (map plotsIn: 'Grace') size equals: 3.
	self assert: (map areaAt: (self x: 1 y: 0)) isNil
]

{ #category : 'tests' }
BVCArchitectPlotProposalTest >> testExistingAreaPublishesFullChain [
	self
		found: 'Ada'
		x: 0
		y: 0.
	self
		found: 'Grace'
		x: 2
		y: 0.
	self
		assert: (map
				propose: (self x: 1 y: 0)
				to: 'Grace'
				as: 'plan'
				by: 'Grace')
		equals: #draft.
	1
		to: 3
		do: [ :y |
			self
				assert: (map
						extend: 'plan'
						with: (self x: 1 y: y)
						by: 'Grace')
				equals: #draft ].
	self assert: (map submit: 'plan' by: 'Grace') equals: #pending.
	self assert: (map plotsIn: 'Grace') size equals: 1.
	self
		assert: (map
				respond: #approve
				to: 'plan'
				by: 'Ada')
		equals: #approved.
	self assert: (map plotsIn: 'Grace') size equals: 5.
	self assert: (map areaForBeacon: 'Grace') beaconCount equals: 1
]

{ #category : 'tests' }
BVCArchitectPlotProposalTest >> testExpiryFromSubmission [
	self
		found: 'Ada'
		x: 0
		y: 0.
	self
		start: 'plan'
		by: 'Grace'
		x: 1
		y: 0.
	now := 1234567.
	self assert: (map submit: 'plan' by: 'Grace') equals: #pending.
	self assert: (map proposalAt: 'plan') deadline equals: now + 604800.
	now := now + 604799.
	self assert: (map statusOf: 'plan') equals: #pending.
	now := now + 1.
	self
		assert: (map
				respond: #approve
				to: 'plan'
				by: 'Ada')
		equals: #expired.
	self assert: (map areaAt: (self x: 1 y: 0)) isNil.
	self assert: (self notices select: [ :e | e second = #expired ]) size equals: 2
]

{ #category : 'tests' }
BVCArchitectPlotProposalTest >> testFrozenGeometryAndLateReplies [
	self betweenNeighbours.
	self
		assert: (map
				respond: #approve
				to: 'plan'
				by: 'Ada')
		equals: #pending.
	self
		assert: (map
				extend: 'plan'
				with: (self x: 1 y: 2)
				by: 'Grace')
		equals: #frozen.
	self
		assert: (map
				withdraw: (self x: 1 y: 1)
				from: 'plan'
				by: 'Grace')
		equals: #withdrawn.
	self
		assert: (map
				respond: #approve
				to: 'plan'
				by: 'Jupiter')
		equals: #withdrawn.
	self
		assert: (self
				start: 'next'
				by: 'Grace'
				x: 1
				y: 0)
		equals: #draft.
	self assert: (map submit: 'next' by: 'Grace') equals: #pending.
	self assert: (map proposalAt: 'next') unanswered size equals: 2
]

{ #category : 'tests' }
BVCArchitectPlotProposalTest >> testManagedApplicationAndRevocation [
    | target foot edit |
    self found:'Ada' x:0 y:0.
    self found:'Grace' x:2 y:0.
    target:=self x:1 y:0.
    foot:=self x:2 y:0.
    edit:=[:id|map surveyEdit:target standing:foot by:'Builder' adding:true area:'Grace' request:id].
    self assert:(map setPermission:#manage for:'Builder' to:#allow in:'Grace' by:'Grace') isAllowed.
    self assert:(edit value:'first') equals:#pending.
    self assert:(map setPermission:#manage for:'Builder' to:#deny in:'Grace' by:'Grace') isAllowed.
    self assert:(map respond:#approve to:'first' by:'Ada') equals:#denied.
    self assert:(map areaAt:target) isNil.
    self assert:(map setPermission:#manage for:'Builder' to:#allow in:'Grace' by:'Grace') isAllowed.
    self assert:(edit value:'next') equals:#pending.
    self assert:(map detailsFor:(map queuedFor:'Ada' limit:1) first) isNil.
    map acknowledge:(map queuedFor:'Ada' limit:1) first for:'Ada'.
    self assert:(map detailsFor:(map queuedFor:'Ada' limit:1) first) first equals:'Grace'.
    self assert:(map answerNotice:'next' state:'pending' response:'allow' by:'Ada') equals:#approved.
    self assert:((map areaNamedById:'Ada') permissionFor:'Grace' action:#connect) equals:#allow.
    self assert:((map areaNamedById:'Ada') permissionFor:'Builder' action:#connect) equals:#ask
]

{ #category : 'tests' }
BVCArchitectPlotProposalTest >> testNewInterestInvalidatesSubmittedGeometry [
	self
		found: 'Ada'
		x: 0
		y: 0.
	self
		start: 'plan'
		by: 'Grace'
		x: 1
		y: 0.
	map submit: 'plan' by: 'Grace'.
	self
		found: 'Jupiter'
		x: 2
		y: 0.
	self
		assert: (map
				respond: #approve
				to: 'plan'
				by: 'Ada')
		equals: #stale.
	self assert: (map areaForBeacon: 'Grace') isNil
]

{ #category : 'tests' }
BVCArchitectPlotProposalTest >> testOverlappingApplicationsFirstAcceptanceWins [
	self
		found: 'Ada'
		x: 0
		y: 0.
	self
		start: 'one'
		by: 'Jupiter'
		x: 1
		y: 0.
	self
		start: 'two'
		by: 'Grace'
		x: 1
		y: 1.
	self
		assert: (map
				extend: 'two'
				with: (self x: 1 y: 0)
				by: 'Grace')
		equals: #draft.
	self assert: (map submit: 'one' by: 'Jupiter') equals: #pending.
	self assert: (map submit: 'two' by: 'Grace') equals: #pending.
	self
		assert: (map
				respond: #approve
				to: 'one'
				by: 'Ada')
		equals: #approved.
	self assert: (map statusOf: 'two') equals: #stale.
	self
		assert: (map
				respond: #approve
				to: 'two'
				by: 'Ada')
		equals: #stale.
	self assert: (map areaAt: (self x: 1 y: 0)) owner equals: 'Jupiter'.
	self assert: (map areaAt: (self x: 1 y: 1)) isNil
]

{ #category : 'tests' }
BVCArchitectPlotProposalTest >> testPartialApprovalCannotExtendDeadline [
	self betweenNeighbours.
	now := 604799.
	self
		assert: (map
				respond: #approve
				to: 'plan'
				by: 'Jupiter')
		equals: #pending.
	now := 604800.
	map expireProposals.
	self assert: (map statusOf: 'plan') equals: #expired.
	self assert: (map areaForBeacon: 'Grace') isNil
]

{ #category : 'tests' }
BVCArchitectPlotProposalTest >> testPermanentClaimRetiresAllOverlappingRequests [
	self
		found: 'Ada'
		x: 0
		y: 0.
	self
		start: 'first'
		by: 'Grace'
		x: 1
		y: 0.
	self
		start: 'second'
		by: 'Jupiter'
		x: 1
		y: 0.
	self assert: (map submit: 'first' by: 'Grace') equals: #pending.
	self assert: (map submit: 'second' by: 'Jupiter') equals: #pending.
	self assert: (map add: (self x: 1 y: 0) to: 'Ada') isAllowed.
	self assert: (map statusOf: 'first') equals: #stale.
	self assert: (map statusOf: 'second') equals: #stale
]

{ #category : 'tests' }
BVCArchitectPlotProposalTest >> testRecheckLostConnection [
	self
		found: 'Ada'
		x: 0
		y: 0.
	self
		found: 'Grace'
		x: 3
		y: 0.
	self assert: (map add: (self x: 2 y: 0) to: 'Grace') isAllowed.
	self
		assert: (map
				propose: (self x: 1 y: 0)
				to: 'Grace'
				as: 'plan'
				by: 'Grace')
		equals: #draft.
	self assert: (map submit: 'plan' by: 'Grace') equals: #pending.
	self assert: (map remove: (self x: 2 y: 0) from: 'Grace') isAllowed.
	self
		assert: (map
				respond: #approve
				to: 'plan'
				by: 'Ada')
		equals: #disconnected.
	self assert: (map plotsIn: 'Grace') size equals: 1
]

{ #category : 'tests' }
BVCArchitectPlotProposalTest >> testRecreatedAreaCannotInheritConsent [
	self betweenNeighbours.
	self
		assert: (map
				respond: #approve
				to: 'plan'
				by: 'Ada')
		equals: #pending.
	map removeBeacon: 'Ada'.
	self
		found: 'Ada'
		x: 0
		y: 0.
	self
		assert: (map
				respond: #approve
				to: 'plan'
				by: 'Jupiter')
		equals: #stale.
	self assert: (map areaForBeacon: 'Grace') isNil
]

{ #category : 'tests' }
BVCArchitectPlotProposalTest >> testRefusalEndsWholeProposal [
	| notices |
	self betweenNeighbours.
	self
		assert: (map
				respond: #approve
				to: 'plan'
				by: 'Jupiter')
		equals: #pending.
	self
		assert: (map
				respond: #refuse
				to: 'plan'
				by: 'Ada')
		equals: #refused.
	self assert: (map proposalAt: 'plan') isNil.
	self assert: (map areaNamedById: 'Grace') isNil.
	notices := self notices.
	self
		assert: (notices collect: [ :e | e last ]) asSet
		equals: #('Grace' 'Ada' 'Jupiter') asSet.
	self assert: (notices allSatisfy: [ :e | e second = #refused ]).
	self
		assert: (self
				start: 'plan'
				by: 'Grace'
				x: 1
				y: 0)
		equals: #duplicateProposal
]

{ #category : 'tests' }
BVCArchitectPlotProposalTest >> testStandingAllowAndNoUnansweredInterests [
	self
		found: 'Ada'
		x: 0
		y: 0.
	self
		start: 'plan'
		by: 'Grace'
		x: 1
		y: 0.
	self
		assert: (map
				setPermission: #connect
				for: 'Grace'
				to: #allow
				in: 'Ada'
				by: 'Ada') isAllowed.
	self assert: (map submit: 'plan' by: 'Grace') equals: #approved.
	self assert: self notices equals: #(#('plan' approved 'Grace')).
	self assert: (map areaForBeacon: 'Grace') owner equals: 'Grace'
]

{ #category : 'tests' }
BVCArchitectPlotProposalTest >> testStandingDenialOverridesEarlierVote [
	self betweenNeighbours.
	self
		assert: (map
				respond: #approve
				to: 'plan'
				by: 'Ada')
		equals: #pending.
	self
		assert: (map
				setPermission: #connect
				for: 'Grace'
				to: #deny
				in: 'Ada'
				by: 'Ada') isAllowed.
	self
		assert: (map
				respond: #approve
				to: 'plan'
				by: 'Jupiter')
		equals: #denied.
	self assert: (map areaForBeacon: 'Grace') isNil
]

{ #category : 'tests' }
BVCArchitectPlotProposalTest >> testUnanimousForWholeFootprint [
	| p |
	self betweenNeighbours.
	p := map proposalAt: 'plan'.
	self assert: p interests size equals: 4.
	self assert: p unanswered equals: #('Ada' 'Jupiter') asSet.
	self assert: p anchors size equals: 2.
	self assert: self notices size equals: 2.
	self assert: (map submit: 'plan' by: 'Grace') equals: #pending.
	self assert: self notices size equals: 2.
	self
		assert: (map
				respond: #approve
				to: 'plan'
				by: 'Grace')
		equals: #notAwaited.
	self
		assert: (map
				respond: #approve
				to: 'plan'
				by: 'Ada')
		equals: #pending.
	self
		assert: (map
				respond: #approve
				to: 'plan'
				by: 'Ada')
		equals: #notAwaited.
	self assert: p unanswered equals: (Set with: 'Jupiter').
	self assert: (map areaForBeacon: 'Grace') isNil.
	p anchors do: [ :a | self assert: (map areaAt: a) isNil ].
	self
		assert: (map
				respond: #approve
				to: 'plan'
				by: 'Jupiter')
		equals: #approved.
	self assert: (map plotsIn: 'Grace') size equals: 2.
	self assert: (map areaForBeacon: 'Grace') owner equals: 'Grace'.
	self assert: self notices size equals: 3.
	self
		assert: (map
				respond: #refuse
				to: 'plan'
				by: 'Jupiter')
		equals: #approved.
	self assert: self notices size equals: 3
]

{ #category : 'tests' }
BVCArchitectPlotProposalTest >> testVerticalChainAcrossSplit [
	| parent child |
	parent := grid
			addressAtFace: #px
			course: 4
			u: 0
			v: 0.
	grid plotsAbove: parent do: [ :p | child := p ].
	self
		assert: (map
				found: 'core'
				named: 'Core'
				owner: 'Ada'
				beacon: 'core'
				at: grid coreAddress) isAllowed.
	self
		assert: (map
				propose: parent
				found: 'base'
				named: 'Base'
				beacon: 'device'
				as: 'plan'
				by: 'Grace')
		equals: #draft.
	self
		assert: (map
				extend: 'plan'
				with: child
				by: 'Grace')
		equals: #draft.
	self assert: (map submit: 'plan' by: 'Grace') equals: #pending.
	self assert: (map areaAt: child) isNil.
	self
		assert: (map
				respond: #approve
				to: 'plan'
				by: 'Ada')
		equals: #approved.
	self assert: (map areaAt: child) == (map areaAt: parent)
]

{ #category : 'helpers' }
BVCArchitectPlotProposalTest >> x: x y: y [
	^ grid
		addressAtFace: #pz
		course: 1324
		u: (x + 100) * 8
		v: (y + 100) * 8
]
