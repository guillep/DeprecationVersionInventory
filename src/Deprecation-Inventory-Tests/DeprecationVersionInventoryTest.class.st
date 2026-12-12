Class {
	#name : 'DeprecationVersionInventoryTest',
	#superclass : 'TestCase',
	#category : 'Deprecation-Inventory-Tests',
	#package : 'Deprecation-Inventory-Tests'
}

{ #category : 'fixtures' }
DeprecationVersionInventoryTest >> declareAliasesOfATest [
	"Tests declare aliases of their own classes. Nothing runs this method: the tests only read it."

	self class deprecatedAliases: { #DeprecationVersionInventoryTestOldName }
]

{ #category : 'tests - aliases' }
DeprecationVersionInventoryTest >> testAliasNames [

	| inventory |
	inventory := DeprecationVersionInventory new.
	self assert: (inventory aliasNamesOf: (OCParser parseExpression: 'self deprecatedAliases: #( Foo #Bar )')) equals: #( #Foo #Bar ).
	self assert: (inventory aliasNamesOf: (OCParser parseExpression: 'self deprecatedAliases: { #Foo }')) equals: #( #Foo )
]

{ #category : 'tests - aliases' }
DeprecationVersionInventoryTest >> testAliasesOfTestsAreNotInventoried [

	self deny: (DeprecationVersionInventory new declaresAliasesWithoutVersion: self class >> #declareAliasesOfATest)
]

{ #category : 'tests - aliases' }
DeprecationVersionInventoryTest >> testAliasesWithVersionAreNotInventoried [

	self deny: (DeprecationVersionInventory new declaresAliasesWithoutVersion:
		 DeprecationInventoryAliasFixture class >> #declareAliasesWithVersion)
]

{ #category : 'tests - aliases' }
DeprecationVersionInventoryTest >> testAliasesWithoutVersionAreInventoried [

	self assert: (DeprecationVersionInventory new declaresAliasesWithoutVersion:
		 DeprecationInventoryAliasFixture class >> #declareAliasesWithoutVersion)
]

{ #category : 'tests' }
DeprecationVersionInventoryTest >> testDeprecationsWithoutVersion [

	| inventory |
	inventory := DeprecationVersionInventory new.
	self assert: (inventory isDeprecatedWithoutVersion: ExampleForDeprecationTest >> #deprecatedMessageWithTransformAndNoVersion).
	self deny: (inventory isDeprecatedWithoutVersion: ExampleForDeprecationTest >> #deprecatedMessageWithTransform).
	self deny: (inventory isDeprecatedWithoutVersion: ExampleForDeprecationTest >> #deprecatedMessageWithTransformAndNoDate).
	self deny: (inventory isDeprecatedWithoutVersion: Object >> #haltOnRead).
	self assert: (inventory isDeprecatedWithoutVersion: SomeClassForCompiledMethodTests >> #deprecatedMethod2).
	self deny: (inventory isDeprecatedWithoutVersion: CompiledMethod >> #isDeprecated)
]

{ #category : 'tests' }
DeprecationVersionInventoryTest >> testOnlyMethodsOfTheRepository [

	| inventory |
	inventory := DeprecationVersionInventory repository: (IceRepository registeredRepositoryIncludingPackage: Deprecation package).
	self assert: (inventory isInRepository: Object >> #haltOnRead).
	self deny: (inventory isInRepository: DeprecationVersionInventory >> #entries).
	self assert: (DeprecationVersionInventory new isInRepository: DeprecationVersionInventory >> #entries)
]

{ #category : 'tests - aliases' }
DeprecationVersionInventoryTest >> testSourceDeclaresAlias [

	| inventory |
	inventory := DeprecationVersionInventory new.
	self assert: (inventory source: 'initialize self deprecatedAliases: #( Foo )' declaresAlias: #Foo).
	self deny: (inventory source: 'initialize self deprecatedAliases: { #FooBar }' declaresAlias: #Foo).
	self deny: (inventory source: 'initialize ^ Foo' declaresAlias: #Foo)
]

{ #category : 'tests' }
DeprecationVersionInventoryTest >> testVersionContaining [

	| inventory releases |
	inventory := DeprecationVersionInventory repository: (IceRepository registeredRepositoryIncludingPackage: Deprecation package).
	releases := inventory releaseCommits.
	self assert: (inventory versionContaining: (releases at: 13)) equals: 13.
	self assert: (inventory versionContaining: (releases at: 14)) equals: 14.
	self assert: (inventory versionContaining: (releases at: 12) ancestors first) equals: 12.
	self assert: (inventory versionContaining: inventory repository headCommit) equals: SystemVersion current major
]

{ #category : 'tests' }
DeprecationVersionInventoryTest >> testVersionFromDeprecatedPackage [

	| inventory |
	inventory := DeprecationVersionInventory new.
	self assert: (inventory versionFromPackageOf: Object >> #haltOnRead) equals: 14.
	self assert: (inventory versionFromPackageOf: Collection >> #asCommaString) equals: 13.
	self assert: (inventory versionFromPackageOf: Object >> #printString) isNil
]

{ #category : 'tests - aliases' }
DeprecationVersionInventoryTest >> testVersionFromDeprecatedPackageName [

	self assert: (DeprecationVersionInventory new versionFromPackageNamed: 'Deprecated14') equals: 14.
	self assert: (DeprecationVersionInventory new versionFromPackageNamed: 'Kernel') isNil
]
