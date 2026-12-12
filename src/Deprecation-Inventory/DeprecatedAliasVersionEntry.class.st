"
I am a deprecated alias declared without a Pharo version, with the version found for it, where it came from and the date of the commit that declared it. My method is the method declaring the alias (a class-side initialize, a baseline's postload:package:), not a deprecated method.
"
Class {
	#name : 'DeprecatedAliasVersionEntry',
	#superclass : 'DeprecationVersionEntry',
	#instVars : [
		'alias'
	],
	#category : 'Deprecation-Inventory',
	#package : 'Deprecation-Inventory'
}

{ #category : 'instance creation' }
DeprecatedAliasVersionEntry class >> alias: aSymbol method: aMethod version: aNumber source: aSymbolSource [

	^ (self method: aMethod version: aNumber source: aSymbolSource)
		  setAlias: aSymbol;
		  yourself
]

{ #category : 'accessing' }
DeprecatedAliasVersionEntry >> alias [
	"The deprecated name, a Symbol"

	^ alias
]

{ #category : 'printing' }
DeprecatedAliasVersionEntry >> printOn: aStream [

	aStream
		print: alias;
		nextPutAll: ' in ';
		print: method;
		nextPutAll: ' -> ';
		nextPutAll: (version ifNil: [ '?' ] ifNotNil: [ 'Pharo' , version printString ]);
		nextPutAll: ' (';
		nextPutAll: source;
		nextPut: $)
]

{ #category : 'initialization' }
DeprecatedAliasVersionEntry >> setAlias: aSymbol [

	alias := aSymbol
]
