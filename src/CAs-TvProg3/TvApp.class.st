Class {
	#name : 'TvApp',
	#superclass : 'SBSRootComponent',
	#category : 'CAs-TvProg3-Web',
	#package : 'CAs-TvProg3',
	#tag : 'Web'
}

{ #category : 'accessing' }
TvApp class >> contextRoot [

	^ 'tvprog3'
]

{ #category : 'accessing' }
TvApp class >> initialize [

	self register
]

{ #category : 'accessing' }
TvApp class >> register [

	| app |
	app := super register.
	"app addLibrary: SBSExamplesLibrary"
]

{ #category : 'hooks' }
TvApp >> children [

	^ #()
]

{ #category : 'hooks' }
TvApp >> initialize [

	super initialize.
]

{ #category : 'hooks' }
TvApp >> renderContentOn: html [
	"self renderNavigationbarOn: html.
	self isDisplayingIntro
		ifTrue: [ self renderIntroOn: html ]
		ifFalse: [ browser renderOn: html ]"

	html container: [
			html jumbotron: [ html heading: 'TvProgram #3x' ].
			html heading
				level: 3;
				with: [
						html text: (TvLibrary default isTestEnv
									 ifTrue: [ 'Test Env' ]
									 ifFalse: [ 'Prod Env' ]) ].
			html div: Smalltalk os.
			html div: NetNameResolver localAddressString.html horizontalRule.
			TvLibrary default allPrograms do: [ :prog | html div: prog name ] ]
]

{ #category : 'hooks' }
TvApp >> updateRoot: htmlRoot [

	super updateRoot: htmlRoot.
	htmlRoot title: 'TvProgram-3' 
]
