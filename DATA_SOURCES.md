# Sources and provenance

## OpenFootball snapshot

Football Empire 0.6.0 ships `data/world.json` from [OpenFootball contributors, football.json revision 2545208](https://github.com/openfootball/football.json/tree/254520874b77d916d77ce64888e7889963b4efc6), dated 15 December 2026. The [CC0 1.0 dedication](https://github.com/openfootball/football.json/blob/254520874b77d916d77ce64888e7889963b4efc6/LICENSE.md) permits reuse, modification and redistribution without mandatory attribution. Club names identify teams. No official endorsement or rights to team marks are implied.

- **Active database** — 176 clubs and 3,296 fixtures across nine leagues. The 2026/27 sources cover the English Premier League and Championship, Bundesliga, La Liga, Ligue 1, Serie A, Eredivisie and Primeira Liga. Brazil uses the 2026 calendar year for Série A. The importer sorts fixtures by reported round and retains dates including postponements. It discards active-season scores so each career produces its own outcomes. The schedules cover double round-robin play only. They exclude promotion playoffs and cups.
- **Historical database** — 17,120 reported scores from 30 competitions across 21 countries, including partial seasons between 2023/24 and 2025/26 and calendar-year 2025. The source lists 2,937 additional matches without a usable score. The importer also excluded 85 results dated outside the 2025/26 League One season. Some competitions include postseason games. Coverage varies, so totals cannot establish all-time records or official standings. The dataset contains 608 normalized club IDs including 432 archive-only IDs. Name variants across feeds can still affect identity.
- **Match events** — the detailed 2025/26 England, Germany and Austria top-flight feeds supply 881 match records, 50 distinct venue labels and 2,562 goal events with 751 distinct scorer name strings. Names can repeat or vary and do not establish unique player identities. These match feeds provide **zero official squad registrations**. All playable athletes, abilities, valuations and contracts are generated or user-created.
- **Verification** — the importer checks structural consistency with this single source. It does not independently verify results or schedule changes with federations. Each entry under `sources` gives the upstream URL, file digest, season, verification status, license, snapshot date and row counts. The update date is the upstream revision date.

## Historical player directory

[OpenFootball players](https://github.com/openfootball/players/tree/125d20f7cc06cac7e758b40df535a7695632680a), 17 June 2024, [CC0 1.0](https://github.com/openfootball/players/blob/125d20f7cc06cac7e758b40df535a7695632680a/LICENSE.md). Run `python3 tools/import_players.py /path/to/players` with a clean checkout of that revision. The sorted directory stores name, source country grouping, position, birth date, search key, name/date digest and source line. The country maps to the pinned source URL. Metadata applies to the entire snapshot.

31,326 distinct normalized name and birth date combinations from 172 source groups. 970 candidate lines did not meet the parsing rules. Aliases, conflicting entries, incorrect dates and homonyms are possible. Country grouping does not verify nationality or eligibility. No current club, contract or rating is inferred.

## Reproduce and audit

Use Python 3.10+ with the standard library from the repository root.

```sh
python3 tools/import_world.py --check
python3 -B tools/test_world.py
```

The first command downloads the pinned GitHub ZIP and compares a fresh build byte for byte with the installed JSON. Pass `--archive /path/to/revision.zip` for offline use. Omit `--check` to regenerate the snapshot or supply `--output` for a separate candidate. For updates, review the upstream license, pin a new revision and date, reconcile renamed clubs through the alias map and test saved careers against membership and schedule changes before release. Increment the schema version for incompatible structures.

Version 1 uses competition keys such as `en.1` and association-prefixed club IDs. Club and active competition records point to their source keys. A historical result is identified by league, ISO date, home ID and away ID. The two remaining fields are full-time goals. Use the league's `archive.sources` and the match date to find the source season, with a July boundary for split-year seasons and January for calendar seasons. Fixtures use the same first three row fields. Match details use `date/home/away` keys. Goal entries hold the scoring side (0 home or 1 away), name, reported minute, penalty flag and own-goal flag in source order.

To analyze a copy of the result table, choose fresh destination filenames. The converter accepts CSV, SQLite, standalone six-column JSON rows and the full snapshot as input. It validates club and league references against the installed snapshot. Keep the snapshot with the extracts for provenance. Derived tables contain only results and never replace the shipped world.

```sh
python3 tools/results.py data/world.json /tmp/results.csv
python3 tools/results.py /tmp/results.csv /tmp/results.sqlite
python3 tools/results.py /tmp/results.sqlite /tmp/results.json
```

## Fictional data, simulation and assets

- The 36 fictional clubs, names, position list and seeded squad generation are in `career/career.gd`. The seed is 481516 plus the league index. The original palettes and kit patterns are in game/kits.gd. Nation names are geographic labels. Player ages, nationalities, transfer budgets, attributes and deals are game data. Club IDs follow the fixed club list. Player IDs persist through squad changes and transfers.
- In-career league results, news, awards, milestones and career records are generated from the selected save. Simulated games assign contributors using position and ability weights, a separate deterministic seed and the user's contributions. Played games use live statistics. Expected goals, match ratings and impact scores are original gameplay estimates without calibration against a professional dataset.
- Procedural character meshes, motion, ball panels, stadium, turf, club crests, squad portraits and trophies are generated by this project's GDScript. The eight audio cues are synthesized in `game/audio.gd`. Six crest exceptions are listed below.
- The four fictional sports illustrations in `art/matchday.png` were generated with OpenAI image generation for this game. They appear as in-game menu artwork. The menu references guided the layout. No reference screenshots or extracted assets are shipped.
- Barlow Condensed Bold Italic and SemiBold in `art/` are from [Google Fonts](https://github.com/google/fonts/tree/main/ofl/barlowcondensed). The SIL Open Font License and copyright notice are in `licenses/BarlowCondensed.txt`.
- The executable uses the official Godot 4.7.2 Windows x86-64 release template with Compatibility rendering. The engine license and bundled third-party notices are in `licenses/` and in the Windows ZIP.
- Screenshots and video on the downloads branch are captures of the running game on Linux. The recording uses scripted inputs and a fixed simulation step. FFmpeg encodes the silent H.264 video and is not part of the game.

## 0.6.2 additions

The runtime also uses the above OpenFootball historical results from July 2025 through June 2026 for membership of be.1, sco.1, at.1, gr.1 and tr.1. These 72 teams play generated schedules. Cup formats, qualification and results are simulation rules.

The following six SVGs are sourced from Wikimedia Commons files marked PD-textlogo. Club trademark rights remain with their respective owners. No endorsement is implied. Bayern uses the 2017 design.
- [hamburger-sv](https://commons.wikimedia.org/wiki/File:Hamburger_SV_logo.svg)
- [borussia-dortmund](https://commons.wikimedia.org/wiki/File:Borussia_Dortmund_logo.svg)
- [fc-schalke-04](https://commons.wikimedia.org/wiki/File:FC_Schalke_04_Logo.svg)
- [sv-werder-bremen](https://commons.wikimedia.org/wiki/File:SV-Werder-Bremen-Logo.svg)
- [borussia-monchengladbach](https://commons.wikimedia.org/wiki/File:Borussia_Mönchengladbach_logo.svg)
- [fc-bayern-munchen](https://commons.wikimedia.org/wiki/File:FC_Bayern_München_logo_(2017).svg)

## 0.6.3 badges

Additional Wikimedia Commons files marked PD-textlogo. Trademark rights remain with the clubs. Some represent earlier designs.
- [it.juventus-fc](https://commons.wikimedia.org/wiki/File:Juventus_FC_2017_logo.svg)
- [it.fc-internazionale-milano](https://commons.wikimedia.org/wiki/File:FC_Internazionale_Milano_2021.svg)
- [it.ac-milan](https://commons.wikimedia.org/wiki/File:Logo_of_AC_Milan.svg)
- [it.ssc-napoli](https://commons.wikimedia.org/wiki/File:SSC_Neapel.svg)
- [nl.feyenoord-rotterdam](https://commons.wikimedia.org/wiki/File:Feyenoord_logo_since_2024.svg)
- [fr.olympique-de-marseille](https://commons.wikimedia.org/wiki/File:Olympique_Marseille_logo.svg)
- [de.vfl-wolfsburg](https://commons.wikimedia.org/wiki/File:VfL_Wolfsburg_Logo.svg)
