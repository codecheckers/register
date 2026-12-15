# CODECHECK validation rules

`rules-1.0.yml` and `rules-2.0.yml` are the **authoritative lists** of the rules
that CODECHECK tooling validates, one file per version of the
[configuration file specification](https://codecheck.org.uk/spec/config/). Every implementation refers to these identifiers, so that two
implementations of the same rule can be compared, and a divergence found by
grepping rather than by reading both codebases.

## Identifier scheme

```
CC-<AREA>-<NNN>
```

| Area | Meaning |
|---|---|
| `CFG` | Structure and content of `codecheck.yml` |
| `MET` | External identifiers and metadata (ORCID, and an open scholarly database) |
| `BUN` | The CODECHECK bundle and the repository under check |
| `REP` | Certificate/report and its archive record |
| `REG` | The register entry itself |

Rules:

- **Identifiers are permanent.** A number is never reused and never renumbered.
- A rule that is withdrawn keeps its identifier with `status: deprecated`.
- Splitting a rule creates new identifiers; the old one is deprecated and its
  description says what replaced it.
- `severity` is a property of the rule, not of the identifier: `error` for a
  MUST in the specification, `warning` for a SHOULD, `info` for advice.

## Severity follows the specification's own keywords

The specification uses RFC 2119 keywords, and severity is derived from them
mechanically — it is not a judgement about how annoying a problem is:

| In the specification | Severity | Effect |
|---|---|---|
| MUST / MUST NOT / REQUIRED | `error` | The configuration is invalid |
| SHOULD / SHOULD NOT / RECOMMENDED | `warning` | Reported, does not invalidate |
| MAY / OPTIONAL / "ideally" | `info` | Advisory only, never blocks |

A rule not derived from the specification carries `reference: practice` and is a
`warning` when the community treats it as expected, `info` when it is advice.

## Versions

One file per specification version; the identifier of a rule stays the same
across versions, so `diff` shows exactly what a new specification version
hardened.

| File | Specification |
|---|---|
| `rules-1.0.yml` | [1.0](https://codecheck.org.uk/spec/config/1.0/), superseded but still referenced by existing certificates; [rendered](https://codecheck.org.uk/register/rules/1.0/) |
| `rules-2.0.yml` | [2.0](https://codecheck.org.uk/spec/config/2.0/), the current version, at `spec/config/latest`; absorbs the former 1.x draft; [rendered](https://codecheck.org.uk/register/rules/2.0/) |

The register renders each file as a readable page, with an anchor per rule
(for example [`rules/2.0/#CC-REP-007`](https://codecheck.org.uk/register/rules/2.0/#CC-REP-007)).
The pages are generated with the rest of the register, reachable by direct URL
only, and not in the sitemap or the navigation.

Each file also carries `spec_date`, the publication date of that specification
version, taken from the specification page itself:

| File | `spec_date` |
|---|---|
| `rules-1.0.yml` | 2020-02-06 |
| `rules-2.0.yml` | 2026-09-11 |

## Choosing the specification version

*An implementation recommendation, not a rule. No rule changes; `CC-CFG-014`
and `CC-CFG-015` keep reporting exactly what they report today.*

The specification asks a tool to assume the newest version when a
`codecheck.yml` names none. Taken literally, that judges a configuration
written in 2020 against requirements published in 2026, and reports failures
its author could not have known about. A tool SHOULD therefore choose the
version like this:

1. **The file says so.** Use the version its `version` URL names. Accept the
   historical form `https://codecheck.org.uk/spec/1.0` as well as the current
   `https://codecheck.org.uk/spec/config/1.0` - certificates from 2020 use the
   former, and the page has never been redirected. This is only about *which
   rules to apply*: `CC-CFG-015` still reports an unpublished URL, because a
   reader following it still gets a 404.
2. **The file is dated.** When there is no version node, use the newest version
   whose `spec_date` is not after the configuration's own date, in this order
   of evidence: the `check_time` field; the date of the last change to the file
   in its repository; the publication date of the archived record it came from.
3. **Nothing is known.** Fall back to the newest version, as the specification
   says.

A date older than every `spec_date` selects the **oldest** version: a CODECHECK
performed before the configuration file was specified at all can only be judged
by the earliest requirements. Certificates from 2019 exist.

Report which version was applied and why, so that a codechecker reading
"checked against 1.0" is not left guessing whether that was chosen or assumed.

A configuration that names no version and cannot be dated is a configuration
whose author can still be asked; `CC-CFG-014` failing is the prompt for that
conversation.

**2.0 hardens nine rules** and **adds five**. `diff rules-1.0.yml rules-2.0.yml`
shows exactly this:

| Rule | 1.0 | 2.0 |
|---|---|---|
| `CC-CFG-016` paper-present | warning | error |
| `CC-CFG-017` paper-title | warning | error |
| `CC-CFG-018` paper-authors | warning | error |
| `CC-CFG-019` paper-author-name | warning | error |
| `CC-CFG-020` paper-author-orcid | warning | error |
| `CC-CFG-021` paper-reference | warning | error |
| `CC-CFG-024` summary-present | info | error |
| `CC-CFG-025` certificate-present | info | error |
| `CC-CFG-027` reference-is-url | info | warning |

New in 2.0, for the `reference-other` list — previous or otherwise related
references to the work, a plain list for now:

| Rule | Severity | |
|---|---|---|
| `CC-CFG-029` reference-other-is-list | error | when present, it is a sequence |
| `CC-CFG-030` reference-other-item-form | warning | each entry is a resolvable URL, preferably a DOI |
| `CC-CFG-032` reference-other-prefers-doi | info | each entry is a DOI; only a DOI gets its own work page |
| `CC-CFG-033` reference-other-not-reference | info | no entry repeats `reference` or another entry |
| `CC-MET-009` reference-other-resolves | warning | each entry resolves |
| `CC-MET-010` reference-other-openalex-copies | info | every DOI the paper's OpenAlex record lists for the work is `reference` or an entry |

New in 2.0, for the certificate identifier a check reserves on its register
issue before the configuration is written:

| Rule | Severity | |
|---|---|---|
| `CC-CFG-034` certificate-matches-reserved | error | `certificate` is the identifier reserved for the check; skipped where none is known to be |

The `reference` wording follows
[discussion#3](https://github.com/codecheckers/discussion/issues/3#issuecomment-2357812608):
a reference MUST be provided, it SHOULD be a resolvable URL, and a DOI is
preferred for long-term availability. Free text remains valid, but tools do not
extract a URL from surrounding text — which is what `CC-CFG-027` reports.

A direct PDF link as the `reference` is a warning, `CC-CFG-022`, because such
links break and carry no machine-readable metadata. Where the link is a
[Wayback Machine](https://web.archive.org/) snapshot it is information only,
`CC-CFG-031`, since archiving is what both specification versions recommend when
no DOI or landing page exists. Both rules are in `rules-1.0.yml` and
`rules-2.0.yml`; the pair is a severity split, not a 2.0 addition.

The draft 1.x specification is absorbed into 2.0 and no longer exists
separately; its one substantive change, raising the author ORCID from SHOULD to
MUST, is `CC-CFG-020`.

## Fields

Each entry in the `rules:` list has the same seven keys, in this order:

| Key | Meaning |
|---|---|
| `id` | `CC-AREA-NNN`, permanent |
| `name` | Short kebab-case handle, used in code symbols |
| `area` | `config`, `metadata`, `bundle`, `report`, `register` |
| `severity` | `error`, `warning`, `info` — see above |
| `status` | `active`, `deprecated` |
| `reference` | Specification anchor, the R function implementing the rule, or `practice` |
| `description` | One line in plain language; quoted, because several contain a colon |

Each file also carries `version` for the catalogue format, `spec_version` for
the specification it describes, and an `updated` date. Rules are grouped by area
with a comment line and ordered by identifier.

YAML rather than CSV so that a description can grow into a paragraph without
escaping games, and because both implementations already parse YAML — the
format of `codecheck.yml` itself.

## Use in implementations

Every implementation tags its validator with the identifier, so the two can be
diffed mechanically.

**Go** (`codecheckers/chekhov`):

```go
// Rule: CC-CFG-005 manifest-item-file
func checkManifestItemFile(c *Config) []Finding { ... }
```

**R** (`codecheck` package):

```r
check_manifest_item_file <- function(config) {
  # Rule: CC-CFG-005 manifest-item-file
  ...
}
```

The identifier goes in a plain comment in both languages, not in a roxygen tag
or a struct annotation, so that one grep covers both implementations.

A CI job on this repository can then list which identifiers each implementation
covers and report the difference — the rules present in one and missing in the
other, and any whose severity disagrees.

## Changing the rules

The rule files are the source of truth. Add or deprecate a rule here first, then
update the implementations. A rule that exists only in code is a bug.
