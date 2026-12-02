Class {
	#name : 'TvLibrary',
	#superclass : 'Object',
	#instVars : [
		'programs',
		'seasonIndex'
	],
	#classVars : [
		'Default'
	],
	#category : 'CAs-TvProg3-Core',
	#package : 'CAs-TvProg3',
	#tag : 'Core'
}

{ #category : 'accessing' }
TvLibrary class >> default [

	^ Default ifNil: [
			  Default := self new.
			  Default readFromDb ] 
]

{ #category : 'class initialization' }
TvLibrary class >> initialize [

	SessionManager default registerUserClassNamed: self name.
	self startUp: true
]

{ #category : 'accessing' }
TvLibrary class >> reset [

 Default :=nil
]

{ #category : 'class initialization' }
TvLibrary class >> shutDown: quitting [
	"Our system shutDown hook: stop all servers we manage"

	quitting ifTrue: [ self reset ]
]

{ #category : 'class initialization' }
TvLibrary class >> startUp: resuming [
	"Our system startUp hook: start all servers we manage.
	We do this using deferred startup actions to allow normal error handling."

	resuming ifTrue: [
			SessionManager default currentSession addDeferredStartupAction: [ 
				self reset ] ]
]

{ #category : 'adding' }
TvLibrary >> addProgram: aProgram [

	(self at: aProgram tmdbId) ifNil: [
			aProgram retrieveViewability.
			programs add: aProgram.
			aProgram saveToDb.
			self indexSeasons ]
]

{ #category : 'adding' }
TvLibrary >> addProgramImdbID: aProgramID [

	| findRes tc prog |
	tc := TmdbClient new.
	findRes := tc find_by_id_imdb: aProgramID.
	self assert: findRes size = 1.
	prog := findRes first.
	self addProgram: prog
]

{ #category : 'adding' }
TvLibrary >> addProgramTmdbID: aProgramID [

	|  prog |
	prog := TvProgram new.
prog type:#tv.
prog tmdbId: aProgramID.
prog retrieveTmdb .
prog retrieveOmdb.
	self addProgram: prog
]

{ #category : 'accessing' }
TvLibrary >> allGenres [
"alla unika genres."
	| allGenres |
	allGenres := self allPrograms collect: #genres.
	allGenres := allGenres flattened asSet asSortedCollection.
	^ allGenres
]

{ #category : 'accessing' }
TvLibrary >> allPrograms [

	^programs
]

{ #category : 'accessing' }
TvLibrary >> at: aTmdbId [

	^programs detect: [ :p | p tmdbId = aTmdbId asString] ifNone: [ nil ]
]

{ #category : 'internal' }
TvLibrary >> filterWatchProviders: anStringArray [

^	anStringArray \ self unavailable_providers
]

{ #category : 'internal' }
TvLibrary >> indexSeasons [

	seasonIndex := Dictionary new.
	programs do: [ :p | p seasons do: [ :s | 
			seasonIndex at: s tmdbId put: s ] ]
]

{ #category : 'initialization' }
TvLibrary >> initialize [

	programs := SortedCollection new.
	self indexSeasons
]

{ #category : 'testing' }
TvLibrary >> isTestEnv [ 
^ NetNameResolver localHostName = 'CAs1b'
]

{ #category : 'initialization' }
TvLibrary >> readFromDb [

	| dicts |
	dicts := TvDB default getAllPrograms.
	programs := (dicts collect: [ :dict | TvProgram new fromDict: dict ] )sorted.
	self indexSeasons
]

{ #category : 'internal' }
TvLibrary >> refreshViewability [

	programs do: [ :p | p retrieveViewability ]
]

{ #category : 'accessing' }
TvLibrary >> seasonAt: aTmdbId [

	^ seasonIndex
		 at: aTmdbId asInteger
]

{ #category : 'internal' }
TvLibrary >> unavailable_providers [

	^ #( 'Amazon Prime Video' 'Sky Showtime Amazon Channel'
	     'HBO Max Amazon Channel' 'Viaplay' )
]
