Class {
	#name : 'TvDB',
	#superclass : 'Object',
	#instVars : [
		'db',
		'writeQ',
		'writeProcess'
	],
	#classVars : [
		'Default'
	],
	#category : 'CAs-TvProg3-DB',
	#package : 'CAs-TvProg3',
	#tag : 'DB'
}

{ #category : 'accessing' }
TvDB class >> default [
^Default ifNil:[Default:= self new].
]

{ #category : 'class initialization' }
TvDB class >> initialize [

	SessionManager default registerUserClassNamed: self name.
	self startUp: true
]

{ #category : 'accessing' }
TvDB class >> reset [
Default ifNotNil:[self default close.
	Default := nil]
]

{ #category : 'class initialization' }
TvDB class >> shutDown: quitting [
	"Our system shutDown hook: stop all servers we manage"

	quitting ifTrue: [
			self default close.
			self reset ] 
]

{ #category : 'class initialization' }
TvDB class >> startUp: resuming [
	"Our system startUp hook"

	"self default ensureLibrary."

	resuming ifTrue: [ self reset ] 
]

{ #category : 'connection handling' }
TvDB >> close [

	writeQ ifNotNil: [
			writeQ flush.
			writeQ := nil ].
	db ifNotNil: [
			writeProcess ifNotNil: [
					writeProcess isTerminated ifFalse: [ writeProcess terminate ].
					writeProcess := nil ].
			db close.
			self traceCr: 'db closed'.
			db := nil ]
]

{ #category : 'schema-util' }
TvDB >> colExists: colName inTable: tableName [

	| tbl |
	tbl := self tables detect: [ :t | t name = tableName ].
	^tbl columnNames includes: colName
]

{ #category : 'connection handling' }
TvDB >> connectionString [

	| dbName |
	dbName := TvLibrary default isTestEnv 
		          ifTrue: [ 'tvprog3_test' ]
		          ifFalse: [ 'tvprog3' ].
	^ 'psql://tvprog3:hokuspokus@ux8/' , dbName
]

{ #category : 'connection handling' }
TvDB >> createConnection [

	db := P3Client new.
	db url: self connectionString.
]

{ #category : 'schema' }
TvDB >> createProgram [

(self tableExists: #program) ifTrue: [ ^ self ].
	db execute: 'create table program(
		tmdb_id INTEGER PRIMARY KEY
		, imdb_id TEXT
		, name TEXT
		, type TEXT
		, interest TEXT
		, view_status TEXT
		, watch_providers TEXT
		, tmdb_json TEXT
		, tmdb_json_seasons TEXT
		, omdb_json TEXT
	 )'
]

{ #category : 'schema' }
TvDB >> createSeason [

	(self tableExists: #season) ifTrue: [ ^ self ].
	db execute: 'create table season(
		tmdb_id INTEGER PRIMARY KEY
		, season_number INTEGER
		, program_tmdb_id INTEGER
		, tmdb_json TEXT
		, view_status TEXT
		, watch_providers TEXT
		)'
]

{ #category : 'initialization' }
TvDB >> createWriteQueue [
	
	writeQ := AtomicSharedQueue new.
	writeProcess := [
		                [ self getWrite ] repeat.
		                self traceCr: 'writeProcess died' ]
		                forkAt: 33
		                named: #dbWriter.
	
]

{ #category : 'accessing' }
TvDB >> db [

	^ db
]

{ #category : 'schema-util' }
TvDB >> ensureColumn: colName type: colType default: defValue inTable: tblName [
	"(self colExists: colName inTable: tblName) ifTrue: [ ^ self ]."

	db execute:
		'ALTER TABLE ' , tblName , ' ADD COLUMN IF NOT EXISTS ' , colName 
		, ' ' , colType , ' DEFAULT (' , defValue , ')'
]

{ #category : 'schema-util' }
TvDB >> ensureColumn: colName type: colType inTable: tblName [

	self
		ensureColumn: colName
		type: colType
		default: 'NULL' 
		inTable: tblName
]

{ #category : 'initialization' }
TvDB >> ensureLibrary [

	| fromName toName dll |self deprecated: 'no sqlite'.
	dll := 'sqlite3.dll'.
	toName := Smalltalk imageDirectory asFileReference / dll.
	toName exists ifTrue: [ ^ self ].
	fromName := Smalltalk imageDirectory asFileReference / 'pharo-local'
	            / 'iceberg' / 'pharo-rdbms' / 'Pharo-SQLite3' / 'bin'
	            / 'windows' / '64bit' / dll.
	fromName copyTo: toName
]

{ #category : 'operations' }
TvDB >> getAllPrograms [

	| res dicts |
	self open.
	res := db query: 'SELECT * FROM program'.
	dicts := res recordsAsDictionaries.
	^ dicts
]

{ #category : 'operations' }
TvDB >> getSeason: aTmdbSeasonId [

		| res dicts stmt |
	stmt := db format: 'SELECT * FROM season where tmdb_id = $1'.
	res := stmt query:{aTmdbSeasonId } .
	dicts := res recordsAsDictionaries.
	^ dicts
]

{ #category : 'operations' }
TvDB >> getSeasonsFor:aTmdbId [

	
]

{ #category : 'operations' }
TvDB >> getWrite [

	| msg |
	msg := writeQ next.
	"self traceCr: 'get, writeQ: ' , writeQ size asString."
	msg sendTo: self.
	^ Processor yield
]

{ #category : 'initialization' }
TvDB >> initialize [

	self createConnection.
	self createWriteQueue
]

{ #category : 'testing' }
TvDB >> isOpen [ 
^db isConnected
]

{ #category : 'connection handling' }
TvDB >> open [

	db ifNotNil: [ db connection isOpen ifTrue: [ ^ self ] ].
	db connect.
	self setupSchema.
	self traceCr: 'db opened'
]

{ #category : 'operations' }
TvDB >> queueWrite: aMsg [

	writeQ nextPut: aMsg.
	"self traceCr: 'add, writeQ: ' , writeQ size asString."
	Processor yield
]

{ #category : 'schema' }
TvDB >> setupProgram [

	| tblName |
	tblName := #program.
	self createProgram.
	self ensureColumn: #comment type: #TEXT inTable: tblName
	"self
		ensureColumn: #hidden
		type: #INTEGER
		default: 'FALSE'
		inTable: #posts"
]

{ #category : 'schema' }
TvDB >> setupSchema [

	self setupSystem.
	self setupProgram.
	self setupSeason.

]

{ #category : 'schema' }
TvDB >> setupSeason [

	self createSeason .
	"self ensureColumn: #tags type: #TEXT inTable: #posts.
	self
		ensureColumn: #hidden
		type: #INTEGER
		default: 'FALSE'
		inTable: #posts"
]

{ #category : 'schema' }
TvDB >> setupSystem [

	self flag: #todo.
	"self ensureColumn: #tags type: #TEXT inTable: #posts.
	self
		ensureColumn: #hidden
		type: #INTEGER
		default: 'FALSE'
		inTable: #posts"
]

{ #category : 'testing' }
TvDB >> tableExists: tableName [
| result tableNames |
result := db query: '
	SELECT tablename 
	FROM pg_tables 
	WHERE schemaname = ''public'' 
	ORDER BY tablename'.

tableNames := result data collect: #first.
	^ tableNames anySatisfy: [ :t | t  = tableName ] 
]

{ #category : 'schema-util' }
TvDB >> tables [

	| tbl |
	tbl:=db query:
		'SELECT tablename FROM pg_tables WHERE schemaname = ''public'''.
			^tbl firstColumnData
]

{ #category : 'operations' }
TvDB >> writeProgram: aProgramDict [

	| sql fields insert placeHolders values doUpdate statement |
	fields := ',' join: aProgramDict keys.
	insert := 'INSERT INTO program (' , fields , ')'.
	placeHolders := ',' join:
		                ((1 to: aProgramDict size) collect: [ :i |
			                 '$' , i asString ]).
	values := ' VALUES (' , placeHolders , ') '.
	doUpdate := ', ' join: (aProgramDict keys
			             reject: [ :fld | fld = #tmdb_id ]
			             thenCollect: [ :fld | fld , '= EXCLUDED.' , fld ]).
	sql := insert , values , ' ON CONFLICT(tmdb_id) DO UPDATE SET '
	       , doUpdate.
	statement := db prepare: sql.
	statement execute:  aProgramDict values .
	statement close
]

{ #category : 'operations' }
TvDB >> writeSeason: aSeasonDict [

	| sql fields insert placeHolders values doUpdate statement |
	fields := ',' join: aSeasonDict keys.
	insert := 'INSERT INTO season (' , fields , ')'.
	placeHolders := ',' join:
		                ((1 to: aSeasonDict size) collect: [ :i |
			                 '$' , i asString ]).
	values := ' VALUES (' , placeHolders , ') '.
	doUpdate := ', ' join: (aSeasonDict keys
			             reject: [ :fld | fld = #tmdb_id ]
			             thenCollect: [ :fld | fld , '= EXCLUDED.' , fld ]).
	sql := insert , values , ' ON CONFLICT(tmdb_id) DO UPDATE SET '
	       , doUpdate.
	statement := db prepare: sql.
	statement execute: aSeasonDict values.
	statement close
]
