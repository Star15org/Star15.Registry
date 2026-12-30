# Star15 Numeric Universe v1

This specification defines a Star15.ID and a reproducible initial
identifier pair. It needs no Registry download, network, clock or keys.

## Identifier

An ID consists of exactly 15 ASCII digits (bytes 0x30 through 0x39).
Keep every leading zero. Reject signs, whitespace, separators, Unicode
lookalikes and any other length. The display prefix `Star15.` is outside
the ID. Do not trim, normalize or pad input to make it valid.

There are ten choices at each of fifteen positions, giving exactly
10^15 = 1,000,000,000,000,000 distinct IDs. The first is
`000000000000000` and the last is `999999999999999`. Sorting these
fixed-width strings by ascending byte value gives numeric order.

## Initial identifier pair

1. Hash the 15 ID bytes with SHA-256. Include no prefix, period, space,
   byte order mark, NUL or line ending in the hash input.
2. Render the 32 digest bytes in order as 64 lowercase hexadecimal digits.
3. Join the unchanged ID, one ASCII period (0x2e) and the digest. The pair
   is 80 bytes. In a line-oriented listing, append one LF (0x0a) after
   each pair. That separator belongs only to the listing.

### Examples

```text
000000000000000.14bdcd6fd64180af5e7791df91b6af8e9a3e7bc844997eb8c29252706df97ca5
000000000000008.95fa968dfe267aa3e2c675894349a917bbf7ae28fbf5999f3d1881bc1021dfef
121212121210000.6520eab5e89770692467c4fe39f64ac9b76eb3974fb26381a52240e2c589bcee
999999999999999.bd8de9eb0a19ec800f09ee15733f8b9d31ffdb41dd93f93b2c1373033a11b6ad
```

## Relationship to the Registry

An initial proposal link contains only the 15 ID bytes. Its companion
filename ends in the digest above. The first pending link uses the
80-byte pair. These are different records. The pair does not replace
the proposal link or create an extra file in an edition.

A valid ID exists mathematically regardless of Registry activity. Only
the dated Registry lists establish Unregistered or Registered membership
for an epoch. Generating a pair conveys no ownership, priority, citizenship
or authority over any other ID, including extensions ending in 0000.

A checksum of this document identifies its exact bytes. It neither
commits to an enumerated dataset nor authenticates a publisher. A dated
edition has its own inventory and archive checksums.
