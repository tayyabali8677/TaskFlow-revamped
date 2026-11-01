# Defaults taken while the owner is away

Newest last.

## P0-T16..T23 (importer lane)

- 2.E identity: legacy UUIDs are reused lower-cased; otherwise v5 under the
  `legacy` namespace. A `|` inside a derived-id component throws
  `ArgumentError`; the importer must catch it per record and report the record
  as invalid rather than abort.
