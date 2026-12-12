"
I hold methods declaring deprecated aliases, for DeprecationVersionInventoryTest. Nothing runs them: the tests only read them.
"
Class {
	#name : 'DeprecationInventoryAliasFixture',
	#superclass : 'Object',
	#category : 'Deprecation-Inventory-Tests',
	#package : 'Deprecation-Inventory-Tests'
}

{ #category : 'fixtures' }
DeprecationInventoryAliasFixture class >> declareAliasesWithVersion [

	self deprecatedAliases: { #DeprecationInventoryAliasFixtureOldName } in: #Pharo14
]

{ #category : 'fixtures' }
DeprecationInventoryAliasFixture class >> declareAliasesWithoutVersion [

	self deprecatedAliases: { #DeprecationInventoryAliasFixtureOldName }
]
