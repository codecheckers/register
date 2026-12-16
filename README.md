# Register of CODECHECK certificates

See the register online at [**https://codecheck.org.uk/register/**](https://codecheck.org.uk/register/).

[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.4059767.svg)](https://doi.org/10.5281/zenodo.4059767)

## Editing the register

The main register file is a simple CSV file, `register.csv` which connects the pieces published elsewhere to create a complete metadata set for each CODECHECK.
The CSV file should not unneedingly replicate information from elsewhere, especially from the CODECHECK configuration files (i.e., `codecheck.yml`).
Here are some possible values or rules for the specific columns in the file:

- `Certificate`: the certificate number or certificate identifier in the form `YYYY-NNN` (e.g., `2020-001`), which must match the ; if we ever need to write down a range, we seperate the first and last complete ID by a "/", e.g., `2025-111/2025-222`
- `Repository`: qualified reference to the repository where the `codecheck.yml` file can be retrieved; the file must be in the project "root"; supported types and examples:
  - `github::` for referencing a GitHub repository using `org/name`, e.g., `github::codecheckers/Piccolo-2020` from codecheckers organisation; you may also append a path seperated by a pipe character `|` within a GitHub repository if the `codecheck.yml` file is not in the root, e.g., `github::reproducible-agile/reviews-2025|reports/08`
  - `osf::` for referencing an OSF project using the project identifier, e.g., `osf::ZTC7M`
  - `zenodo::` for referencing a Zenodo record using the record identifier, e.g., `zenodo::1234567`
  - `gitlab::` for referencing a GitLab repository using `org/name`, e.g., `gitlab::cdchck/community-codechecks/2022-svaRetro-svaNUMT`
- `Type`: type of the check, e.g., solicited as part of peer review in a journal or conference, or initiated from the community; possible values:
  - `community` = check initiated independently by community members and following the [CODECHECK community workflow guide](https://codecheck.org.uk/guide/community-workflow); may be qualified further with a venue
  - `journal` = check conducted as part of a peer review process with a scientific journal, including a reference to the check in the published article
  - `conference` = check conducted as part of a peer review process at a scientific conference
  - `institution` = check conducted as part of a peer review process at an institution
- `Venue`: name of the journal, conference, or institution where the check was conducted, or `codecheck` for a community check, also when the checked work is a preprint
  - the journal abbreviation uses the [ISO 4](https://en.wikipedia.org/wiki/ISO_4) standard name for the journal, using common capitalization and omitting full stops, for example `J Geogr Syst` or `GigaScience` (find the correct name via Wikipedia or the journal website)
- `Issue`: number of the issue in the register project where the CODECHECK is managed (informative mostly, not for metadata retrieval)

### People and venues

Two more files carry what the register knows about the people and venues named in `register.csv`:

- `persons.csv`, one row per person, keyed by ORCID:
  - `orcid`: the bare ORCID
  - `wikidata`: the person's Wikidata item, e.g. `Q58427486`; written by the renderer when it resolves an ORCID, so leave it alone
  - `fediverse`: optional, the person's fediverse (e.g., Mastodon) account as `@user@instance`, used to mention them when a certificate is announced ([#217](https://github.com/codecheckers/register/issues/217)); an account the person provided themselves, or one found through their own ORCID record, GitHub profile or personal homepage — always self-asserted by the person, never guessed. Codecheckers can instead put theirs in the [codechecker lists](https://github.com/codecheckers/codecheckers); `persons.csv` wins where both have one.
- `venues.csv`, one row per venue; `name` is what the `Venue` column of `register.csv` uses, `longname` and `label` are required, the other columns optional:
  - `fediverse`: the venue's fediverse account as `@user@instance`
  - `hashtags`: hashtags for announcements, `;`-separated and without `#`, e.g. `GIScience;OpenScience`
  - `organisations`: further GitHub organisations and GitLab groups that may hold the venue's checked repositories, `;`-separated and with the platform, e.g. `github::org-a;gitlab::group/subgroup`; `codecheckers` and `cdchck` are always allowed

The issue of a check carries labels that say the same as its row ([#232](https://github.com/codecheckers/register/issues/232), rule `CC-REG-008`): one type label equal to `Type`, and a label naming the venue - its `name`, or its `label` in `venues.csv` where that is not a type, e.g. `check-nl` - unless it is the only venue whose `label` is that type, such as `codecheck` for `community`. A new venue therefore also needs a GitHub label named after it.

Person and venue pages show a fediverse account as a `rel="me"` link, so the account can verify the page in return.

To update the register, edit the `register.csv` file and submit the change.
You can add preliminary information by starting the line with the comment character `#`, this row will be ignored.

A GitHub Action will apply the process outlined below for manual rendering to update the different representations of the register, including the website, in case the main register file changes.

**Note:** The GitHub action requieres a `PAT` token to be added, because the default per-action-run token is not used by the R code that renders the package.
See the docs about manual rendering below for details.

## Deposit/archive

This repository is archived on Zenodo using the [GitHub-Zenodo-Integration](https://guides.github.com/activities/citable-code/): creating a new GitHub release deposits its metadata from [`.zenodo.json`](.zenodo.json).

`.zenodo.json` is hand-maintained (title, creators, licence, community, related identifiers, ...), except for its `contributors` array: every `make render` regenerates that list from the codecheckers named in the register (see [`register#58`](https://github.com/codecheckers/register/issues/58)), so it credits everyone who has conducted a check without any manual edit. Zenodo's contributor role vocabulary has no "reviewer"/"checker" term, so every codechecker is listed with role "Other" - explained in the record's own description.

Cutting the release itself is automated ([`register#34`](https://github.com/codecheckers/register/issues/34)): [`.github/workflows/deposit.yml`](.github/workflows/deposit.yml) runs monthly and creates a new release - tag `YYYY-MM-DD`, title "CODECHECK Register Deposit" followed by the month and year, e.g. "CODECHECK Register Deposit July 2025" - whenever both hold:

- a full quarter (91 days) has passed since the last release tag, and
- `register.csv` has changed since that tag (i.e. there is at least one new or updated certificate to deposit).

`docs/` and `.zenodo.json` are already current by the time this runs, since `render.yml` renders on every push to `register.csv`; the deposit workflow only tags and releases `master` as it stands. It can also be triggered manually (`workflow_dispatch`) to check the current state without waiting for the schedule, or a release can still be created by hand at any time following the same naming scheme.

After a deposit (automated or manual), check the resulting Zenodo record: confirm it picked up the metadata from `.zenodo.json`, including the `contributors`, and that it is listed in [the CODECHECK community](https://zenodo.org/communities/codecheck/).

## Files in this repository

- [`register.csv`](register.csv): the main file to edit to put a new certificate into the register
- [`Makefile`](Makefile): common commands for managing the register
- [`Dockerfile`](Dockerfile): Dockerfile for building and image to use in the GitHub action; needs to be build and pushed to Docker Hub
- [`docs/register.md`](register.md): Markdown table of the register with additional metadata for checks
- [`docs/register.json`](docs/register.json) and [`docs/featured.json`](docs/featured.json): JSON file with additional metadata for checks, whereas the "featured" file only contains the last ten codechecks; use for integration of CODECHECK metadata in third party services, APIs, etc.; public links: [https://codecheck.org.uk/register/register.json](https://codecheck.org.uk/register/register.json) and [https://codecheck.org.uk/register/featured.json](https://codecheck.org.uk/register/featured.json)
- [`docs/index.html`](https://codecheck.org.uk/register): HTML rendering of the extended register
- [`docs/works/<DOI>/`](https://codecheck.org.uk/register/works/): a checked paper's own landing page, keyed by its DOI, listing every certificate that checked it ([#150](https://github.com/codecheckers/register/issues/150))
- [`docs/persons/<ORCID>/`](https://codecheck.org.uk/register/persons/): a person's own landing page, listing both the works they authored and the checks they conducted ([#123](https://github.com/codecheckers/register/issues/123)); replaces the former `docs/codecheckers/` pages, whose per-page `register.json`/`register.csv` files no longer exist - only the root `register.json`/`featured.json` above are a supported API surface

The above files are human-readable and machine-readable representations based on the register and metadata from the `codecheck.yml` files.

**Important**: Do not edit any file in the `docs` directory by hand! Edit only `register.csv`.

## Manual register rendering and checking

The representations above can also be generated manually using the following command from the [`codecheck` R package](https://github.com/codecheckers/codecheck):

```bash
# R -q -e "pak::pak('codecheckers/codecheck')"

R -q -e "codecheck::register_render(); warnings()"
```

You can also check the configuration files with

```bash
R -q -e "codecheck::register_check(); warnings()"
```

and clear the cache (in case you made a recent change to an online repo) with `R -q -e "codecheck::register_clear_cache()"`.

`make render` ends with `make stray_check`, which fails if a render left temporary page inputs (`temp.md`, `index_header.html`, `html_document.yml`, ...) or a page-local `libs/` folder in `docs/`; the CI render runs the same check before it commits.

To fix problems with hitting the GitHub API rate limit on local register management, save a Personal Access Token in the environment variable `GITHUB_PAT`, see [API keys](#api-keys) below.
Alternatively, you may log into your GitHub account locally using the [GitHub CLI (`gh`)](https://cli.github.com/).

### Pandoc version

The pages in `docs/` are rendered by `rmarkdown`, which calls [pandoc](https://pandoc.org/), and **pandoc's version decides how the HTML is laid out**.
Pandoc 3 wraps raw-HTML inlines at its 72-column default where pandoc 2 kept them on a single line, and pandoc's built-in `<style>` block changes between minor versions.
Both appear in every rendered page, so rendering with a pandoc other than the one CI uses rewrites hundreds of files with whitespace-only changes - which the next CI render flips straight back.
The register CI runs in the `codecheckers/register:latest` image (see the [`Dockerfile`](Dockerfile)), which currently carries **pandoc 3.11** from its base image `rocker/verse:4.6.1`; the switch from pandoc 2 to 3 arrived with the base image bump to `rocker/verse:4.6.0` and shows up as a 658-file rendering commit.
Before it commits, the CI render restores every file whose change is whitespace only ([`test/revert_whitespace_only.sh`](test/revert_whitespace_only.sh)), so re-wrapped pages stay out of the commit; a changed `<style>` block is a real change and is committed, as with the 3.10 to 3.11 update, which rewrites every page once.

Compare your pandoc with the one in the CI image:

```bash
make pandoc_check
```

`make render` runs the same check first and prints the warning, but never stops a render you asked for; `make pandoc_check` is the strict form and exits non-zero, for use in a script.
Neither needs a version to be maintained by hand: the image is the authority and the version is read out of it, and the check also compares your local image with the registry so a stale copy cannot answer for a CI that has moved on (`docker pull codecheckers/register:latest` to refresh).
Only when the image is not available locally does the check fall back to the version recorded in [`test/pandoc_check.sh`](test/pandoc_check.sh), overridable with `make pandoc_check PANDOC_CI_VERSION=3.12`.
A difference in the patch level is reported as harmless; a major or minor difference is what changes `docs/`.

If the versions differ, either render in the CI image itself:

```bash
make image_render
```

or install a matching pandoc.
Ubuntu ships pandoc 2.9.2.1 in 22.04 LTS (jammy) and nothing newer through `apt`, so take the release straight from the pandoc project - the officially recommended route ([installing pandoc](https://pandoc.org/installing.html)):

```bash
# a .deb for the whole system, matching the version in the CI image
curl -LO https://github.com/jgm/pandoc/releases/download/3.11/pandoc-3.11-1-amd64.deb
sudo dpkg -i pandoc-3.11-1-amd64.deb
```

Without root, or to keep the distribution package in place, unpack the tarball into your home directory and point `rmarkdown` at it with `RSTUDIO_PANDOC` (which takes precedence over the `pandoc` on `PATH`):

```bash
curl -L https://github.com/jgm/pandoc/releases/download/3.11/pandoc-3.11-linux-amd64.tar.gz \
  | tar xvz --strip-components 1 -C "$HOME/.local"
echo 'RSTUDIO_PANDOC=~/.local/bin' >> ~/.Renviron
```

Both install the current CI version rather than the newest release: the goal is to match CI, not to be up to date.
Quarto's bundled pandoc (`/opt/quarto/bin/tools/`) is *not* a substitute unless its version happens to match - 3.6.3 wraps like 3.10 but writes a different `<style>` block.

## API keys

Rendering the register queries a number of external APIs.
None of them is required to render, but without them you will hit rate limits, and entries can end up missing metadata.

| Variable | Used for | How to get it |
| --- | --- | --- |
| `GITHUB_PAT` | Reading `codecheck.yml` files and issues from GitHub. Most register entries are GitHub repositories, so without a token you hit the rate limit quickly. | [Your PAT page](https://github.com/settings/tokens), no scopes needed for public repositories |
| `OPENALEX_API_KEY` | Looking up the OpenAlex ID and the abstract of each checked paper. Without a key all requests share a small anonymous daily quota that a full render exhausts, after which certificates render without their OpenAlex ID. A free key raises the quota tenfold. | [OpenAlex](https://openalex.org/), see the [API documentation](https://help.openalex.org/api) |
| `ORCID_TOKEN` | Validating codechecker and author ORCIDs in `codecheck::register_check()`, not needed for rendering. | `rorcid::orcid_auth()`, see the [rorcid documentation](https://docs.ropensci.org/rorcid/) |

Zenodo, OSF, CrossRef and ResearchEquals are queried anonymously and need no configuration.

Two further credentials are not used for rendering, but for the targets that *write* somewhere, and they live only in `.env`:

| Variable | Used for | How to get it |
| --- | --- | --- |
| `ZENODO_TOKEN` | `make zenodo_curate CERT_ID=... APPLY=1`, correcting a published certificate record against the [CODECHECK community curation policy](https://zenodo.org/communities/codecheck/curation-policy). The audit (`make zenodo_check`) is read-only and needs no token. | [Zenodo applications](https://zenodo.org/account/settings/applications/), scopes `deposit:write` and `deposit:actions` |
| `WIKIBASE_USER`, `WIKIBASE_TOKEN` | Pushing the register into <https://codecheck.wikibase.cloud>, the CODECHECK Wikibase instance ([register#50](https://github.com/codecheckers/register/issues/50)), and `make wikibase APPLY=1`, rewriting its generated pages. Reading that instance and its SPARQL endpoint is anonymous, so the dry run `make wikibase` needs no credentials. | A bot password from [`Special:BotPasswords`](https://codecheck.wikibase.cloud/wiki/Special:BotPasswords) on the instance |

A bot password is shown as a login name of the form `<account>@<bot name>` plus a 32-character password; put those into `WIKIBASE_USER` and `WIKIBASE_TOKEN` respectively.
`Special:BotPasswords` also offers a legacy form for clients that require the login name to equal the account name — username `<account>`, password `<bot name>@<the 32-character password>` — which is not what these two variables expect.

There are two places to put these variables.

**In `~/.Renviron`**, one `NAME=value` per line, which applies to every R session on your machine:

```
GITHUB_PAT=ghp_...
OPENALEX_API_KEY=...
```

**Important**: R reads only the *first* `.Renviron` it finds, checking this directory before your home directory.
So if you create a `.Renviron` next to this README, it hides `~/.Renviron` completely and every variable you need must be in the local file.
Keeping all of them in one file avoids this trap.

**In a `.env` file** next to this README, which the `Makefile` passes on to the R processes it starts.
This file is git-ignored, and unlike a local `.Renviron` it does not hide `~/.Renviron`, so it combines with the variables set there.
Copy [`.env.example`](.env.example) to `.env` and fill in the values.

Single values can also be passed per invocation:

```bash
make render OPENALEX_API_KEY=...
```

To see which keys the render targets will pick up, without printing their values:

```bash
make env
```

## Local preview with nginx

After rendering the register, you can preview the generated website locally using an nginx Docker container:

```bash
make serve
```

This will start an nginx server on port 80 serving the contents of the `docs/` directory. You can then view the register at [http://localhost](http://localhost).

With a VPN connected, Docker's bridge network may be routed into the VPN tunnel, and the page does not answer. `make serve` warns about this; run `make serve SERVE_NETWORK=host` then, which puts nginx on the host's network (Linux only).

To stop the server:

```bash
make serve-stop
```

**Note**: The nginx container runs in detached mode (background). If port 80 is already in use on your system, you'll need to either stop the service using that port or modify the port mapping in the Makefile.

To render the register manually in a local **Docker container**, you must mount a local `.Renviron` file with the `GITHUB_PAT` variable to not hit the GitHub API rate limit, and any other [API keys](#api-keys) you want to use.
Example (see also `Makefile`):

```bash
docker run --rm -it --user rstudio -v $PWD:/register:rw -v $HOME/.Renviron:/home/rstudio/.Renviron:ro codecheckers/register:latest
```

## Editing of codecheck.yml files

Copilot promts:

- "Update the codecheck metadata file with paper information (title, authors, ORCIDs) based on https://api.openalex.org/w4411152705 and codechecker information, including the ORCID via the profile link, and the summary and check time from https://doi.org/10.17605/OSF.IO/956a8"

## License

The data in this repository is dedicated to the public domain under [CC0 1.0 Universal](https://creativecommons.org/publicdomain/zero/1.0/) (CC0). Copies of the register obtained before 2026-11-27 were published under the [Open Data Commons Attribution License](https://opendatacommons.org/licenses/by/summary/) (ODC-BY), see [register#225](https://github.com/codecheckers/register/issues/225).

Credit is still welcome: please cite the register's [Zenodo deposit](https://doi.org/10.5281/zenodo.4059767) when you reuse the data.

The code and documentation in this repository is published under the [MIT License](https://choosealicense.com/licenses/mit/).

See file [`LICENSE`](LICENSE) for details.

The [licensing page](https://codecheck.org.uk/register/licensing/) of the register website lists the sources of the information shown there, such as Crossref and OpenAlex, and their terms.

------

[About CODECHECK](https://codecheck.org.uk/)
