# Sources and provenance

## Great matches

`data/classics.json` holds 52 real matches: line-ups of the minute in which they begin, numbers, scores, scorers before that minute and dismissals. `tools/classics/matches.txt` is the readable source, and the texts in it were written for this game. They contain no quotations. 86 of the 104 line-ups were compared by `tools/classics/build.py` with the sources, the others by eye.

- World Cups: [Fjelstul World Cup Database](https://www.github.com/jfjelstul/worldcup), © 2023 Joshua C. Fjelstul, Ph.D., [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/legalcode). Used: who was on the pitch, shirt numbers, goals, dismissals and stadiums of 26 matches, shortened and put into the order of this game. The World Cup part of `data/classics.json` and `tools/classics/matches.txt` is therefore available under the same licence. Two minutes of dismissals in it are typing errors (Massing 1990, Totti 2002). The scenarios use the real ones.
- World Cups before 1970, the finals of 1960, 1967, 1988, 1992 and 2000: [RSSSF](https://www.rsssf.org/), Karel Stokkermans, John Beuker and others, who allow copying if they are named.
- Club matches and finals of continents since 2004: public match data of [ESPN](https://www.espn.com/soccer/), read once on 30 December 2026.
- Manchester United against Bayern 1999 and Liverpool against Arsenal 1989: [11v11.com](https://www.11v11.com/), Association of Football Statisticians. The minute of the penalty of 1967: [UEFA](https://www.uefa.com/uefachampionsleague/history/season=1966/).

Not from these sources: ratings, positions, the red card of Abidal in 2009, some shirt numbers (1960, 1967, 1989, 1999 and the European Championship finals of 1988, 1992 and 2000), colours of shirts and how people look. They are estimates from general knowledge. No photograph was used.

Formats and places of Tournament Mode follow the real competitions as far as the leagues and countries of the game allow. All results in it are simulated or played.

## OpenFootball snapshot

Football Empire 0.6.0 ships `data/world.json` from [OpenFootball contributors, football.json revision 2545208](https://github.com/openfootball/football.json/tree/254520874b77d916d77ce64888e7889963b4efc6), dated 15 December 2026. The [CC0 1.0 dedication](https://github.com/openfootball/football.json/blob/254520874b77d916d77ce64888e7889963b4efc6/LICENSE.md) permits reuse, modification and redistribution without mandatory attribution. Club names identify teams. No official endorsement or rights to team marks are implied.

- **Active database** — 176 clubs and 3,296 fixtures across nine leagues. The 2026/27 sources cover the English Premier League and Championship, Bundesliga, La Liga, Ligue 1, Serie A, Eredivisie and Primeira Liga. Brazil uses the 2026 calendar year for Série A. The importer sorts fixtures by reported round and retains dates including postponements. It discards active-season scores so each career produces its own outcomes. The schedules cover double round-robin play only. They exclude promotion playoffs and cups.
- **Historical database** — 17,120 reported scores from 30 competitions across 21 countries, including partial seasons between 2023/24 and 2025/26 and calendar-year 2025. The source lists 2,937 additional matches without a usable score. The importer also excluded 85 results dated outside the 2025/26 League One season. Some competitions include postseason games. Coverage varies, so totals cannot establish all-time records or official standings. The dataset contains 608 normalized club IDs including 432 archive-only IDs. Name variants across feeds can still affect identity.
- **Match events** — the detailed 2025/26 England, Germany and Austria top-flight feeds supply 881 match records, 50 distinct venue labels and 2,562 goal events with 751 distinct scorer name strings. Names can repeat or vary and do not establish unique player identities. These match feeds provide **zero official squad registrations**. See the 0.6.4 overlay below for imported player identities. Abilities, valuations and contracts are simulated.
- **Verification** — the importer checks structural consistency with this single source. It does not independently verify results or schedule changes with federations. Each entry under `sources` gives the upstream URL, file digest, season, verification status, license, snapshot date and row counts. The update date is the upstream revision date.

## Awards and their winners

`data/awards.json` lists 142 awards, their rules in a few words and 1,211 real winners. `tools/import_awards.py` writes it. Awards and winners in a career are results of the simulation and are marked in the roll of honour.

Long lists come from the [RSSSF archive](https://www.rsssf.org/misc.html), read on 25 December 2026. RSSSF allows copying in whole or part if the author is acknowledged. Thanks to José Luis Pierrend (England, Germany, Brazil, South America, Africa, Asia, Argentina with Osvaldo José Gorgazzi, Italy with Roberto Di Maggio), Roberto Di Maggio, Rob Moore and Karel Stokkermans (Ballon d'Or), Erik Garin (France), Emilio Pla Diaz (Spain), Roberto Di Maggio, Allard Doesburg and Karel Stokkermans (Netherlands), Razvan Toma (Belgium), Alan Brown (Scotland), Gerhard Öhlinger (Austria), Rui Manuel Conceição Silva (Portugal), Arturo Israel Guerra (Mexico), Emmanuel Castro Serna and Masanori Nakanishi (Japan), Sorin Arotaritei (Golden Shoe) and Marcelo Leme de Arruda (Golden Foot). Names are written the way the players are known.

Newer awards and the last seasons stand in `LATER` in the importer. They were written from general knowledge. For the season 2025–26 and most awards of 2026 they were checked against reports found on 25 December 2026, among them [UEFA on the Ballon d'Or 2026](https://www.uefa.com/news-media/news/02aa-21ec75ddadcd-43023dfa1670-1000--alexia-putellas-and-harry-kane-win-2026-ballon-d-ortm-awards/), [the PFA Awards 2026](https://www.thepfa.com/news/2026/8/25/pfa-awards-2026-premier-league-winners), [the Premier League](https://www.premierleague.com/en/news/4662427/fernandes-wins-ea-sports-player-of-the-season-award), [Real Madrid on the Pichichi](https://www.realmadrid.com/pt-PT/noticias/futebol/primeira-equipa/atualidade/mbappe-gana-el-trofeo-pichichi-2025-26-23-05-2026), [FC Barcelona on the Zarra Trophy](https://www.fcbarcelona.com/en/news/4509422/lamine-yamal-and-ferran-torres-win-zarra-trophy), [the Bundesliga on the top scorer](https://www.bundesliga.com/en/bundesliga/news/harry-kane-top-scorer-2025-26-third-time-bayern-munich-37407), [the Trophées UNFP](https://ligue1.com/en/articles/l1_article_5085-trophees-unfp-who-were-ligue-1-mc-donald-s-big-winners), [the Prix Marc-Vivien Foé](https://www.ligue1.com/en/articles/l1_article_5075-lens-sangare-wins-the-prix-marc-vivien-foe), [the Eredivisie Awards](https://eredivisie.nl/nieuws/alle-winnaars-van-de-eredivisie-awards-2025-26/), [the Gran Galà del Calcio](https://www.inter.it/en/news/inter-prizes-gran-gala-del-calcio-2026), [FIFA on The Best 2025](https://inside.fifa.com/en/news/aitana-bonmati-ousmane-dembele-top-honours-the-best-football-awards-2025), [the AFC](https://www.the-afc.com/en/about_afc/afc_annual_awards.html/news/afc-player-of-the-year-2025-salem-al-dawsari), [CAF](https://www.cafonline.com/news/everything-you-need-to-know-about-the-caf-awards-2025/), [the J.League](https://www.jleague.jp/awards/2025/awardswinners.html), [El Gráfico on the king of the Americas](https://www.elgrafico.com.ar/articulo/1053/96390/giorgian-de-arrascaeta-supero-a-messi-y-se-corono-como-el-nuevo-rey-de-america) and [Hearts on the Scottish awards](https://www.heartsfc.co.uk/blogs/news/del-and-claudio-win-sfwa-prizes). Some winners are also confirmed by [Wikidata](https://www.wikidata.org/) (CC0). Older entries in `LATER` have not all been checked against a source.

All trophies in the game are original designs. They do not copy the real ones. No logos of awards or organisers are included. Six photographs of award ceremonies supplied by the project owner guided poses, cuts of suits and the photo wall.

## Moments and hall of fame

`data/moments.json`, `data/week.json` and `data/farewell.json` were written for this game. The speech belongs to the created player, nobody else is quoted. Marks of team mates in drills are simulated from their attributes and are not facts about real players. The hall of fame is computed from `data/awards.json` with weights of this game and contains no other source.

## Suits

`art/athlete/suit*.res` are made by `tools/athlete/suit.py`. Jacket body, sleeves, trousers, cuffs and buttons start from `male_elegantsuit01`, the shoes from `shoes04`, both from the MakeHuman system assets named below, released as CC0 1.0 in September 2020 as stated in their headers. Lapels, collars, shirts, ties, handkerchief, waistcoat and the double-breasted front are original. Recoloured versions by other authors in the same folders were not used.

## Records of leagues and the Champions League

`data/records.json` lists the record scorer and the player with the most matches of 13 leagues, assists in England, the best season of a scorer in England, Spain, Italy and the Champions League, and the record scorer of the Champions League. The facts were read on 25 December 2026 from the English Wikipedia pages of the leagues, *Premier League records and statistics*, *List of La Liga top scorers*, *Serie A records and statistics*, *List of UEFA Champions League top scorers* and *European Cup and UEFA Champions League records and statistics*, text under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). Only marks found there were taken. The eight Ballons d'Or of Lionel Messi are general knowledge. Winners in a career are results of the simulation.

Marks for goalkeepers were read on 26 December 2026. England: Petr Čech with 202 clean sheets ([Guinness World Records](https://www.guinnessworldrecords.com/world-records/87445-most-clean-sheets-in-the-premier-league-by-a-football-soccer-goalkeeper)) and 24 in 2004–05 ([Premier League](https://premierleague.com/hall-of-fame/inductees/petr-cech)). Spain: Andoni Zubizarreta with 233 ([Sportskeeda](https://sportskeeda.com/slideshow/football-10-la-liga-records-here-stay), StatMuse counts 232) and Francisco Liaño with 26 in 1993–94 ([FC Barcelona](https://www.fcbarcelona.com/en/news/3494621/liga-clean-sheet-record-matched)). Germany: Manuel Neuer with 226, as of September 2024, and 21 in 2015–16 ([Bundesliga](https://www.bundesliga.com/en/bundesliga/news/manuel-neuer-bayern-munich-record-breaking-career-in-numbers-25882)). Champions League: Manuel Neuer with 62 ([IFFHS](https://iffhs.com/posts/4325)). Sources differ by a few matches, and Neuer's marks may have grown since. Other leagues have none in the game.

## Record scorers of national teams

`data/national_records.json` holds the record scorer of 225 national teams with goals and caps. The facts come from the Wikipedia page [List of top international men's association football goal scorers by country](https://en.wikipedia.org/wiki/List_of_top_international_men%27s_association_football_goal_scorers_by_country), text under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/), read on 25 December 2026. `tools/import_national_records.py` reads a saved copy of the page and keeps country, names, goals and caps. The order of the world ranking at the start of a career, the hosts and the three-letter codes in `career/nations.gd` were written from general knowledge. All results of internationals in a career are simulated or played.

## Historical player directory

[OpenFootball players](https://github.com/openfootball/players/tree/125d20f7cc06cac7e758b40df535a7695632680a), 17 June 2024, [CC0 1.0](https://github.com/openfootball/players/blob/125d20f7cc06cac7e758b40df535a7695632680a/LICENSE.md). Run `python3 tools/import_players.py /path/to/players` with a clean checkout of that revision. The sorted directory stores name, source country grouping, position, birth date and search key. The name/date digest and the source line of every row are in `data/players_origin.json`, in the same order; that file stays in the repository and is not part of the download. The country maps to the pinned source URL. Metadata applies to the entire snapshot.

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
- Motion, ball panels, stadium, turf, generated crests and trophies come from this project's GDScript. Footballers are covered under 0.9.0 below. Four short audio cues are synthesized in `game/audio.gd`, see 0.17.0 for the recordings. Six crest exceptions are listed below.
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

## 0.6.4 squad sources

[Wikidata structured data](https://www.wikidata.org/wiki/Wikidata:Licensing) is CC0. The importer reads entity JSON from Special:EntityData. Wikipedia links helped discover candidate IDs. No article prose, photos or third-party ratings are included. Football-data.org returned HTTP 403 on the unauthenticated team request and API-Football required a key. Club sites were not used as redistribution sources.

The curated overlay uses Real Madrid (12), Barcelona (13), Dortmund (10) and Anderlecht (2). Each row stores the source URL, entity revision, modification time, P54 claim, date of birth, citizenship IDs, position and foot IDs, plus reported team spells. A single source can contain errors. These are dated membership statements, not official league registration lists. The snapshot date is 31 December 2025. The 270 history rows include club and representative sides, overlapping spells and incomplete dates. A missing end date does not confirm continuing membership. Appearance and goal qualifiers may have later dates or no date and are excluded from career totals. A zero month or day means unknown precision.

To rebuild, place each entity in a directory as QID.json. For the recorded revision use the row's revision with https://www.wikidata.org/wiki/Special:EntityData/QID.json?revision=REVISION . Run `python3 tools/registrations.py DIRECTORY` from the root. Supply a separate JSON mapping of entity IDs to lineup indexes with --plan. Extend CLUBS and country mappings for new sources. Review membership overlaps, loans and dates before adding a player. Slot 9 is reserved for the career pro. The importer requires one supported P54 membership starting by the cutoff, rejects unknown end values and skips deprecated claims. Country labels use first reported citizenship with football nation adjustments for England and Guinea. The only mapped preferred foot is explicit left-footedness. Other feet are procedural. Reported shirt numbers require a club qualifier. A conflicting number for Rodrygo is omitted. Secondary team labels and source revisions are in tools/team_labels.json.

Game estimates use 72 plus up to six years since the earliest recorded start with this club, four points for an assigned starter, minus one per year under 21 or over 31. Clamp to 62–86. Potential adds one per year under 27 up to 92. Role offsets and seeded variation produce individual skills. No performance calibration or likeness is implied.

National sides use simulated roster eligibility and procedural replacements. National colours are original approximations. The game includes no federation crests.

Version 0.6.7 reuses the project’s procedural athletes, stadium, ball and audio for penalties. No external assets or roster changes.

Version 0.6.8 uses in-game results and simulated contributions for club cup records. No new external data or assets.

Version 0.6.9 uses existing club identifiers and artwork. Contract figures and eligibility are simulated.

## 0.7.0 private build

The existing OpenFootball snapshot supplies club and competition names. Austria 2 and England League Two use 2025–26 archive participants. Argentina, Japan, Colombia, China, Mexico, Morocco, Algeria and Egypt use participants in archived 2025 matches. These are mixed-season snapshots with generated fixtures and simplified formats.

12 existing SVG marks match active clubs. The private atlas contains 381 additional sourced badges and 49 original monograms. data/club_art.json lists each additional match and source URL from ESPN team imagery, TheSportsDB or luukhopman/football-logos revision 2a3978f0b4730645c205d855a4bda54c161183e9. Some colours derive from source palettes. Shirt designs are fictional. Source availability does not grant a club or league license. All marks belong to their respective owners.

0.7.1 uses original procedural patterns and broadcast graphics with the existing club artwork. No additional third-party assets.

0.7.2 generates alternative club strips in GDScript with existing badges and no new external media.

## 0.7.3 private

Forty national flags rasterized from [flag-icons 7.3.2](https://github.com/lipis/flag-icons/tree/v7.3.2/flags/4x3) with librsvg. Copyright 2013 Panayiotis Lipiridis. MIT license in licenses/flag-icons.txt. Tournament graphics and shirt designs are original.

0.7.4 draws U18 players from simulated squads, fills missing roles procedurally and reuses the national flags and original kits.

0.7.5 generates club U18 teammates and rivals from existing name pools and season and club seeds. Fixtures mirror senior pairings. Results, merit thresholds and offers are game simulations.

0.7.6 ground names in world/grounds.gd are manually curated common stadium names supplemented by existing world.json historical match ground fields. Sponsor names may be historical. Unmapped clubs use generated names. All geometry, academy grounds, fixture formats and crowds are original simulations.

0.7.7 extends the manually curated home-ground directory to 442 active clubs using common or historical club associations. It is not an official fixture or stadium dataset. Buildings, crowd mosaics, attendance and capacity are original procedural approximations. Prospect abilities, coaching roles, scouting interest, trial performance targets and contract terms are simulated.

0.7.8 youth recruitment, roster departures and subsequent senior careers are fictional simulation outcomes. No new external data or assets.

0.7.9 unattached players are existing simulated reserves or generated from internal names and ratings. Fees and signings are fictional.

0.7.10 scouting views use existing simulated ratings and potential. No new external data.

0.7.11 coach targets use in-game performances and original reward rules.

0.8.0 uses original simulation rules for negotiation, loans, reputation and international experience. No new external assets.

0.8.1 uses original simulated wage adjustments, performance awards and loan rules.

0.8.2 uses original message text and simulated contract rules.

0.8.3 uses original eligibility thresholds and simulated financial terms for loan purchases.

0.8.4 uses existing live match events and original role targets.

## 0.9.0 footballers and menu art

| Files | Source | Licence |
|---|---|---|
| `art/athlete/*.res`, body, face, brow and eye shapes, hair until 0.31.0 | [MakeHuman base mesh, morph targets and rig weights](https://github.com/makehumancommunity/makehuman/tree/a8bc2d54ff0ac92e78ff71431b1023eda42bf482/makehuman/data) and the [MakeHuman system assets](https://github.com/makehumancommunity/mh2_asset_repository_cco/tree/333eea9e8244482ff22b4b0a8944696a4a12be4e), reshaped, re-rigged and reduced by `tools/athlete/` | CC0 1.0 |
| `art/athlete/*` skin and hair textures | The same system assets, regraded and repainted by `tools/athlete/skins.py` | CC0 1.0 |
| Kits, boots, gloves, numerals, sponsors, patterns, crests | Original, produced by `tools/athlete/`, `tools/bake_letters.py` and `tools/bake_textures.py` | Project |
| Crowd atlas, `art/backdrop*.webp`, `art/menu_practice.webp` | Rendered from this game by `tools/bake_crowd.gd` and `tools/bake_menu.gd`, graded by `tools/grade_menu.py` | Project |
| `art/leaves.png` | Original, drawn by `tools/bake_leaves.py` | Project |

Only assets whose own header states CC0 were used. The MakeHuman program code is AGPL and is not part of the game or its tools. Community recolours under other licences were left out. CC0 needs no attribution. It is recorded here for provenance.

Sponsors and kit makers' marks are drawn in code. `ui/flag.gd` uses the flag-icons files where they exist and simple drawings for other countries. The sponsors and makers are fictional. Five commercial game screenshots supplied by the project owner guided framing, lighting and menu hierarchy. None of their files, logos or layouts are included.

## 0.10.0 squads and looks

- `data/squads.json` comes from [FIFA World Cup 2026 Dataset](https://github.com/mominullptr/FIFA-World-Cup-2026-Dataset), CC0-1.0, downloaded in December 2026. Names, birth dates, nations, clubs, heights and caps are copied. `worth` is an estimate by `tools/import_squads.py`. Values that are not round are treated as invented and dropped.
- Club squads, strong foot and detailed positions come from [transfermarkt-datasets](https://github.com/dcaribou/transfermarkt-datasets), CC0-1.0, `players.csv` as of July 2026. `tools/market_clubs.json` pairs its club names with the clubs in the game. At most 24 players a club are kept, plus cup squad members and described players.
- Shirt numbers in `tools/shirt_numbers.json` are facts read from club squad lists on English Wikipedia and from Wikidata (CC0) in December 2026 by `tools/import_numbers.py`. No text was copied.
- `tools/looks.txt` was written by hand from general knowledge. No photograph, scan, video or other likeness data was used. Looks are resemblances made from the same options as the creator.
- `hair_cards.webp`, `head_ink.png` and `arm_ink.png` are drawn by `tools/athlete/build.py` and `ink.py`. Tattoo designs are original and do not copy a real person's tattoo.
- Screenshots of EA Sports FC supplied by the user were used as a quality reference for skin and hair only. No asset, texture or design was copied.

## 0.11.0 kits and sponsors

- `tools/club_colours.txt` was written by hand from general knowledge. `tools/article_kits.json` holds shirt, shorts and sock colour values from the kit boxes of club articles on English Wikipedia, read in December 2026. Only the colour values are kept. Clubs without either use the colours of their badge.
- All sponsors and kit makers are invented. Logos are drawn by `tools/bake_sponsors.py` with these fonts, which are not shipped as fonts: Montserrat, Orbitron, Righteous, Pacifico, Playfair Display, Audiowide, Comfortaa, Michroma, Abril Fatface, Kanit, Quicksand, Space Grotesk, Racing Sans One and Unbounded (SIL OFL 1.1) and Syncopate (Apache 2.0), from the @fontsource packages.
- Photographs of real shirts supplied by the user and news about 2026-27 kits were used as inspiration for collars, print colours and types of design. No design, logo or artwork was copied.
- Starting play styles in `game/styles.gd` were assigned by hand from general knowledge of how clubs and national teams tend to play. They are a game setting, not data.

## 0.13.0 player ratings

- FC 27 overall and attributes: ea.com/games/ea-sports-fc/ratings, all 17,849 men, read page by page on 23 December 2026. The numbers are by EA SPORTS.
- Potential, and ratings of 706 men who are no longer in the game: `data/players.csv` in github.com/ismailoksuz/EAFC26-DataHub, a copy of the Kaggle set rovnez/fc-26-fifa-26-player-data dated 19 September 2025. The numbers originate from EA SPORTS FC 26. The repository states no licence.
- eFootball overalls of ordinary cards in Brazil, Argentina, Colombia, Japan, Turkey, Portugal, the Netherlands, Scotland, Mexico and Greece: pesdb.net, read on 23 December 2026. The numbers are by Konami. They are converted with a straight line through the men who are in both games.
- None of the source files is included, only the derived `data/ratings.json`. Its last number per row names the source.
- The usual overall per age in the creator is the middle half of the outfield players of each age in FC 27.

## 0.14.0 transfers

- Clubs of players and 3,698 added men (name, birth date, nation, position, foot): the FC 27 ratings pages at ea.com named above, 23 December 2026. Heights of added men from the FC 26 table. Twelve surprising moves were checked against English Wikipedia and all were right.
- Shirt numbers: squad lists in club articles on English Wikipedia, December 2026.

## 0.15.0 movement, grounds and skies

- Movement: 20 clips from Adobe Mixamo (mixamo.com), downloaded by the project owner on 23 December 2026: goalkeeper dive, catches, throw, idle, directing and placing the ball, pass, kick, penalty kick, headers, receive, knee, slide tackles, spin and jogs. Mixamo allows use inside games and does not allow passing on the clips as files. The repository holds joint tables made for this game's skeleton, not the clips.
- Walk, sprint, run and idle: Universal Animation Library by Quaternius (quaternius.com), CC0, glTF copy at github.com/J-Ponzo/gltf-universal-animation-library.
- ambientCG.com, CC0: Grass004, Grass005, Concrete034, Concrete044D.
- Poly Haven (polyhaven.com), CC0: brown_mud_dry, corrugated_iron_02 and the pure skies kloofendal_48d_partly_cloudy, kloofendal_overcast, overcast_soil, belfast_sunset and kloppenheim_02.

## 0.16.0 movement

- The Soccer Game Pack (52 clips), Dancing and Hip Hop Dancing from Adobe Mixamo (mixamo.com), downloaded by the project owner on 23 December 2026. Used: throw in, scissor kick, strike forward jog, trip, standing up, offensive idle, jogs to the side, back and diagonally, and the goalkeeper's sidestep, dive, body block, scoop, pass, drop kick and miss. Only joint tables for this game's skeleton are in the repository.
- The knee slide and all personal running styles are original.

## 0.17.0 sound, voices and rivalries

Crowd and ball, cut and mixed by `tools/bake_sound.py`:

- Stadium ambience Benfica - Vitória de Setubal, recorded by Carlos Felgueiras, public domain mark: archive.org/details/aporee_22905_26605. Hum, swell and the roar at a goal.
- The Stadium of Light, Sunderland, matchday, recorded by grassiman, public domain mark: archive.org/details/aporee_38280_43777. Singing and applause.
- SSE Library CROWDS and SPORTS, USC Cinema and Sunset Editorial collections, CC0: archive.org/details/SSE_Library_CROWDS and SSE_Library_SPORTS. Football cheers, oohs, applause and a rubber ball that became the kicks.
- Whistles and the net are synthesised in the same script.

Voices of 0.17.0, replaced in 0.18.0:

- Kokoro-82M by hexgrad, Apache 2.0, in the ONNX version of onnx-community on huggingface.co. The lead is a blend of its voices bm_george and bm_fable, the second voice of bm_lewis and am_michael. No real commentator was imitated or used as a reference. The model is not part of the game, only recordings made with it.
- espeak-ng turned spelling into sounds on the development machine. It is not part of the game either.
- The script, the list of common surnames, nicknames and the pronunciation of about 170 famous names were written for this game.
- `data/rivals.json` was written by hand from general knowledge of football rivalries. The heat from 1 to 3 is a game setting. Head to head results before a career come from data/world.json.

## 0.18.0 voices

- ZONOS3-Mini by Zyphra, Apache 2.0, with the preset voices Rupert and Cillian that come with it: talk, names, clubs and grounds.
- Chatterbox Turbo by Resemble AI, MIT: shouting. It follows the synthetic samples in `tools/voice/refs`.
- VoxCPM2 by OpenBMB, Apache 2.0: made the two excited samples from the calm synthetic ones, and the laughs.
- All three ran on the development machine with llama.cpp (MIT). Checks used Whisper base.en through faster-whisper (MIT) wav2vec2-lv-60-espeak-cv-ft by Meta (Apache 2.0) and YAMNet by Google (Apache 2.0). No model is part of the game, only recordings made with them.
- Rupert, Cormac and everything they say about themselves are invented. No real commentator was imitated or used as a reference. The script was written for this game.

## 0.19.0 set pieces

- The run-up of set-piece takers is the first part of the Mixamo clip "Soccer Penalty Kick" that the kick already used. Only its joint table is stored.
- 38 new recordings of the commentators (26 lines and five conversations), made with ZONOS3-Mini and Chatterbox Turbo as in 0.18.0. The script was written for this game.
- Who is good at set pieces follows from the ratings already in the database. Real clubs' actual takers are not recorded.

## 0.20.0 competitions and trophies

- Clubs in the first season's competitions follow from match results already in data/world.json: 2025–26 for England, Spain, Germany, Italy, France, the Netherlands, Portugal and Austria, 2024–25 for Belgium, Scotland, Greece and Turkey, and the latest results on record elsewhere. This is a calculation for the game. It is not an official access list.
- The format with 36 clubs, eight matchdays, play-offs and two legs follows the public rules of the European competitions since 2024. Shares per country, dates and prize money are game settings.
- Names of competitions belong to their organisers. Trophies, colours and stages are original. None of the real trophies was copied.
- 37 new recordings of the commentators, made as in 0.18.0.

## 0.21.0 interviews and feed

- The questions, answers and posts were written for this game. Reporter, radio station, newspapers, supporters and sponsors are invented. Posts never quote real people.
- The reporter's voice is the preset Imogen of ZONOS3-Mini (Apache 2.0), recorded as in 0.18.0. No real reporter was imitated.

## 0.22.0 pictures and articles

- All pictures are rendered from the game itself, the library in `art/photos` by `tools/bake_photos.gd`. No photographs of real people, places or events were used.
- Articles, headlines, posts and comments were written for this game. Newspapers, reporters and supporters are invented. Real people are named in stories about results of the simulation and are never quoted.

## 0.23.0 youth football

- Formats follow the public rules of the competitions as far as the calendar of a career allows. Shirts and flags of 83 more countries are simple designs in the national colours made for this game. Names of stadiums of host countries are general knowledge.
- Squads use the young players that were imported before (see 0.17.0) and invented ones. All youth results, call-ups and prizes are simulation.

## 0.37.0 defending, changes and nets

- No new pictures, sounds or recordings. The net, the board and the panel are drawn in code. The lines that announce a substitution had been recorded before.
- How a defence stands (one back line, seven to nine players between ball and goal, about 35 metres from the last defender to the first striker) was set from general knowledge of football and compared with measurements in the game.

## 0.36.0 goalkeeper career

- Five drills, nine interview questions, ten moments, training diaries, feed posts and news lines were written for this game. No real person is quoted.
- 18 new lines of commentary were spoken by the two synthetic voices of 0.18.0 with the same models and checks (`tools/voice`).
- All dives, catches and punches use recordings and poses that were in the game already. No new pictures or animations.
- Figures of real goalkeepers for diving, handling, reflexes and positioning are estimated from their overall and are not facts about them. Their marks in drills are simulated.

## 0.35.0 control and rhythm

- No new pictures, sounds or recordings. The wipe is drawn in code with the crests that were there already.

## 0.47.0 scenes, sets, acting and voices

- All scripts in `tools/story` were written for this game. Their structure (a career told in chapters, dialogue with answers, scenes around matches, challenges of the coach) follows sports games in general, as the project owner asked. No text, character, name, scene, picture or sound comes from another game. Everybody who speaks is invented. Real players appear only as silent team mates.
- Furniture, materials and the 12 panoramas are from Poly Haven (polyhaven.com), licence CC0. Which ones stands in `tools/sets/sets.py` (`PANORAMAS`, `LOOSE` and the names in each room). They were reduced, packed into one sheet and lit anew. The panoramas are suburban_football_field, orlando_stadium, cobblestone_street_night, hansaplatz, hotel_rooftop_balcony, venice_sunset, durban_north_beach, alkantstrand_breakwater, canary_wharf, suburban_garden, rooftop_night and shanghai_bund. They show real places without people who could be recognised. In the game they stand for no particular place.
- Acting: the Carnegie Mellon University Motion Capture Database (mocap.cs.cmu.edu, created with funding from NSF EIA-0196217, free for all uses), read from the copy at huggingface.co/datasets/codepawl/cmu-mocap-glb, and recordings of the Advanced Computing Center for the Arts and Design of The Ohio State University (ACCAD, CC BY 3.0, see `ACCAD-MOTION.txt`). `tools/bake_acting.py` names every recording and the seconds that are used.
- Voices: 808 takes with ZONOS3-Mini (Zyphra, Apache-2.0) and its preset voices, which belong to nobody. `VOICES` in `world/cast.gd` says who has which. Checked with speech recognition as in 0.18.0. No real voice was copied.
- Music: `tools/compose.py` computes the four pieces note by note without samples.
- Tools: Blender as a Python module (bpy, GPL, not part of the game), xatlas (MIT), Intel Open Image Denoise (Apache-2.0).

## 0.43.0 storylines and scenes

- All storylines, chapters, answers and television reports in `data/sagas.json` and `tools/voice/lines.txt` were written for this game. The people in them (Ida, Milo, the kit man, the baker, the newsreader and the expert) are invented. Real players appear only as the rival in a duel or in the race for the Golden Boot, or as holders of a record, and nobody real is quoted.
- 54 new recordings with the same synthetic voices and checks as in 0.18.0.
- The foreign papers (El Domingo Deportivo, Calcio Mattina, Le Ballon du Matin, Der Anstoß, Gol da Manhã, De Middenstip) are invented.
- The scenes use only models, textures and sounds that were already in the game. No new files from outside.
- Facts in the texts, checked on 30 December 2026: the youngest winner of the Ballon d'Or was Ronaldo at 21 in 1997 and the oldest Stanley Matthews at 41 in 1956 (Sports Illustrated), Lev Yashin is the only goalkeeper who has won it, in 1963, and Fabio Cannavaro in 2006 the last defender (topendsports.com), Pelé won the World Cup at 17 in 1958 (Guinness World Records, Fox Sports). The eight awards of Lionel Messi come from `data/awards.json`.

## 0.34.0 commentary

- 130 new lines written for this game and spoken by the two synthetic voices of 0.18.0, with the same models and checks (`tools/voice`). Rupert and Cormac are invented. No line is taken from a broadcast or another game.
- EA Sports FC is the reference for the order of things, as the project owner asked: names on the ball, one call for a chance, analysis afterwards, silence in between. This rests on general knowledge of such games.

## 0.33.0 officials and headers

- The officials are generated players in plain shirts without crest, maker or sponsor. They have no names and are no real people.
- The jump of a header, the signals with the arms, the cards and the flags are made in code. The standing nod is a clip of the Mixamo pack named under 0.15.0.
- No new pictures, sounds or recordings.

## 0.32.0 movement and hair

- Running, starting, stopping, turning, side steps, jumps, stumbles, two of the standing tackles and the relaxed way of standing come from motion capture of the Advanced Computing Center for the Arts and Design (ACCAD), The Ohio State University, Open Motion Project, sets Female1, Male1 and Male2, https://accad.osu.edu/research/motion-lab/mocap-system-and-data, licence Creative Commons Attribution 3.0 Unported. The recordings were cut, turned onto the skeleton of this game, mirrored, played at other speeds and reduced to joint tables by `tools/bake_matching.py` and `tools/bake_motion.py`. The notice is in `licenses/ACCAD-MOTION.txt` and in every download.
- More clips of the Mixamo packs named under 0.15.0 and 0.16.0 are in use: another slide tackle and trip, a poke with the foot, ball control with foot, thigh and heel, a strike on the run, two saves, two ways of blocking and a jump for a high ball. Joint tables only, as before.
- Hair, beards and their shine are original, grown and drawn by `tools/athlete/groom.py`. The hairstyles from MakeHuman and the strips of 0.10.0 are no longer part of the game.
- The marks in the grass, the sounds of a slide and of a fall are made in code.
- EA Sports FC is the reference for how play should feel, as the project owner asked. This rests on general knowledge of how such games behave. No asset, animation or design was taken from it.

## 0.38.0 appearance profiles

The additional presets in `tools/looks.txt` are original visual estimates made with the game's own meshes and creator settings. No face scans, photographs, sports game models or textures were imported. Hair, build, eye colour and facial proportions are artistic choices. The appearances have not been individually verified against current photos. Profiles cover 920 of the 9,954 squad and free player entries, including all 497 listed in the Premier League. The club lists, source IDs, biography data and ratings are unchanged.

Run `python3 -I tools/import_squads.py --looks-only` to regenerate looks against the shipped squad table. Run `python3 -I tools/import_squads.py --check-looks` to check reproducibility without writing. Names with an optional year are resolved to the shipped IDs. Five older descriptions have no corresponding registration in this dataset and remain out of the generated file.

## 0.39.0 character changes

The landmark positions, shape recipes, motion and material changes are original adjustments to the existing licensed character assets. The six player profiles are visual approximations. No photographs, scans, new third-party meshes or new player data were added.

## 0.40.0 shared player models

The surface refinement, contours, generated slider distributions and rig changes use the existing character meshes, materials and bone data. No external models, photographs, roster entries or club art were added.

## 0.41.0 player movement and surfaces

The joint placements, skin weights, shader adjustments and generated pore texture are original work for the shared player model. They use the existing limb meshes and face maps. No new player data, photos, external textures, animations or licensed assets were added.

## 0.42.0 second positions

- `data/positions.json`: the column `player_positions` of `data/players.csv` in github.com/ismailoksuz/EAFC26-DataHub, the table that 0.13.0 already used for potential. The positions originate from EA SPORTS FC 26. The repository states no licence. Players were matched by birth date and a shared word of the name: 6,149 of 8,919 outfield players in the squads, 4,300 of them with other positions. The source file is not included.
- The figures for how close two positions are, what counts in each one and how fast somebody learns were made for this game.
- The sentences of the week, the moments and the articles about positions were written for this game. The drill uses the existing equipment and animations.

## ChatGPT's 0.42.0: shared model detail

The new anatomical contours, skin weights, brow and lash anchors, hair curves, material shaders, collar insert and movement code are original project work on the existing character art. Brow coverage uses the existing head mask. Hair uses the existing packed guides. This update adds no photographs, scans, third-party meshes or new player-specific data.

## ChatGPT's 0.43.0: footwear

The four boot patterns, tape, grip sock markings, raised laces, eyelets and plate are original procedural work on the existing kit mesh. The studs, skeleton, animation clips and number atlas use the project's existing sources. The default combinations are simulated visual variety. No new external assets, manufacturer marks or player equipment data were imported.

## ChatGPT's 0.44.0: player reactions

The additional facial offsets, shading, hair ribbons, fabric response and grass marks are original procedural work using the existing head, clothing and groom assets. The preview presets and timings are artistic approximations. This release adds no likeness scans, photographs, external models or roster data.

## ChatGPT's 0.45.0: kit tailoring

The shirt shaping, articulated sleeve geometry, shin guard relief, captain's C, waistband and cuff shaders are original procedural additions to the existing rig and kit assets. Unspecified equipment choices are simulated from stable identities. This release adds no third-party assets or external player records.

## ChatGPT's 0.46.0: running form and studio ball

Running parameters, gaze timing, foot targeting and studio ball paths are original procedural additions to the existing animation library, rig and match ball. Default running styles are simulated even on registered players. No new animation captures, third-party assets or player data were imported.

## 0.49.0: ratings and calm scenes

The weights of the match rating are the game's own. They were set by hand so that average matches of all positions end between 6.2 and 7 in the game, and are not taken from a rating service. No new recordings, pictures or data were added. The scenes use the recordings of 0.44.0 with less of their movement.

## 0.51.0 skill moves

- `data/flair.json`: the columns `skill_moves`, `weak_foot` and `player_traits` of `data/players.csv` in github.com/ismailoksuz/EAFC26-DataHub, the table that 0.13.0 already used for potential (a copy of the Kaggle set rovnez/fc-26-fifa-26-player-data dated 19 September 2025). The values originate from EA SPORTS FC 26. The repository states no licence. 6,856 of 9,954 real players are matched by birth date and name with `tools/import_flair.py`; the source file is not included.
- Stars of all others are estimates: the average of the same table by position and overall, plus a fixed share of chance for each person (`career/flair.gd`).
- The favourites of twelve famous players in `career/flair.gd` are a choice for this game and not a source fact.
- The movements of the skill moves are original work, written as tables in `world/moves.gd`.
- 15 new commentary sentences: synthetic voices as before, see 0.34.0.

## 0.52.0 added time

What costs time follows published rules, the seconds for each event are estimates for this game.

- [IFAB, Law 7: the duration of the match](https://theifab.com/laws/latest/the-duration-of-the-match): time lost through substitutions, injuries, sanctions, time-wasting and celebrations is allowed for, the board shows the minimum, a half is extended for a penalty.
- [Premier League, updates for season 2024/25](https://www.premierleague.com/en/news/4079247): goals count from 30 seconds on, substitutions, injuries, penalties and red cards with their exact time, time-wasting as the referee sees it.
- [Opta Analyst, October 2025](https://theanalyst.com/articles/premier-league-ball-in-play-are-we-seeing-less-football-2025-26): an average match of 100 minutes and 35 seconds in the first seven rounds of 2025/26.
- [Garicano, Palacios-Huerta and Prendergast, Favoritism under social pressure](https://nber.org/papers/w8376): referees treat close matches differently from others.
- 19 new commentary sentences: synthetic voices as before, see 0.34.0.

## 0.53.0 computer players

Data source: StatsBomb. The [StatsBomb open data](https://github.com/statsbomb/open-data) were studied, under their [user agreement](https://github.com/statsbomb/open-data/blob/master/LICENSE.pdf), which allows research with attribution and neither passing on the data nor commercial use of them or of analysis made from them. Neither the data nor tables made from them are in the game or in this repository. The study was used to choose rules and to round numbers by hand. Anybody who wants to sell the game should replace that study or ask StatsBomb first.

- 104 matches: 40 of the Premier League 2015/16, 34 of the Bundesliga 2023/24 and 30 of the European Championship 2024. For 64 of them the positions of the players around the ball were known as well.
- Of 50,923 passes with known positions 16 percent were played with nobody within 4 metres and 8 metres of grass ahead. 59 percent of those went forward, 21 percent back. 83 percent of all passes arrived, 13 percent were high.
- With 16 metres or more ahead 44 percent carry the ball over 5 metres, 81 percent of them forward. With an opponent 2 to 4 metres in front it is 20 percent.
- 42 clearances a match by both teams, 54 percent with the head, 67 percent in front of the own box.
- Ideas, read in summaries: giving every place on the pitch a value and comparing actions by it: [Singh's expected threat, as described in mplsoccer](https://mplsoccer.readthedocs.io/en/latest/gallery/tutorials/plot_xt_improvements.html), and [Fernández, Bornn and Cervone, expected possession value](https://link.springer.com/10.1007/s10994-021-05989-6).
- What tells how sure a pass is: [Anzer and Bauer, expected passes](https://link.springer.com/article/10.1007/s10618-021-00810-3).
- Space and running with the ball: [Hudl StatsBomb, digging deeper into ball carrying](https://www.hudl.com/blog/digging-deeper-into-ball-carrying).

## 0.69.0 team of the week

- No new data. All marks come from the matches of the career.

## 0.68.0 flow

- No new data.

## 0.67.0 legends

- No new data. The four songs were written for this game.

## 0.66.0 cameras and transfers

- No new data. The picture of the crowd is stored with a little loss now, which saves 230 KB.

## 0.65.0 season book

- No new data. Everything in it comes from the matches of the career itself.

## 0.64.0 defending

- No new data. The values come from playing out matches of this game with back lines of different quality.

## 0.63.0 key moments

- No new data and no new material.

## 0.62.0 talks and milestones

- No new data and no new material. The coach has no name of a real person in these talks.

## 0.61.0 simulated matches and form

- No new data and no new material. The steps of the boost are values of this game.

## 0.60.0 wing play

- No new data. Two thirds of the actions in the last third out wide is the sum from 0.54.0, data source: StatsBomb. What crosses lead to in real matches was only used as a rough guide. The values for balls into the box come from playing out matches of this game.

## 0.59.0 hair and cloth

- No new material and no new data. All hairstyles are grown by `tools/athlete/groom.py` on the head of this game (MakeHuman, CC0, see tools/athlete/README.md). The movement of cloth and hair is made by springs with values chosen by eye.

## 0.58.0 look of players and light

- No new material and no new data. Folds, muscles, haze and flashes are made by the shaders of the game, gestures by its own code.

## 0.57.0 sun, shade and wings

- No new material and no new data. The shadow comes from the shape of the stands that the game builds itself. The direction of the sun in a ground is made up.
- The share of play out wide in real matches, two thirds in the last third, is from the sums looked at for 0.54.0. Data source: StatsBomb. Attack directions in the game are counted in the match that is being played.

## 0.56.0 look of a match

- No new material. Mowing, marks and light are made by the shaders of the game.
- Emblems and scoreboards are original drawings made by code in ui/emblem.gd and ui/scorebug.gd. No logo of a real league or tournament was used or traced. The signs stand for a country or a prize: a crown, a tulip, a thistle, a pyramid.

## 0.55.0 weather

- `data/climate.json` was made by `tools/import_climate.py` from daily values of 2014 to 2023: temperature, precipitation, wind, dew point, clouds and snow depth. Source: the NASA Langley Research Center (LaRC) POWER Project funded through the NASA Earth Science/Applied Science Program, [power.larc.nasa.gov](https://power.larc.nasa.gov/). Its data are free to use.
- The file holds ten numbers for each place and month, how often and how much, no daily value. Places are the towns of all clubs and the main ground of each country, with coordinates rounded to a tenth of a degree. The grid of the source is about 50 km wide, so mountain and coast towns are approximate. Temperatures of high places were corrected by 6.5 degrees for 1,000 metres.
- What a match gets is drawn from these numbers. It is simulation, not a record of a date.
- How snow, rain and wind change the ball and the players are estimates for this game, not measurements.
- Rain, snow, splashes, breath, puddles and both sounds are made by the game itself. The new lines of the commentators were recorded like the others, see 0.34.0.

## 0.54.0 attacks

Data source: StatsBomb, the same matches and the same terms as for 0.53.0. Only sums were looked at, nothing of it is in the game.

- With the ball in the last third 1.7 attackers and 3.4 defenders are in the box, 2.9 and 5.4 when it is deep on a wing. 37 percent of the attackers there have nobody within about 3 metres on the side of the goal.
- 67 percent of the actions in the last third are out wide, and 70 percent of the balls that come into it.
- In front of the box the nearest opponent is 3.2 metres away in the middle of all cases, in midfield 4.8.
- An attack in the last third lasts 10 seconds on average and half of them less than 4.5. It has 2.1 passes, and 22 percent end with a shot.
- From receiving the ball to passing it: 1.2 seconds in the middle of all cases, 1.0 under pressure, less than half a second for 26 percent.
