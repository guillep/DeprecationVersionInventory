"
I test how DeprecatedAliasVersionTransformation rewrites alias declarations, on methods compiled without being installed.
"
Class {
	#name : 'DeprecatedAliasVersionTransformationTest',
	#superclass : 'TestCase',
	#category : 'Deprecation-Inventory-Tests',
	#package : 'Deprecation-Inventory-Tests'
}

{ #category : 'helpers' }
DeprecatedAliasVersionTransformationTest >> methodFrom: aString [
	"A method of Object compiled from aString, not installed"

	^ Object compiler compile: aString
]

{ #category : 'helpers' }
DeprecatedAliasVersionTransformationTest >> sourceOf: aMethod versions: someAssociations [
	"The source of aMethod rewritten with the versions given as alias -> version"

	^ DeprecatedAliasVersionTransformation new sourceOf: aMethod withVersionsOf: (someAssociations collect: [ :each |
		   DeprecatedAliasVersionEntry
			   alias: each key
			   method: aMethod
			   version: each value
			   source: #history ])
]

{ #category : 'tests' }
DeprecatedAliasVersionTransformationTest >> testAddsTheVersion [

	| method |
	method := self methodFrom: 'initialize
	OCNode deprecatedAliases: #( #ASTNode )'.
	self assert: (self sourceOf: method versions: { (#ASTNode -> 14) }) equals: 'initialize
	OCNode deprecatedAliases: { #ASTNode } in: #Pharo14'
]

{ #category : 'tests' }
DeprecatedAliasVersionTransformationTest >> testKeepsNamesWithoutVersionApart [

	| method |
	method := self methodFrom: 'initialize
	OCNode deprecatedAliases: { #ASTNode. #RBNode }'.
	self assert: (self sourceOf: method versions: { (#ASTNode -> 14) }) equals: 'initialize
	OCNode deprecatedAliases: { #ASTNode } in: #Pharo14.
	OCNode deprecatedAliases: { #RBNode }'
]

{ #category : 'tests' }
DeprecatedAliasVersionTransformationTest >> testLeavesDeclarationsWithVersion [

	| method |
	method := self methodFrom: 'initialize
	OCNode deprecatedAliases: { #ASTNode } in: #Pharo13'.
	self assert: (self sourceOf: method versions: { (#ASTNode -> 14) }) equals: method sourceCode
]

{ #category : 'tests' }
DeprecatedAliasVersionTransformationTest >> testSplitsADeclarationByVersion [

	| method |
	method := self methodFrom: 'initialize
	OCNode deprecatedAliases: { #ASTNode. #RBNode }.
	^ self'.
	self
		assert: (self sourceOf: method versions: {
			 (#ASTNode -> 14).
			 (#RBNode -> 12) })
		equals: 'initialize
	OCNode deprecatedAliases: { #RBNode } in: #Pharo12.
	OCNode deprecatedAliases: { #ASTNode } in: #Pharo14.
	^ self'
]
