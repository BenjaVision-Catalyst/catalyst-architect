"
Loads the portable Catalyst Architect core on GT and GemStone.
"
Class {
	#name : 'BaselineOfCatalystArchitect',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfCatalystArchitect',
	#package : 'BaselineOfCatalystArchitect'
}

{ #category : 'baselines' }
BaselineOfCatalystArchitect >> baseline: spec [
	<baseline>
	spec
		for: #common
		do: [ spec package: 'BVC-Architect-Core'.
			spec group: 'Core' with: #('BVC-Architect-Core').
			spec group: 'default' with: #('Core') ]
]
