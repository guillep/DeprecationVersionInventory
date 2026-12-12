"
I add the Pharo version found by a DeprecationVersionInventory to every deprecated alias declared without one, rewriting deprecatedAliases: as deprecatedAliases:in:. A declaration naming aliases of different versions becomes one declaration per version; names whose version was not found stay in a declaration without version. A declaration that is not a statement cannot be split, and is left as it is when it would need to be.
"
Class {
	#name : 'DeprecatedAliasVersionTransformation',
	#superclass : 'DeprecationVersionTransformation',
	#category : 'Deprecation-Inventory',
	#package : 'Deprecation-Inventory'
}

{ #category : 'executing' }
DeprecatedAliasVersionTransformation >> buildTransformations [

	^ ((entries select: [ :each | each isFound ]) groupedBy: [ :each | each method ]) associations collect: [ :each |
		  RBAddMethodTransformation
			  model: self model
			  sourceCode: (self sourceOf: each key withVersionsOf: each value)
			  in: each key methodClass
			  withProtocol: each key protocolName ]
]

{ #category : 'rewriting' }
DeprecatedAliasVersionTransformation >> declaration: someNames of: aReceiverNode in: aVersionString [
	"OCNode deprecatedAliases: { #ASTNode. #RBNode } in: #Pharo14, where aVersionString is ' in: #Pharo14', or empty when the version was not found"

	^ String streamContents: [ :stream |
		  stream
			  nextPutAll: aReceiverNode sourceCode;
			  nextPutAll: ' deprecatedAliases: {'.
		  someNames
			  do: [ :each |
				  stream
					  space;
					  print: each ]
			  separatedBy: [ stream nextPut: $. ].
		  stream
			  nextPutAll: ' }';
			  nextPutAll: aVersionString ]
]

{ #category : 'rewriting' }
DeprecatedAliasVersionTransformation >> send: aSendNode withVersions: aDictionary names: someNames indentation: aString [
	"One declaration per version found, in increasing order, then the names whose version was not found, left in a deprecatedAliases: send of their own. A send that is not a statement (in a cascade, for example) cannot be split: it is left as it is unless it becomes a single declaration."

	| byVersion unknown declarations |
	unknown := someNames reject: [ :each | aDictionary includesKey: each ].
	byVersion := (someNames select: [ :each | aDictionary includesKey: each ]) groupedBy: [ :each | aDictionary at: each ].
	declarations := (byVersion keys asArray sort collect: [ :version |
		                 self declaration: (byVersion at: version) of: aSendNode receiver in: ' in: #Pharo' , version printString ])
		                asOrderedCollection.
	unknown ifNotEmpty: [ declarations add: (self declaration: unknown of: aSendNode receiver in: '') ].
	(declarations size > 1 and: [ aSendNode parent isSequence not ]) ifTrue: [ ^ aSendNode sourceCode ].
	^ String streamContents: [ :stream |
		  declarations do: [ :each | stream nextPutAll: each ] separatedBy: [
			  stream
				  nextPut: $.;
				  newLine;
				  nextPutAll: aString ] ]
]

{ #category : 'rewriting' }
DeprecatedAliasVersionTransformation >> sourceOf: aMethod withVersionsOf: someEntries [
	"The source of aMethod with each deprecatedAliases: send rewritten as deprecatedAliases:in:, one send per version. Sends are replaced from the last to the first so that earlier positions stay valid."

	| source versions inventory |
	source := aMethod sourceCode.
	versions := Dictionary new.
	someEntries do: [ :each | versions at: each alias put: each version ].
	inventory := DeprecationVersionInventory new.
	((inventory aliasSendsWithoutVersionIn: aMethod) asArray sort: [ :a :b | a start > b start ]) do: [ :send |
		source := source copyReplaceFrom: send start to: send stop with: (self
			           send: send
			           withVersions: versions
			           names: (inventory aliasNamesOf: send)
			           indentation: (self indentationOf: source at: send start)) ].
	^ source
]
