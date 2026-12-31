"
Permanent plot membership for one world and one versioned planet grid. All changes run on the owning writer after authorization.
"
Class {
	#name : 'BVCArchitectPlotMap',
	#superclass : 'Object',
	#instVars : [
		'grid',
		'areas',
		'byPlot',
		'byBeacon',
		'clock',
		'stewardship',
		'proposals',
		'closed',
		'notices',
		'reviewing'
	],
	#category : 'BVC-Architect-Core',
	#package : 'BVC-Architect-Core'
}

{ #category : 'instance creation' }
BVCArchitectPlotMap class >> on: aGrid [
	^ self new initializeOn: aGrid
]

{ #category : 'initialization' }
BVCArchitectPlotMap class >> on: aGrid clock: secondsBlock [
	^ (self on: aGrid) clock: secondsBlock
]

{ #category : 'private' }
BVCArchitectPlotMap >> accept: proposal review: review [
	review publishInto: self.
	self finish: proposal as: #approved.
	self reconcileClaims.
	^ #approved
]

{ #category : 'private' }
BVCArchitectPlotMap >> accepted [
	^ BVCArchitectPlotDecision new reason: #allowed score: nil
]

{ #category : 'notices' }
BVCArchitectPlotMap >> acknowledge: event for: player [
	"Request IDs are never reused. A pending receipt cannot consume a terminal outcome."

	| queue |
	(event isArray and: [ event size = 3 and: [ event last = player ] ])
		ifFalse: [ ^ false ].
	notices ifNil: [ ^ false ].
	queue := notices at: player ifAbsent: [ ^ false ].
	queue remove: event ifAbsent: [ ^ false ].
	queue isEmpty ifTrue: [ notices removeKey: player ].
	^ true
]

{ #category : 'editing' }
BVCArchitectPlotMap >> add: cell to: areaId [
	| anchor area decision |
	area := areas at: areaId ifAbsent: [ ^ self reject: #unknownArea ].
	anchor := grid plotAnchorFor: cell.
	decision := self checkAddition: anchor to: area.
	(self canStage: decision at: anchor)
		ifTrue: [ byPlot at: anchor put: area.
			self reconcileClaims ].
	^ decision
]

{ #category : 'beacons' }
BVCArchitectPlotMap >> addBeacon: beaconId at: cell in: areaId [
	| area anchor |
	self requireString: beaconId.
	area := areas at: areaId ifAbsent: [ ^ self reject: #unknownArea ].
	anchor := grid plotAnchorFor: cell.
	(byBeacon includesKey: beaconId) ifTrue: [ ^ self reject: #duplicateBeacon ].
	(byPlot at: anchor ifAbsent: [ nil ]) == area
		ifFalse: [ ^ self reject: #notMember ].
	self
		install: beaconId
		at: anchor
		in: area.
	self reconcileClaims.
	^ self accepted
]

{ #category : 'plotting' }
BVCArchitectPlotMap >> allows: action by: actor around: point extent: extent [
    "Cover the signed face projections of a body-space box. Only visit the
    starting resolution of each intersected plot band, including at seams."
    | near far minimum maximum start budget |
    near := (1 to: 3) collect: [ :i | ((point at: i) abs - (extent at: i)) max: 0 ].
    far := (1 to: 3) collect: [ :i | (point at: i) abs + (extent at: i) ].
    minimum := (near sum: [ :v | v squared ]) asFloat sqrt floor - grid coreRadiusMeters.
    maximum := (far sum: [ :v | v squared ]) asFloat sqrt floor - grid coreRadiusMeters.
    minimum < 4 ifTrue: [
        (self allows: action by: actor at: grid coreAddress) ifFalse: [ ^ false ] ].
    start := ((minimum max: 4) - 4) // 8 * 8 + 4.
    budget := 8192.
    start to: maximum by: 8 do: [ :course | | resolution |
        resolution := grid resolutionForCourse: course.
        grid faces do: [ :face | | axes normal bounds |
            axes := grid axesForFace: face.
            normal := axes first.
            ((point at: normal abs) * normal sign + (extent at: normal abs)) >= near max ifTrue: [
                bounds := axes allButFirst collect: [ :axis | | x h ratios |
                    x := (point at: axis abs) * axis sign.
                    h := extent at: axis abs.
                    ratios := near max = 0
                        ifTrue: [ #(-1 1) ]
                        ifFalse: [ {(x - h) / near max. (x + h) / near max.
                            (x - h) / (far at: normal abs). (x + h) / (far at: normal abs)} ].
                    {ratios min max: -1. ratios max min: 1} collect: [ :v |
                        (grid indexForCoordinate: v resolution: resolution) // 8 * 8 ] ].
                bounds first first to: bounds first last by: 8 do: [ :u |
                    bounds last first to: bounds last last by: 8 do: [ :v |
                        budget := budget - 1.
                        (budget < 0 or: [ (self allows: action by: actor at:
                            (grid addressAtFace: face course: course u: u v: v)) not ]) ifTrue: [ ^ false ] ] ] ] ] ].
    ^ true
]

{ #category : 'plotting' }
BVCArchitectPlotMap >> allows: action by: actor at: cell [
    | area |
    area := self areaAt: cell.
    area ifNil: [ ^ true ].
    (action == #fixtures and: [ (area permissionFor: actor action: #build) ~= #allow ]) ifTrue: [ ^ false ].
    ^ (area permissionFor: actor action: action) = #allow
]

{ #category : 'plotting' }
BVCArchitectPlotMap >> amendSurvey: prior cells: cells request: request [
    | replacement result |
    self requireString: request.
    (self statusOf: request) = #unknownProposal ifFalse: [ ^ #duplicateProposal ].
    cells isEmpty ifTrue: [ ^ self retireSurvey: prior state: #withdrawn ].
    replacement := BVCArchitectPlotProposal new id: request applicant: prior applicant
        area: prior areaId target: prior target named: prior name beacon: nil.
    result := self revise: replacement cells: cells.
    result = #draft ifFalse: [ ^ result ].
    self retireSurvey: prior state: #superseded.
    result := self submit: request by: prior applicant.
    (result = #pending and: [prior isPending]) ifTrue: [
        replacement submittedAt: prior deadline - (7 * 86400)].
    ^ result
]

{ #category : 'plotting' }
BVCArchitectPlotMap >> answerNotice: identifier state: state response: response by: actor [
    "A receipt cannot vote, and a stale response cannot change standing permissions."
    | queue event decision result proposal rules |
    queue := self noticesFor: actor limit: 1.
    queue isEmpty ifTrue: [ ^ #stale ].
    event := queue first.
    (event first = identifier and: [event second asString = state]) ifFalse: [ ^ #stale ].
    event second = #pending ifFalse: [
        response = 'ack' ifFalse: [ ^ #invalidResponse ].
        self acknowledge: event for: actor.
        ^ #received ].
    (#('approve' 'refuse' 'allow' 'deny') includes: response) ifFalse: [ ^ #invalidResponse ].
    decision := (#('approve' 'allow') includes: response) ifTrue: [#approve] ifFalse: [#refuse].
    proposal := self proposalAt: identifier.
    rules := proposal interests select: [:entry | entry fourth = actor and: [entry last = #ask]].
    result := self respond: decision to: identifier by: actor.
    ((#('allow' 'deny') includes: response) and: [#(pending approved refused) includes: result]) ifTrue: [
        rules do: [:entry |
            self setPermission: entry fifth for: (proposal target ifNil:[proposal applicant] ifNotNil:[:area|area owner])
                to: (decision = #approve ifTrue: [#allow] ifFalse: [#deny])
                in: entry second by: actor]].
    ^ result
]

{ #category : 'accessing' }
BVCArchitectPlotMap >> areaAt: cell [
	^ byPlot at: (grid plotAnchorFor: cell) ifAbsent: [ nil ]
]

{ #category : 'accessing' }
BVCArchitectPlotMap >> areaForBeacon: beaconId [
	^ byBeacon at: beaconId ifAbsent: [ nil ]
]

{ #category : 'accessing' }
BVCArchitectPlotMap >> areaNamedById: areaId [
	^ areas at: areaId ifAbsent: [ nil ]
]

{ #category : 'private' }
BVCArchitectPlotMap >> assessmentAt: anchor owner: ownerId vertical: vertical [
	| projected decision |
	projected := self horizontalFrom: anchor owner: ownerId.
	decision := BVCArchitectPlotDecision new
			reason: (vertical ifTrue: [ #vertical ] ifFalse: [ #allowed ])
			score: (self score: projected).
	(vertical or: [ decision isRestricted not ])
		ifTrue: [ ^ self
				checkProtection: decision
				at: anchor
				for: ownerId ].	"For a restricted merge every contributing holding must already be restricted and improve."
	projected remove: anchor.
	[ projected isEmpty ]
		whileFalse: [ | prior |
			prior := self horizontalFrom: projected anyOne owner: ownerId.
			(self score: prior) >= decision compactness
				ifTrue: [ ^ BVCArchitectPlotDecision new
						reason: #compactness
						score: decision compactness ].
			projected removeAll: prior ].
	^ self
		checkProtection: decision
		at: anchor
		for: ownerId
]

{ #category : 'private' }
BVCArchitectPlotMap >> begin: proposal at: cell [
	self requireString: proposal identifier.
	(self statusOf: proposal identifier) = #unknownProposal
		ifFalse: [ ^ #duplicateProposal ].
	^ self revise: proposal cells: {grid plotAnchorFor: cell}
]

{ #category : 'private' }
BVCArchitectPlotMap >> canStage: decision at: anchor [
	reviewing ifNil: [ ^ decision isAllowed ].
	(decision isAllowed or: [ decision reason = #conditional ])
		ifFalse: [ ^ false ].
	decision interests
		keysAndValuesDo: [ :key :entry |
			reviewing
				at: {anchor.
						areas at: key first.
						key last}
				put: entry last ].
	^ true
]

{ #category : 'private' }
BVCArchitectPlotMap >> checkAddition: anchor to: area [
	(byPlot includesKey: anchor) ifTrue: [ ^ self reject: #occupied ].
	self
		radialTo: anchor
		do: [ :a |
			(byPlot at: a ifAbsent: [ nil ]) == area
				ifTrue: [ ^ self
						assessmentAt: anchor
						owner: area owner
						vertical: true ] ].
	self
		lateralTo: anchor
		do: [ :a |
			(byPlot at: a ifAbsent: [ nil ]) == area
				ifTrue: [ ^ self
						assessmentAt: anchor
						owner: area owner
						vertical: false ] ].
	^ self reject: #disconnected
]

{ #category : 'private' }
BVCArchitectPlotMap >> checkApplications [
	proposals
		ifNotNil: [ proposals
				keysAndValuesDo: [ :id :p |
					(p identifier = id and: [ closed isNil or: [ (closed includesKey: id) not ] ])
						ifFalse: [ self error: 'Invalid application identity' ].
					p checkOn: grid ] ].
	notices
		ifNotNil: [ notices
				keysAndValuesDo: [ :player :queue |
					queue asSet size = queue size ifFalse: [ self error: 'Duplicate plot notice' ].
					queue
						do: [ :event |
							(event size = 3
								and: [ event last = player
										and: [ event second = #pending
												ifTrue: [ | p |
													p := proposals at: event first.
													p isPending and: [ p unanswered includes: player ] ]
												ifFalse: [ (closed at: event first) = event second ] ] ])
								ifFalse: [ self error: 'Invalid plot notice' ] ] ] ]
]

{ #category : 'private' }
BVCArchitectPlotMap >> checkGrid: expected [
	(reviewing isNil
		and: [ clock isNil
				and: [ grid coreAddress = expected coreAddress
						and: [ grid coreRadiusMeters = expected coreRadiusMeters ] ] ])
		ifFalse: [ self error: 'Incorrect plot checkpoint scope' ]
]

{ #category : 'private' }
BVCArchitectPlotMap >> checkMembership [
	| count devices |
	count := devices := 0.
	areas
		keysAndValuesDo: [ :id :area |
			id = area identifier ifFalse: [ self error: 'Invalid area index' ].
			area checkIndexes: byPlot beacons: byBeacon.
			devices := devices + area beaconCount.
			count := count + (self plotsIn: id) size ].
	(count = byPlot size and: [ devices = byBeacon size ])
		ifFalse: [ self error: 'Disconnected plots or orphan beacon' ].
	byPlot
		keysDo: [ :anchor |
			(grid plotAnchorFor: anchor) = anchor
				ifFalse: [ self error: 'Invalid plot anchor' ] ]
]

{ #category : 'private' }
BVCArchitectPlotMap >> checkProtection: decision at: anchor for: player [
	| details |
	decision isAllowed ifFalse: [ ^ decision ].
	details := Dictionary new.
	(self interestsAt: anchor for: player)
		do: [ :key |
			| area action |
			area := key first.
			action := key last.
			details
				at: {area identifier.
						action}
				put: {area owner.
						area permissionFor: player action: action} ].
	decision applyInterests: details.
	^ decision
]

{ #category : 'private' }
BVCArchitectPlotMap >> checkRemoval: anchor from: area [
	| remaining |
	(byPlot at: anchor ifAbsent: [ nil ]) == area
		ifFalse: [ ^ self reject: #notMember ].
	(area hasBeaconAt: anchor) ifTrue: [ ^ self reject: #beaconPresent ].	"In a connected area every component after removal must touch the removed plot."
	remaining := self
			connectedTo: area beaconPlot
			in: area
			excluding: anchor.
	self
		lateralTo: anchor
		do: [ :a |
			((byPlot at: a ifAbsent: [ nil ]) == area and: [ (remaining includes: a) not ])
				ifTrue: [ ^ self reject: #disconnected ] ].
	self
		radialTo: anchor
		do: [ :a |
			((byPlot at: a ifAbsent: [ nil ]) == area and: [ (remaining includes: a) not ])
				ifTrue: [ ^ self reject: #disconnected ] ].
	^ BVCArchitectPlotDecision new
		reason: #allowed
		score: (self scoreAfterRemoving: anchor owner: area owner)
]

{ #category : 'private' }
BVCArchitectPlotMap >> checkReplayBudget [
	"A bridge edit can defer each subsequent cell. Bound attempts and weight successful additions by the largest possible affected holding."

	| attempts work |
	proposals ifNil: [ ^ self ].
	attempts := work := 0.
	proposals
		valuesDo: [ :p |
			p isPending
				ifTrue: [ | n |
					n := p anchors size.
					attempts := attempts + (n * (n + 1) // 2).
					work := work + (n * (byPlot size + n)).
					(attempts > 256 or: [ work > 65536 ])
						ifTrue: [ self error: 'Plot checkpoint exceeds GT proposal replay budget' ] ] ]
]

{ #category : 'private' }
BVCArchitectPlotMap >> checkpointText [
	"Group anchors by the same area, face and course. Store one U,V pair per plot, without repeating address objects."

	| snapshot groups |
	reviewing ifNotNil: [ self error: 'Cannot save a preview' ].
	groups := Dictionary new.
	byPlot
		keysAndValuesDo: [ :a :area |
			| coords |
			coords := groups
					at: {area.
							a face.
							a course}
					ifAbsentPut: [ OrderedCollection new ].
			coords
				add: a u;
				add: a v ].
	snapshot := self shallowCopy.
	snapshot prepareSnapshot: groups.
	^ STON toString: snapshot
]

{ #category : 'private' }
BVCArchitectPlotMap >> clock: secondsBlock [
	clock := secondsBlock
]

{ #category : 'accessing' }
BVCArchitectPlotMap >> compactnessAt: cell [
	| plots |
	plots := self holdingAt: cell.
	plots isEmpty ifTrue: [ ^ nil ].
	^ self score: plots
]

{ #category : 'private' }
BVCArchitectPlotMap >> componentFrom: seed adjacent: visit accepting: accepts [
	"Visit only the affected connected component. Include the proposed seed even before publication."

	| result queue |
	result := Set with: seed.
	queue := OrderedCollection with: seed.
	[ queue isEmpty ]
		whileFalse: [ visit
				value: queue removeFirst
				value: [ :each |
					((result includes: each) not and: [ accepts value: each ])
						ifTrue: [ result add: each.
							queue addLast: each ] ] ].
	^ result
]

{ #category : 'private' }
BVCArchitectPlotMap >> connectedTo: seed in: area excluding: omitted [
	^ self
		componentFrom: seed
		adjacent: [ :a :visit |
			self lateralTo: a do: visit.
			self radialTo: a do: visit ]
		accepting: [ :a | a ~= omitted and: [ (byPlot at: a ifAbsent: [ nil ]) == area ] ]
]

{ #category : 'private' }
BVCArchitectPlotMap >> consumeHoldingIn: nearby at: seconds into: affected [
	"The nearest edge of each combined holding contributes. Keep all ties."

	| seed ownerId holding nearest contributors width |
	seed := nearby keys anyOne.
	ownerId := (byPlot at: seed) owner.
	holding := self horizontalFrom: seed owner: ownerId.
	nearest := nearby at: seed.
	contributors := Set new.
	holding
		do: [ :p |
			| distance |
			distance := nearby removeKey: p ifAbsent: [ nil ].
			distance
				ifNotNil: [ distance < nearest
						ifTrue: [ nearest := distance.
							contributors := Set new ].
					distance = nearest ifTrue: [ contributors add: (byPlot at: p) ] ] ].
	nearest = 1 ifTrue: [ ^ self ].
	width := self rings widthFor: holding stars: (self starsFor: ownerId).
	contributors
		do: [ :area |
			nearest <= (1 + (area remainingWidth: width at: seconds))
				ifTrue: [ affected
						add: {area.
								#reserve} ] ]
]

{ #category : 'private' }
BVCArchitectPlotMap >> coverage [
	^ reviewing
]

{ #category : 'private' }
BVCArchitectPlotMap >> detailsFor: event [
	| p |
	event second = #pending ifFalse: [ ^ nil ].
	p := proposals at: event first.
	^ {p target ifNil:[p applicant] ifNotNil:[:area|area owner].
		p areaId.
		p name.
		p anchors.
		p interests.
		p deadline}
]

{ #category : 'proposals' }
BVCArchitectPlotMap >> expireProposals [
	| seconds |
	proposals ifNil: [ ^ self ].
	seconds := self now.
	proposals values asArray
		do: [ :p |
			(p isPending and: [ seconds >= p deadline ])
				ifTrue: [ self finish: p as: #expired ] ]
]

{ #category : 'proposals' }
BVCArchitectPlotMap >> extend: requestId with: cell by: player [
	| proposal |
	proposal := self proposalAt: requestId.
	proposal ifNil: [ ^ self statusOf: requestId ].
	player = proposal applicant ifFalse: [ ^ #notApplicant ].
	proposal isPending ifTrue: [ ^ #frozen ].
	^ self
		revise: proposal
		cells: (proposal anchors copyWith: (grid plotAnchorFor: cell))
]

{ #category : 'private' }
BVCArchitectPlotMap >> finish: proposal as: state [
	| players |
	proposals removeKey: proposal identifier.
	closed ifNil: [ closed := Dictionary new ].
	closed at: proposal identifier put: state.
	players := proposal isPending
			ifTrue: [ proposal stakeholders ]
			ifFalse: [ Set new ].
	players
		do: [ :player |
			self
				acknowledge: {proposal identifier.
						#pending.
						player}
				for: player ].
	players add: proposal applicant.
	self
		notify: proposal
		state: state
		recipients: players.
	^ state
]

{ #category : 'beacons' }
BVCArchitectPlotMap >> found: areaId named: aName owner: ownerId beacon: beaconId at: cell [
	| anchor area decision |
	{areaId.
		aName.
		ownerId.
		beaconId} do: [ :each | self requireString: each ].
	anchor := grid plotAnchorFor: cell.
	(areas includesKey: areaId) ifTrue: [ ^ self reject: #duplicateArea ].
	(byBeacon includesKey: beaconId) ifTrue: [ ^ self reject: #duplicateBeacon ].
	(byPlot includesKey: anchor) ifTrue: [ ^ self reject: #occupied ].
	decision := self
			assessmentAt: anchor
			owner: ownerId
			vertical: false.
	(self canStage: decision at: anchor) ifFalse: [ ^ decision ].
	area := BVCArchitectPlottedArea new
			identifier: areaId
			named: aName
			owner: ownerId.
	area recordActivityAt: self now.
	self
		install: beaconId
		at: anchor
		in: area.
	areas at: areaId copy put: area.
	byPlot at: anchor put: area.
	self reconcileClaims.
	^ decision
]

{ #category : 'accessing' }
BVCArchitectPlotMap >> holdingAt: cell [
	"Only this owner's contiguous horizontal component at this elevation."

	| anchor area |
	anchor := grid plotAnchorFor: cell.
	area := byPlot at: anchor ifAbsent: [ ^ Set new ].
	^ self horizontalFrom: anchor owner: area owner
]

{ #category : 'private' }
BVCArchitectPlotMap >> horizontalFrom: seed owner: ownerId [
	^ self
		horizontalFrom: seed
		owner: ownerId
		excluding: nil
]

{ #category : 'private' }
BVCArchitectPlotMap >> horizontalFrom: seed owner: ownerId excluding: omitted [
	^ self
		componentFrom: seed
		adjacent: [ :a :visit | self lateralTo: a do: visit ]
		accepting: [ :a |
			| area |
			area := byPlot at: a ifAbsent: [ nil ].
			a ~= omitted and: [ area notNil and: [ area owner = ownerId ] ] ]
]

{ #category : 'initialization' }
BVCArchitectPlotMap >> initializeOn: aGrid [
	grid := aGrid.
	areas := Dictionary new.
	byPlot := Dictionary new.
	byBeacon := Dictionary new
]

{ #category : 'private' }
BVCArchitectPlotMap >> install: beaconId at: anchor in: area [
	area install: beaconId at: anchor.
	byBeacon at: beaconId copy put: area
]

{ #category : 'private' }
BVCArchitectPlotMap >> installPlots: plotsIndex areas: areaIndex beacons: beaconIndex [
	"The owning writer publishes a successfully revalidated review without interleaving edits."

	plotsIndex publishTo: byPlot.
	areaIndex publishTo: areas.
	beaconIndex publishTo: byBeacon
]

{ #category : 'private' }
BVCArchitectPlotMap >> interestsAt: anchor for: player [
	"The reverse search covers the automatic ring and at most six extra rings."

	| affected nearby seconds |
	affected := Set new.
	(areas isEmpty
		or: [ areas size = 1 and: [ areas values anyOne owner = player ] ])
		ifTrue: [ ^ affected ].
	seconds := self now.
	nearby := Dictionary new.
	self
		radialTo: anchor
		do: [ :p |
			byPlot
				at: p
				ifPresent: [ :area |
					area owner ~= player
						ifTrue: [ affected
								add: {area.
										#connect} ] ] ].
	self rings
		from: {anchor}
		through: 7
		do: [ :ring :distance |
			ring
				do: [ :p |
					byPlot
						at: p
						ifPresent: [ :area |
							area owner ~= player
								ifTrue: [ distance = 1
										ifTrue: [ affected
												add: {area.
														#connect} ].
									nearby at: p put: distance ] ] ] ].
	(nearby values allSatisfy: [ :distance | distance = 1 ]) ifTrue: [ ^ affected ].
	[ nearby isEmpty ]
		whileFalse: [ self
				consumeHoldingIn: nearby
				at: seconds
				into: affected ].
	^ affected
]

{ #category : 'private' }
BVCArchitectPlotMap >> lateralTo: anchor do: aBlock [
	anchor isCore ifTrue: [ ^ self ].
	#(positiveU negativeU positiveV negativeV)
		do: [ :edge | aBlock value: (grid plotNeighbourOf: anchor across: edge) ]
]

{ #category : 'private' }
BVCArchitectPlotMap >> migrateGTSeconds [
	"Version one used the GT 1901 epoch for the default clock. Preserve elapsed time."

	areas valuesDo: [ :area | area shiftActivityBy: -2177452800 ].
	proposals
		ifNotNil: [ proposals valuesDo: [ :p | p shiftDeadlineBy: -2177452800 ] ]
]

{ #category : 'private' }
BVCArchitectPlotMap >> nextDeadline [
	| earliest |
	proposals
		ifNotNil: [ proposals
				valuesDo: [ :p |
					p isPending
						ifTrue: [ earliest := earliest
									ifNil: [ p deadline ]
									ifNotNil: [ earliest min: p deadline ] ] ] ].
	^ earliest
]

{ #category : 'notices' }
BVCArchitectPlotMap >> noticesFor: player limit: count [
	self expireProposals.
	^ self queuedFor: player limit: count
]

{ #category : 'private' }
BVCArchitectPlotMap >> notify: proposal state: state recipients: players [
	notices ifNil: [ notices := Dictionary new ].
	players
		do: [ :player |
			(notices at: player copy ifAbsentPut: [ OrderedCollection new ])
				add: {proposal identifier.
						state.
						player copy} ]
]

{ #category : 'private' }
BVCArchitectPlotMap >> now [
	^ clock
		ifNil: [ DateAndTime now asUnixTime asInteger ]
		ifNotNil: [ clock value ]
]

{ #category : 'plotting' }
BVCArchitectPlotMap >> placeBeacon: id named: title by: actor atCentimetres: coordinates [
    | cell area |
    cell := grid addressAtX: coordinates first / 100.0 y: coordinates second / 100.0 z: coordinates third / 100.0.
    area := self areaAt: cell.
    area ifNil: [ ^ self found: id named: title owner: actor beacon: id at: cell ].
    area owner = actor ifFalse: [ ^ self reject: #denied ].
    ^ self addBeacon: id at: cell in: area identifier
]

{ #category : 'accessing' }
BVCArchitectPlotMap >> plotsIn: areaId [
	| area |
	area := areas at: areaId.
	^ self
		connectedTo: area beaconPlot
		in: area
		excluding: nil
]

{ #category : 'private' }
BVCArchitectPlotMap >> prepareReviewAt: seconds [
	clock := [ seconds ].
	reviewing := Dictionary new.
	byPlot := BVCArchitectPlotReviewIndex new on: byPlot.
	areas := BVCArchitectPlotReviewIndex new on: areas.
	byBeacon := BVCArchitectPlotReviewIndex new on: byBeacon.
	proposals := nil.
	closed := nil.
	notices := nil
]

{ #category : 'private' }
BVCArchitectPlotMap >> prepareSnapshot: groups [
	clock := nil.
	byPlot := {#coordinatesV1.
			groups associations
				collect: [ :assoc | assoc key copyWith: assoc value asArray ]}
]

{ #category : 'checking' }
BVCArchitectPlotMap >> previewAddition: cell to: areaId [
	^ self
		checkAddition: (grid plotAnchorFor: cell)
		to: (areas at: areaId ifAbsent: [ ^ self reject: #unknownArea ])
]

{ #category : 'checking' }
BVCArchitectPlotMap >> previewRemoval: cell from: areaId [
	^ self
		checkRemoval: (grid plotAnchorFor: cell)
		from: (areas at: areaId ifAbsent: [ ^ self reject: #unknownArea ])
]

{ #category : 'proposals' }
BVCArchitectPlotMap >> proposalAt: requestId [
	self expireProposals.
	^ proposals ifNotNil: [ proposals at: requestId ifAbsent: [ nil ] ]
]

{ #category : 'proposals' }
BVCArchitectPlotMap >> propose: cell found: areaId named: aName beacon: beaconId as: requestId by: player [
	^ self
		begin: (BVCArchitectPlotProposal new
				id: requestId
				applicant: player
				area: areaId
				target: nil
				named: aName
				beacon: beaconId)
		at: cell
]

{ #category : 'proposals' }
BVCArchitectPlotMap >> propose: cell to: areaId as: requestId by: player [
	| area |
	area := areas at: areaId ifAbsent: [ ^ #unknownArea ].
	(area canManage: player) ifFalse: [ ^ #notOwner ].
	^ self
		begin: (BVCArchitectPlotProposal new
				id: requestId
				applicant: player
				area: areaId
				target: area
				named: area name
				beacon: nil)
		at: cell
]

{ #category : 'private' }
BVCArchitectPlotMap >> publishInto: live [
	live
		installPlots: byPlot
		areas: areas
		beacons: byBeacon
]

{ #category : 'private' }
BVCArchitectPlotMap >> queuedFor: player limit: count [
	| queue |
	(count isInteger and: [ count between: 1 and: 64 ])
		ifFalse: [ self error: 'Invalid notice batch' ].
	notices ifNil: [ ^ #() ].
	queue := notices at: player ifAbsent: [ ^ #() ].
	^ (1 to: (count min: queue size))
		collect: [ :index |
			| event |
			event := queue at: index.
			{event first copy.
				event second.
				event third copy} ]
]

{ #category : 'private' }
BVCArchitectPlotMap >> radialTo: anchor do: aBlock [
	(grid plotBelow: anchor) ifNotNil: [ :below | aBlock value: below ].
	grid plotsAbove: anchor do: aBlock
]

{ #category : 'private' }
BVCArchitectPlotMap >> reconcileClaims [
	"Retire whole applications immediately when any proposed plot is taken or the target area disappears."

	proposals ifNil: [ ^ self ].
	self expireProposals.
	proposals values asArray
		do: [ :p |
			((p anchors anySatisfy: [ :a | byPlot includesKey: a ])
				or: [ p target
						ifNil: [ (areas includesKey: p areaId) or: [ byBeacon includesKey: p beacon ] ]
						ifNotNil: [ :original | (areas at: p areaId ifAbsent: [ nil ]) ~~ original ] ])
				ifTrue: [ self finish: p as: #stale ] ]
]

{ #category : 'permissions' }
BVCArchitectPlotMap >> recordBuildActivityAt: cell by: actor authorizedBy: mayBuild [
	"The writer supplies its existing build authorization for this actor and area."

	| area |
	area := self areaAt: cell.
	area ifNil: [ ^ false ].
	self requireString: actor.
	(mayBuild value: actor value: area) ifFalse: [ ^ false ].
	area recordActivityAt: self now.
	^ true
]

{ #category : 'private' }
BVCArchitectPlotMap >> recoverApplications [
	"Expire first. Never publish on recovery, even when standing permissions have changed."

	| size |
	proposals ifNil: [ ^ false ].
	size := proposals size.
	self reconcileClaims.
	proposals values asArray
		do: [ :p |
			p isPending
				ifTrue: [ | stage result |
					stage := self reviewAt: self now.
					result := stage review: p cells: p anchors.
					result = #valid
						ifTrue: [ (p matches: stage coverage) ifFalse: [ self finish: p as: #stale ] ]
						ifFalse: [ self finish: p as: result ] ] ].
	^ size ~= proposals size
]

{ #category : 'private' }
BVCArchitectPlotMap >> reject: reason [
	^ BVCArchitectPlotDecision new reason: reason score: nil
]

{ #category : 'editing' }
BVCArchitectPlotMap >> remove: cell from: areaId [
	| anchor decision |
	anchor := grid plotAnchorFor: cell.
	decision := self
			checkRemoval: anchor
			from: (areas at: areaId ifAbsent: [ ^ self reject: #unknownArea ]).
	decision isAllowed ifTrue: [ byPlot removeKey: anchor ].
	^ decision
]

{ #category : 'beacons' }
BVCArchitectPlotMap >> removeBeacon: beaconId [
	| area released |
	area := byBeacon at: beaconId ifAbsent: [ ^ self reject: #unknownBeacon ].
	area beaconCount = 1
		ifTrue: [ released := self plotsIn: area identifier.
			released do: [ :a | byPlot removeKey: a ].
			areas removeKey: area identifier ].
	area uninstall: beaconId.
	byBeacon removeKey: beaconId.
	self reconcileClaims.
	^ self accepted
]

{ #category : 'private' }
BVCArchitectPlotMap >> requireString: value [
	(value isString and: [ value trimBoth notEmpty ])
		ifFalse: [ self error: 'Expected a nonempty identifier or name' ]
]

{ #category : 'permissions' }
BVCArchitectPlotMap >> reservationWidthAt: cell [
	| area holding width |
	area := self areaAt: cell.
	area ifNil: [ ^ 0 ].
	holding := self holdingAt: cell.
	width := self rings widthFor: holding stars: (self starsFor: area owner).
	^ area remainingWidth: width at: self now
]

{ #category : 'proposals' }
BVCArchitectPlotMap >> respond: response to: requestId by: player [
	| proposal review result seconds |
	proposal := self proposalAt: requestId.
	proposal ifNil: [ ^ self statusOf: requestId ].
	proposal isPending ifFalse: [ ^ #notSubmitted ].
	(#(approve refuse) identityIncludes: response) ifFalse: [ ^ #invalidResponse ].
	(proposal unanswered includes: player) ifFalse: [ ^ #notAwaited ].
	seconds := self now.
	seconds >= proposal deadline ifTrue: [ ^ self finish: proposal as: #expired ].
	response = #refuse ifTrue: [ ^ self finish: proposal as: #refused ].
	review := self reviewAt: seconds.
	result := review review: proposal cells: proposal anchors.
	result = #valid ifFalse: [ ^ self finish: proposal as: result ].
	(proposal matches: review coverage)
		ifFalse: [ ^ self finish: proposal as: #stale ].
	proposal approve: player.
	self
		acknowledge: {requestId.
				#pending.
				player}
		for: player.
	proposal unanswered isEmpty ifFalse: [ ^ #pending ].
	^ self accept: proposal review: review
]

{ #category : 'private' }
BVCArchitectPlotMap >> restoreIndex [
	"Legacy embedded checkpoints already have an address dictionary."

	| index |
	proposals ifNotNil: [ proposals valuesDo: [ :p | p restoreCoverageIndex ] ].
	areas valuesDo: [ :area | area restorePermissionIndex ].
	byPlot isDictionary
		ifTrue: [ byPlot rehash.
			^ self ].
	(byPlot isArray and: [ byPlot size = 2 and: [ byPlot first = #coordinatesV1 ] ])
		ifFalse: [ self error: 'Unknown plot index' ].
	index := Dictionary new.
	byPlot second
		do: [ :row |
			| area coords |
			area := row first.
			(areas at: area identifier) == area
				ifFalse: [ self error: 'Unknown plot owner area' ].
			coords := row fourth.
			1
				to: coords size
				by: 2
				do: [ :i |
					| anchor |
					anchor := grid
							addressAtFace: row second
							course: row third
							u: (coords at: i)
							v: (coords at: i + 1).
					(index includesKey: anchor) ifTrue: [ self error: 'Duplicate plot' ].
					index at: anchor put: area ] ].
	byPlot := index
]

{ #category : 'plotting' }
BVCArchitectPlotMap >> retireSurvey: application state: state [
    "New geometry gets a fresh vote identity. Retire the obsolete pending event silently."
    application stakeholders do: [:stakeholder |
        self acknowledge: {application identifier. #pending. stakeholder} for: stakeholder].
    proposals removeKey: application identifier.
    closed ifNil: [closed := Dictionary new].
    closed at: application identifier put: state.
    ^ state
]

{ #category : 'private' }
BVCArchitectPlotMap >> review: proposal cells: cells [
	"Replay through the normal founding and addition rules. Retry disconnected cells after a draft bridge is removed if another route remains."

	| remaining result deferred |
	remaining := cells asOrderedCollection copy.
	proposal target
		ifNil: [ result := self
					found: proposal areaId
					named: proposal name
					owner: proposal applicant
					beacon: proposal beacon
					at: remaining removeFirst.
			(result isAllowed or: [ result reason = #conditional ])
				ifFalse: [ ^ result reason ] ]
		ifNotNil: [ :original | (areas at: proposal areaId ifAbsent: [ nil ]) == original ifFalse: [ ^ #stale ].
            (original canManage:proposal applicant) ifFalse:[ ^ #denied ] ].
	[ remaining isEmpty ]
		whileFalse: [ deferred := OrderedCollection new.
			remaining
				do: [ :cell |
					result := self add: cell to: proposal areaId.
					(result isAllowed or: [ result reason = #conditional ])
						ifFalse: [ result reason = #disconnected ifFalse: [ ^ result reason ].
							deferred add: cell ] ].
			deferred size = remaining size ifTrue: [ ^ #disconnected ].
			remaining := deferred ].
	^ #valid
]

{ #category : 'private' }
BVCArchitectPlotMap >> reviewAt: seconds [
	"Only the indexes change during additions. Never install a beacon on a shared area in this review."

	^ self shallowCopy prepareReviewAt: seconds
]

{ #category : 'private' }
BVCArchitectPlotMap >> revise: proposal cells: cells [
	| review result |
	review := self reviewAt: self now.
	result := review review: proposal cells: cells.
	result = #valid ifFalse: [ ^ result ].
	proposal geometry: cells coverage: review coverage.
	proposals ifNil: [ proposals := Dictionary new ].
	proposals at: proposal identifier put: proposal.
	^ #draft
]

{ #category : 'private' }
BVCArchitectPlotMap >> rings [
	^ BVCArchitectPlotRings new grid: grid
]

{ #category : 'private' }
BVCArchitectPlotMap >> score: anchors [
	^ BVCArchitectPlotSpan new compactnessOf: anchors on: grid
]

{ #category : 'private' }
BVCArchitectPlotMap >> scoreAfterRemoving: anchor owner: ownerId [
	"Report the lowest score among horizontal components affected by this removal."

	| neighbours lowest |
	neighbours := Set new.
	self
		lateralTo: anchor
		do: [ :a |
			byPlot
				at: a
				ifPresent: [ :area | area owner = ownerId ifTrue: [ neighbours add: a ] ] ].
	[ neighbours isEmpty ]
		whileFalse: [ | component score |
			component := self
					horizontalFrom: neighbours anyOne
					owner: ownerId
					excluding: anchor.
			score := self score: component.
			lowest := lowest ifNil: [ score ] ifNotNil: [ lowest min: score ].
			neighbours := neighbours difference: component ].
	^ lowest
]

{ #category : 'plotting' }
BVCArchitectPlotMap >> setPermission: action for: player to: rule in: areaId by: actor [
    | area |
    area := areas at: areaId ifAbsent: [ ^ self reject: #unknownArea ].
    area owner = actor ifFalse: [ ^ self reject: #notOwner ].
    (area validPermission: action for: player to: rule) ifFalse: [ ^ self reject: #invalidPermission ].
    area set: action for: player to: rule.
    (action == #manage and: [(area canManage:player) not and:[proposals notNil]]) ifTrue:[
        proposals values asArray do:[:p|
            (p target == area and:[p applicant = player]) ifTrue:[self finish:p as:#denied]]].
    ^ self accepted
]

{ #category : 'private' }
BVCArchitectPlotMap >> starsFor: ownerId [
	^ stewardship
		ifNil: [ 3 ]
		ifNotNil: [ stewardship at: ownerId ifAbsent: [ 3 ] ]
]

{ #category : 'proposals' }
BVCArchitectPlotMap >> statusOf: requestId [
	(self proposalAt: requestId)
		ifNotNil: [ :p | ^ p isPending ifTrue: [ #pending ] ifFalse: [ #draft ] ].
	^ closed
		ifNil: [ #unknownProposal ]
		ifNotNil: [ closed at: requestId ifAbsent: [ #unknownProposal ] ]
]

{ #category : 'permissions' }
BVCArchitectPlotMap >> stewardshipFor: ownerId stars: stars [
	"Resolved input only. New and unavailable evidence use the neutral tier."

	self requireString: ownerId.
	(stars == #new or: [ stars isInteger and: [ stars between: 1 and: 5 ] ])
		ifFalse: [ self error: 'Invalid land stewardship tier' ].
	stewardship ifNil: [ stewardship := Dictionary new ].
	stewardship
		at: ownerId copy
		put: (stars = #new ifTrue: [ 3 ] ifFalse: [ stars ])
]

{ #category : 'proposals' }
BVCArchitectPlotMap >> submit: requestId by: player [
	| proposal review result seconds |
	proposal := self proposalAt: requestId.
	proposal ifNil: [ ^ self statusOf: requestId ].
	player = proposal applicant ifFalse: [ ^ #notApplicant ].
	proposal isPending ifTrue: [ ^ #pending ].
	seconds := self now.
	review := self reviewAt: seconds.
	result := review review: proposal cells: proposal anchors.
	result = #valid ifFalse: [ ^ self finish: proposal as: result ].
	proposal geometry: proposal anchors coverage: review coverage.
	proposal submittedAt: seconds.
	proposal stakeholders isEmpty
		ifTrue: [ ^ self accept: proposal review: review ].
	self
		notify: proposal
		state: #pending
		recipients: proposal stakeholders.
	^ #pending
]

{ #category : 'plotting' }
BVCArchitectPlotMap >> surveyAddress: parts [
    parts = #(0 0 0 0) ifTrue: [ ^ grid coreAddress ].
    ^ grid addressAtFace: (grid faces at: parts first + 1) course: parts second - 1 u: parts third v: parts fourth
]

{ #category : 'plotting' }
BVCArchitectPlotMap >> surveyApplicationFor: actor area: area [
    proposals ifNil: [ ^ nil ].
    ^ proposals values detect: [:p | p applicant = actor and: [p target == area]] ifNone: [nil]
]

{ #category : 'plotting' }
BVCArchitectPlotMap >> surveyAround: cell and: foot do: visit [
    "Three face steps from the player and target include all touching corners."
    | seen wave |
    seen := Set with: (grid plotAnchorFor: cell) with: (grid plotAnchorFor: foot).
    wave := seen copy.
    3 timesRepeat: [ | next include |
        next := Set new.
        include := [:adjacent | (seen includes: adjacent) ifFalse: [next add: adjacent]].
        wave do: [:anchor |
            self radialTo: anchor do: include.
            self lateralTo: anchor do: include].
        seen addAll: next.
        wave := next ].
    seen do: [:anchor | visit value: anchor value: (byPlot at: anchor ifAbsent: [nil])]
]

{ #category : 'plotting' }
BVCArchitectPlotMap >> surveyAround: cell and: foot for: actor do: visit [
    | drafts |
    drafts := Dictionary new.
    proposals ifNotNil: [ proposals values do: [:p |
        (p applicant = actor and: [p target notNil]) ifTrue: [
            p anchors do: [:a | drafts at: a put: p]]]].
    self surveyAround: cell and: foot do: [:a :area |
        area ifNil: [drafts at: a ifPresent: [:p | visit value: a value: p target value: (p isPending ifTrue: [#pending] ifFalse: [#draft])]]
             ifNotNil: [visit value: a value: area value: #permanent]]
]

{ #category : 'plotting' }
BVCArchitectPlotMap >> surveyEdit: cell standing: foot by: actor adding: adding area: identifier request: request [
    | selection area decision application anchor result |
    self expireProposals.
    selection := self surveySelection: cell standing: foot by: actor adding: adding.
    area := selection first.
    (area notNil and: [area identifier = identifier and: [area canManage: actor]]) ifFalse: [ ^ #stale ].
    decision := selection second.
    application := self surveyApplicationFor: actor area: area.
    anchor := grid plotAnchorFor: cell.
    decision reason = #withdraw ifTrue: [
        ^ self amendSurvey: application cells: (application anchors copyWithout: anchor) request: request].
    decision reason = #conditional ifTrue: [
        application ifNotNil: [
            ^ self amendSurvey: application cells: (application anchors copyWith: anchor) request: request].
        result := self propose: anchor to: identifier as: request by: actor.
        result = #draft ifFalse: [ ^ result ].
        ^ self submit: request by: actor ].
    decision isAllowed ifFalse: [ ^ decision reason ].
    ^ (adding ifTrue: [self add: anchor to: identifier] ifFalse: [self remove: anchor from: identifier]) reason
]

{ #category : 'plotting' }
BVCArchitectPlotMap >> surveySelection: cell standing: foot by: actor adding: adding [
    "Include only the applicant's valid conditional bridges. Never publish review indexes."
    | selection review candidates selected |
    selection := self surveyTarget: cell standing: foot by: actor adding: adding.
    proposals ifNil: [ ^ selection ].
    candidates := proposals values select: [:p | p applicant = actor and: [
        p target notNil]].
    candidates isEmpty ifTrue: [ ^ selection ].
    adding ifFalse: [
        selection first ifNotNil: [ ^ selection ].
        selected := candidates detect: [:p | p anchors includes: (grid plotAnchorFor: cell)] ifNone: [nil].
        selected ifNil: [ ^ selection ].
        ^ {selected target. self reject: #withdraw} ].
    review := self reviewAt: self now.
    candidates do: [:p |
        (review review: p cells: p anchors) = #valid ifFalse: [ ^ selection ]].
    selection := review surveyTarget: cell standing: foot by: actor adding: true.
    (selection first notNil and: [selection second isAllowed and: [
        (self surveyApplicationFor: actor area: selection first) notNil]]) ifTrue: [
            ^ {selection first. BVCArchitectPlotDecision new reason: #conditional score: selection second compactness} ].
    ^ selection
]

{ #category : 'plotting' }
BVCArchitectPlotMap >> surveyTarget: cell standing: foot by: actor adding: adding [
    "Answer the named area and the same decision used by the writer. Never choose by dictionary order."
    | anchor area choices visit |
    anchor := grid plotAnchorFor: cell.
    area := byPlot at: anchor ifAbsent: [nil].
    area ifNotNil: [
        adding ifTrue: [ ^ {area. self reject: #occupied} ].
        (area canManage: actor) ifFalse: [ ^ {area. self reject: #denied} ].
        ^ {area. self checkRemoval: anchor from: area} ].
    adding ifFalse: [ ^ {nil. self reject: #notMember} ].
    choices := Set new.
    visit := [:adjacent |
        byPlot at: adjacent ifPresent: [:each |
            (each canManage: actor) ifTrue: [choices add: each]]].
    self radialTo: anchor do: visit.
    self lateralTo: anchor do: visit.
    choices isEmpty ifTrue: [ ^ {nil. self reject: #disconnected} ].
    area := choices size = 1 ifTrue: [choices anyOne] ifFalse: [self areaAt: foot].
    (choices includes: area) ifFalse: [ ^ {nil. self reject: #ambiguous} ].
    ^ {area. self checkAddition: anchor to: area}
]

{ #category : 'proposals' }
BVCArchitectPlotMap >> withdraw: cell from: requestId by: player [
	| proposal anchor cells |
	proposal := self proposalAt: requestId.
	proposal ifNil: [ ^ self statusOf: requestId ].
	player = proposal applicant ifFalse: [ ^ #notApplicant ].
	anchor := grid plotAnchorFor: cell.
	cells := proposal anchors.
	(cells includes: anchor) ifFalse: [ ^ #notMember ].
	(proposal isPending or: [ cells size = 1 ])
		ifTrue: [ ^ self finish: proposal as: #withdrawn ].
	(proposal target isNil and: [ cells first = anchor ])
		ifTrue: [ ^ #beaconPresent ].
	^ self revise: proposal cells: (cells copyWithout: anchor)
]
