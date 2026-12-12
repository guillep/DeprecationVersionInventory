"
I find the Pharo version in which each deprecation of a repository was introduced, for deprecations that do not state it (PHEP-0004 asks them to).

A method in a DeprecatedN package (Deprecated14, Deprecated13-Kernel) was deprecated in Pharo N. Otherwise I look in the git history of the method for the oldest commit sending #deprecated:, and answer the first Pharo version whose release tag (v12.0.0) includes that commit, or the version under development when no release does yet.

	(DeprecationVersionInventory repository: (IceRepository registeredRepositoryIncludingPackage: Deprecation package)) entries
"
Class {
	#name : 'DeprecationVersionInventory',
	#superclass : 'Object',
	#instVars : [
		'repository',
		'histories'
	],
	#category : 'Deprecation-Inventory',
	#package : 'Deprecation-Inventory'
}

{ #category : 'instance creation' }
DeprecationVersionInventory class >> repository: anIceRepository [

	^ self new setRepository: anIceRepository
]

{ #category : 'aliases' }
DeprecationVersionInventory >> aliasEntries [
	"One entry per deprecated alias of the repository declared without a Pharo version (deprecatedAliases: rather than deprecatedAliases:in:)."

	^ self methodsDeclaringAliasesWithoutVersion flatCollect: [ :method |
		  ((self aliasSendsWithoutVersionIn: method) flatCollect: [ :each | self aliasNamesOf: each ]) asSet asArray sort collect: [
			  :alias | self entryForAlias: alias in: method ] ]
]

{ #category : 'aliases' }
DeprecationVersionInventory >> aliasNamesOf: aSendNode [
	"The names a deprecatedAliases: send declares, given as a literal array (#( #Foo )) or a brace array ({ #Foo })"

	| argument |
	argument := aSendNode arguments first.
	argument isLiteralNode ifTrue: [ ^ argument value asArray collect: [ :each | each asSymbol ] ].
	^ argument statements asArray collect: [ :each | each value asSymbol ]
]

{ #category : 'aliases' }
DeprecationVersionInventory >> aliasSendsWithoutVersionIn: aMethod [

	^ aMethod ast sendNodes select: [ :each | each selector = #deprecatedAliases: ]
]

{ #category : 'testing' }
DeprecationVersionInventory >> declaresAliasesWithoutVersion: aMethod [
	"Whether aMethod declares deprecated aliases without a version. Tests declare aliases of their own classes, which are not deprecations of the repository."

	^ aMethod methodClass isTestCase not and: [ (self aliasSendsWithoutVersionIn: aMethod) isNotEmpty ]
]

{ #category : 'versions' }
DeprecationVersionInventory >> deprecationCommitOf: aMethod [
	"The oldest commit sending #deprecated: in aMethod, nil when the method is in no repository or its history has none."

	^ self oldestCommitOf: aMethod suchThat: [ :source | source includesSubstring: 'deprecated:' ]
]

{ #category : 'versions' }
DeprecationVersionInventory >> deprecationDateOf: aMethod [

	^ (self deprecationCommitOf: aMethod) ifNotNil: [ :commit | commit datetime ]
]

{ #category : 'inventory' }
DeprecationVersionInventory >> deprecationSelectors [

	^ #( #deprecated: #deprecated:transformWith: #deprecated:transformWith:when: #deprecated:in: #deprecated:in:transformWith:
	     #deprecated:in:transformWith:when: #deprecated:on:in: #deprecated:on:in:transformWith: #deprecated:on:in:transformWith:when: )
]

{ #category : 'inventory' }
DeprecationVersionInventory >> entries [
	"One entry per deprecated method of the image that does not state its Pharo version."

	^ self methodsWithoutVersion collect: [ :each | self entryFor: each ]
]

{ #category : 'versions' }
DeprecationVersionInventory >> entryFor: aMethod [

	(self versionFromPackageOf: aMethod) ifNotNil: [ :version |
		^ DeprecationVersionEntry method: aMethod version: version source: #package ].
	(self deprecationCommitOf: aMethod) ifNotNil: [ :commit |
		^ (DeprecationVersionEntry method: aMethod version: (self versionContaining: commit) source: #history)
			  date: commit datetime;
			  yourself ].
	^ DeprecationVersionEntry method: aMethod version: nil source: #unknown
]

{ #category : 'aliases' }
DeprecationVersionInventory >> entryForAlias: aSymbol in: aMethod [
	"The version of an alias comes from the package declaring it, or else from the oldest commit of its declaring method that names it."

	(self versionFromPackageOf: aMethod) ifNotNil: [ :version |
		^ DeprecatedAliasVersionEntry
			  alias: aSymbol
			  method: aMethod
			  version: version
			  source: #package ].
	(self oldestCommitOf: aMethod suchThat: [ :source | self source: source declaresAlias: aSymbol ]) ifNotNil: [ :commit |
		^ (DeprecatedAliasVersionEntry
			   alias: aSymbol
			   method: aMethod
			   version: (self versionContaining: commit)
			   source: #history)
			  date: commit datetime;
			  yourself ].
	^ DeprecatedAliasVersionEntry
		  alias: aSymbol
		  method: aMethod
		  version: nil
		  source: #unknown
]

{ #category : 'versions' }
DeprecationVersionInventory >> historyOf: aMethod [
	"The versions of aMethod in the git history, newest first, read once: an alias declaration method such as a baseline's postload declares hundreds of aliases. Empty when the method is in no repository."

	histories ifNil: [ histories := Dictionary new ].
	^ histories at: aMethod name ifAbsentPut: [
		  (IceRepository registeredRepositoryIncludingPackage: aMethod package)
			  ifNil: [ #(  ) ]
			  ifNotNil: [ :methodRepository | (methodRepository logClass for: methodRepository) historyOfMethod: aMethod ] ]
]

{ #category : 'testing' }
DeprecationVersionInventory >> isDeprecatedWithoutVersion: aMethod [
	"Whether aMethod sends a deprecation message to self without a readable Pharo version."

	| sends |
	sends := aMethod ast sendNodes select: [ :each |
		         each receiver isSelfVariable and: [ self deprecationSelectors includes: each selector ] ].
	^ sends notEmpty and: [ sends anySatisfy: [ :each | (self statesVersion: each) not ] ]
]

{ #category : 'testing' }
DeprecationVersionInventory >> isInRepository: aMethod [
	"Without a repository, every method of the image is inventoried."

	repository ifNil: [ ^ true ].
	^ repository includesPackageNamed: aMethod package name
]

{ #category : 'aliases' }
DeprecationVersionInventory >> methodsDeclaringAliasesWithoutVersion [
	"The methods of the inventoried repository declaring aliases without a version."

	^ ((SystemNavigation default allSendersOf: #deprecatedAliases:)
		   collect: [ :each | each compiledMethod ]
		   thenSelect: [ :each | (self isInRepository: each) and: [ self declaresAliasesWithoutVersion: each ] ]) asArray sort: [ :a :b |
		  a name <= b name ]
]

{ #category : 'inventory' }
DeprecationVersionInventory >> methodsWithoutVersion [
	"The deprecated methods without a stated version that belong to the inventoried repository: PHEP-0004 applies to the code of that repository only, not to the projects loaded beside it."

	| methods |
	methods := Set new.
	self deprecationSelectors do: [ :each | methods addAll: (SystemNavigation default allReferencesTo: each) ].
	^ (methods
		   collect: [ :each | each compiledMethod ]
		   thenSelect: [ :each | (self isInRepository: each) and: [ self isDeprecatedWithoutVersion: each ] ]) asArray sort: [ :a :b |
		  a name <= b name ]
]

{ #category : 'versions' }
DeprecationVersionInventory >> oldestCommitOf: aMethod suchThat: aBlock [
	"The oldest commit whose version of aMethod satisfies aBlock (given its source), nil when the method is in no repository or its history has none."

	| oldest |
	oldest := (self historyOf: aMethod) reversed detect: [ :each | aBlock value: each definition sourceCode ] ifNone: [ ^ nil ].
	^ oldest commit
]

{ #category : 'versions' }
DeprecationVersionInventory >> releaseCommits [
	"Major version -> commit of its release tag (v12.0.0)."

	| matcher commits |
	matcher := '^v(\d+)\.0\.0$' asRegex.
	commits := Dictionary new.
	repository tags do: [ :each |
		(matcher matches: each name) ifTrue: [ commits at: (matcher subexpression: 2) asNumber put: each commit ] ].
	^ commits
]

{ #category : 'accessing' }
DeprecationVersionInventory >> repository [

	^ repository
]

{ #category : 'initialization' }
DeprecationVersionInventory >> setRepository: anIceRepository [

	repository := anIceRepository
]

{ #category : 'aliases' }
DeprecationVersionInventory >> source: aString declaresAlias: aSymbol [
	"Whether aString, the source of a version of a method, declares aSymbol as a deprecated alias: the method sends deprecatedAliases: and names aSymbol as a whole word (#(Foo) has no #, and #Foo must not match #FooBar)."

	^ (aString includesSubstring: 'deprecatedAliases') and: [ ('\b' , aSymbol , '\b') asRegex search: aString ]
]

{ #category : 'testing' }
DeprecationVersionInventory >> statesVersion: aSendNode [
	"A version given by an expression rather than a literal is taken as stated."

	| index argument |
	index := aSendNode keywords indexOf: #in: ifAbsent: [ ^ false ].
	argument := aSendNode arguments at: index.
	argument isLiteralNode ifFalse: [ ^ true ].
	^ (Deprecation new
		   version: argument value;
		   deprecationMajorVersion) notNil
]

{ #category : 'versions' }
DeprecationVersionInventory >> versionContaining: aCommit [
	"The first major version whose release tag includes aCommit, or the version under development when no release does yet. A commit is included in a release when it is its own merge base with the release commit: this follows branches and backports, unlike dates."

	| released |
	released := self releaseCommits associations select: [ :each |
		            (aCommit commonAncestorWithCommit: each value) ifNil: [ false ] ifNotNil: [ :base | base id = aCommit id ] ].
	released ifEmpty: [ ^ SystemVersion current major ].
	^ (released detectMin: [ :each | each key ]) key
]

{ #category : 'versions' }
DeprecationVersionInventory >> versionFromHistoryOf: aMethod [
	"The first Pharo version released with the commit that deprecated aMethod, nil when its history does not say."

	^ (self deprecationCommitOf: aMethod) ifNotNil: [ :commit | self versionContaining: commit ]
]

{ #category : 'versions' }
DeprecationVersionInventory >> versionFromPackageNamed: aString [
	"N for a DeprecatedN package, nil otherwise."

	| matcher |
	matcher := '^Deprecated(\d+)' asRegex.
	(matcher search: aString) ifFalse: [ ^ nil ].
	^ (matcher subexpression: 2) asNumber
]

{ #category : 'versions' }
DeprecationVersionInventory >> versionFromPackageOf: aMethod [
	"Pharo N for a method of a DeprecatedN package, nil otherwise."

	^ self versionFromPackageNamed: aMethod package name
]
