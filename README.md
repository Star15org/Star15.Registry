# Star15.Registry

**A publicly verifiable numeric identifier registry**

Star15.Registry is the foundation of the Star15 ecosystem. Each daily
edition lets you check the recorded status of a fifteen-digit identifier,
called a Star15.ID, and compare it with earlier editions.

Star15 was conceived and developed by R. Jay Carpenter.

The [Star15 numeric range](docs/NUMERIC_UNIVERSE.md) contains one
quadrillion distinct IDs, from `000000000000000` through
`999999999999999`, inclusive.

Star15.Registry is intended to serve as a global public commons.
The ten community repeater IDs each consist of one digit repeated
fifteen times. They are intended to remain public resources in
perpetuity, free from proprietary ownership and control.

The 2026 prototypes document Star15's development. The authoritative
public series begins with the release of `Star15.Registry.2027.01.01`,
scheduled for **January 1, 2027 at noon UTC** (`Z.2027.01.01.12.00.00.Z`).
We plan to publish a new edition at noon UTC every day and keep earlier
public editions available for verification.

[Find the January 1 release](https://github.com/Star15org/Star15.Registry/releases/tag/2027.01.01)
or [browse dated editions](https://github.com/Star15org/Star15.Registry/releases).

## Genesis identifiers

`Star15.000000000000000` serves as the Mothership identifier of
Star15.Registry. Its Registered and Unregistered lists constitute the
authoritative record of Star15.ID membership status for each daily epoch.

`Star15.999999999999999` represents the upper numerical boundary of the
Star15 identifier universe.

Together, these two identifiers establish the numerical endpoints of the
Star15 ecosystem and constitute the first two proposals of the public
genesis Registry.

### The six-step lifecycle

Each Star15.ID follows a six-step process toward Registered status. Under
ordinary, uninterrupted processing, each step occurs during a successive
daily Registry epoch.

| Step | Registry status |
| --- | --- |
| 1 | Proposal for Unregistered status |
| 2 | Pending Unregistered status |
| 3 | Unregistered |
| 4 | Proposal for Registered status |
| 5 | Pending Registered status |
| 6 | Registered |

The genesis edition begins with both endpoint identifiers at Step 1.
The Registered, Unregistered and Help15 membership lists are initially
empty.

Each successive daily edition provides an opportunity for independent
examination, verification and public scrutiny of the progression of
these identifiers.

### Registry-generated cryptographic keypairs

Star15.Registry intentionally publishes Registry-generated GPG public and
private keypairs. These keypairs are unprotected and available for public
examination, experimentation and use.

The publication of both components of these Registry-generated keypairs
is a deliberate architectural feature of Star15.

Because anyone can obtain and use these keypairs, they alone cannot
establish exclusive control, authenticate a publisher or provide
confidential communications.

Personal and owner-controlled private keys must remain separate from
publicly available Registry-generated keypairs.

## Obtaining and verifying Star15.Registry

Daily Star15.Registry editions are available through the
[Star15org GitHub repository](https://github.com/Star15org/Star15.Registry).

Each daily edition has an authoritative SHA-256 Epoch Hash derived from
its complete Registry inventory.

Star15 publishes this Epoch Hash through additional communication channels
to facilitate independent verification, historical continuity and public
scrutiny.

The initial independent announcement channel is
[@Star15org on X](https://x.com/Star15org). Additional publication channels
may be introduced as the Star15 ecosystem evolves.

### The two verification hashes

Each daily Star15.Registry edition provides two complementary SHA-256
verification hashes.

**Epoch Hash** — The authoritative hash of the complete Registry inventory,
representing the contents and directory structure of the daily edition.

**Archive Hash** — The hash of the downloadable archive, enabling
verification that the downloaded file is identical to the published archive.

Different archive formats may produce different Archive Hashes while
preserving the same authoritative Epoch Hash.

Participants are encouraged to independently calculate and compare both hashes.

### Downloading a daily Registry edition

Each daily Star15.Registry edition is distributed through
[GitHub Releases](https://github.com/Star15org/Star15.Registry/releases)
with three accompanying files.

The [genesis edition](https://github.com/Star15org/Star15.Registry/releases/tag/2027.01.01)
consists of the following downloadable files.

| Filename | Purpose |
| --- | --- |
| `Star15.Registry.2027.01.01.tar.gz` | Complete Registry edition, including empty directories |
| `Star15.Registry.2027.01.01.inventory.tsv` | Complete inventory of directories, files and individual file hashes |
| `SHA256SUMS` | Archive Hash and Epoch Hash for verification |

Download all three files into a dedicated directory. Preserve the original
downloads and verify the Archive Hash before extracting the Registry.

Participants are encouraged to retain historical editions for future
examination, comparison and independent verification.

## Independent verification

Anyone with access to the published Star15.Registry files and appropriate
computing resources can independently verify a daily Registry edition.

Verification requires no Star15.ID, registration, sponsorship, payment or
permission from the Mothership.

Star15 provides publicly available Bash verification scripts to facilitate
independent examination of Registry editions.

Participants are encouraged to examine the verification scripts and
develop their own independent verification methods.

### Hardware and software independence

The initial Star15.Registry verification procedures were developed and
tested using Raspberry Pi 5 single-board computers, Raspberry Pi OS and Bash.

These technologies were selected for their accessibility, affordability,
transparency and widespread availability.

Star15 welcomes independent verification implementations using other
hardware platforms, operating systems and programming languages.

Independent implementations should reproduce the same Epoch Hash and
Archive Hash when examining identical Registry contents and downloadable
archives.

### Check the first edition

Reader 2.8.2 checks the archive before extraction and rebuilds
`Star15.Inventory.v1` in a temporary directory. It uses an isolated
GnuPG home.

1. Find the dated release through a source you already recognize. Compare
   the **Epoch Hash** in the GitHub release notes with the post for the same
   date from [@Star15org on X](https://x.com/Star15org). If the references
   conflict, stop and keep both observations. Copy the **Epoch Hash** from
   X and the **Archive Hash** from the GitHub release notes.
2. Leave the Registry archive unopened. Get the reader code from a
   GitHub source archive for the same release tag. Review the four scripts
   or confirm `READER.sha256` against a digest obtained independently before
   running any code. A checksum downloaded beside a file only checks
   agreement with that copy of the checksum.
3. On a Raspberry Pi with Bash, GNU coreutils, findutils, tar, gzip,
   GnuPG, awk, sed, grep, diff and cmp, open a terminal in the reader
   directory containing `READER.sha256`. Run the block below and paste
   the absolute download directory and two 64-character lowercase hashes
   at the prompts.

```bash
(
  set -euo pipefail
  sha256sum --strict --check READER.sha256
  read -r -p 'Download directory > ' folder
  read -r -p 'Epoch Hash from the X announcement > ' epoch
  read -r -p 'Archive Hash from the GitHub release notes > ' archive
  [[ $epoch =~ ^[0-9a-f]{64}$ && $archive =~ ^[0-9a-f]{64}$ ]] ||
    { echo 'Check both hashes.'; exit 1; }
  name=Star15.Registry.2027.01.01
  printf '%s  %s\n' "$archive" "$name.tar.gz" "$epoch" "$name.inventory.tsv" |
    cmp - "$folder/SHA256SUMS" || { echo 'Checksum references differ.'; exit 1; }
  bash tools/user/verify-genesis.sh "$folder/$name.tar.gz" "$archive" \
    "$folder/$name.inventory.tsv" "$epoch"
)
```

### Expected results

Successful verification of the genesis Star15.Registry edition confirms
the following conditions.

| Verification | Expected result |
| --- | --- |
| Archive Hash | Matches the published Archive Hash |
| Epoch Hash | Matches the independently published Epoch Hash |
| Registry inventory | Reproduced exactly |
| `Star15.000000000000000` | Step 1 proposal verified |
| `Star15.999999999999999` | Step 1 proposal verified |
| Registered list | Empty |
| Unregistered list | Empty |
| Help15 membership list | Empty |
| Files | 31 |
| Directories, including root | 12 |

Successful verification establishes consistency between the downloaded
Registry edition, its published verification hashes and the expected
genesis structure.

Publisher identity and the actual time of publication require separate
examination of the available publication evidence.

## Reporting discrepancies

Star15 welcomes independent examination, constructive criticism and the
identification of discrepancies in any published Star15.Registry edition.

Participants are encouraged to preserve evidence of discrepancies and
report their findings through [Star15.Registry GitHub Issues](https://github.com/Star15org/Star15.Registry/issues).

Public scrutiny contributes to the integrity, transparency and continuing
development of the Star15 ecosystem.

Participants may report discrepancies without possessing a Star15.ID or
obtaining permission from the Mothership.

### Reporting procedures

Participants who identify a discrepancy are encouraged to preserve the
original downloaded files and include the following information in their
report.

| Information | Description |
| --- | --- |
| Registry edition | `Star15.Registry.YYYY.MM.DD` |
| Observation time | Date and time in UTC |
| Publication source | URL of the relevant publication |
| Affected material | Star15.ID, filename or verification hash |
| Expected result | What the participant expected |
| Observed result | What the participant encountered |
| Reproduction steps | Instructions enabling independent examination |

Anyone can read public reports. Reports should exclude personal
information, passwords, passphrases, credentials and privately controlled
cryptographic keys.

Participants are encouraged to retain their original evidence for
subsequent examination. If you cannot submit a report, keep the evidence
and check the release page for updates.
