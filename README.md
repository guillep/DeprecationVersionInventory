# DeprecationVersionInventory

Find out **in which Pharo version each deprecation was introduced**, for the deprecations that do not say so.

[PHEP-0004](https://github.com/pharo-project/pheps/blob/main/phep-0004.md) asks every deprecation to state the Pharo version that introduced it, because that version decides two things:

- how long the deprecated API must keep working: **4 versions** for kernel packages, **2 versions** for the rest, counting the version that deprecates it;
- when automatic rewriting of callers may start: only in the **last version** of that compatibility period.

A deprecation without a version cannot follow either rule. Pharo images hold hundreds of them:

```smalltalk
self deprecated: 'Use #newMessage instead'
	transformWith: '`@rcv oldMessage' -> '`@rcv newMessage'.
```

This tool lists them and finds the missing version, so it can be added:

```smalltalk
self deprecated: 'Use #newMessage instead'
	on: '1/1/2026'
	in: #Pharo14
	transformWith: '`@rcv oldMessage' -> '`@rcv newMessage'.
```

## How the version is found

For every method that sends a deprecation message to `self` without a readable `in:` version:

1. **Package.** A method in a `DeprecatedN` package (`Deprecated14`, `Deprecated13-Kernel`) was deprecated in Pharo N.
2. **History.** Otherwise, the git history of the method (through Iceberg, in the method's own repository) gives the oldest commit sending `deprecated:`. The version is the first Pharo release whose `vN.0.0` tag includes that commit (the commit is its own merge base with the tag). A commit that no release includes yet belongs to the version under development. Unlike commit dates, this follows long-lived branches: a commit written before a release but merged after it belongs to the next version.
3. **Unknown.** Methods with no repository or no such commit are reported apart, for a human to decide.

Only the packages of the inventoried repository are listed: PHEP-0004 governs the Pharo repository, not the projects loaded beside it (Spec, Roassal, Microdown...).

## Usage

```smalltalk
inventory := DeprecationVersionInventory repository:
	(IceRepository registeredRepositoryIncludingPackage: Deprecation package).

inventory entries.
"an Array(Object>>#deepCopy -> Pharo14 (history) ...)"

(inventory entries groupedBy: [ :each | each source ]).
"#package, #history and #unknown"
```

Each `DeprecationVersionEntry` answers its `method`, its `version` (a major version number, or `nil`) and its `source`.

## Adding the versions in bulk

`DeprecationVersionTransformation` is a refactoring that adds the version found to every deprecation of the inventory, in one go:

```smalltalk
transformation := DeprecationVersionTransformation entries: inventory entries.

transformation generateChanges.   "preview, without touching the code"
transformation execute.           "apply every change"
```

Each deprecation send becomes a `deprecated:on:in:` send, keeping its explanation and its `transformWith:` and `when:` arguments:

```smalltalk
"before"
self deprecated: 'Use #newMessage instead' transformWith: rule.
"after"
self deprecated: 'Use #newMessage instead' on: '2025-03-07' in: #Pharo14 transformWith: rule.
```

The `on:` date is the date of the commit that deprecated the method when the history gave it, and `'unknown'` otherwise. An existing `on:` date is kept, and an unreadable `in:` version (`'someversion'`, `''`) is replaced. Entries whose version is unknown are left untouched.

## Deprecated aliases

A class keeps its former names as deprecated aliases:

```smalltalk
OCNode deprecatedAliases: { #ASTNode }.
```

PHEP-0004 applies to them as to deprecated methods, so they need the version too:

```smalltalk
OCNode deprecatedAliases: { #ASTNode } in: #Pharo14.
```

`aliasEntries` lists the aliases declared without a version, one `DeprecatedAliasVersionEntry` per name, with the method declaring it:

```smalltalk
inventory aliasEntries.
"an Array(#CodeExporter in CodeExporterV100 class>>#initialize -> Pharo14 (package) ...)"
```

The version is found as for methods: from a `DeprecatedN` package declaring the alias, or else from the oldest commit of the declaring method that names it. The history of each method is read once, since one method (a baseline's `postload:package:`) can declare hundreds of aliases. An alias that moved from another method gets the version of the move, which keeps it longer, never shorter. Aliases declared by tests are not listed.

`DeprecatedAliasVersionTransformation` adds the versions in bulk. A declaration naming aliases of different versions is split into one declaration per version; names whose version was not found stay in a declaration without version:

```smalltalk
"before"
OCNode deprecatedAliases: { #ASTNode. #RBNode }.
"after"
OCNode deprecatedAliases: { #RBNode } in: #Pharo12.
OCNode deprecatedAliases: { #ASTNode } in: #Pharo14.
```

## Performance

Reading the history walks the whole git log once per method, which takes several seconds each on the Pharo repository. Run large inventories in a background process.

## Installation

```smalltalk
Metacello new
	baseline: 'DeprecationVersionInventory';
	repository: 'github://guillep/DeprecationVersionInventory:master/src';
	load.
```

It needs a Pharo image where `Deprecation >> #deprecationMajorVersion` exists (it reads versions such as `#Pharo14` or `'pharo13'`), and Iceberg with the image's repositories registered.

## License

MIT
