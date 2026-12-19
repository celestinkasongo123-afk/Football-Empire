# FOOTBALL EMPIRE
# MASTER DEVELOPMENT DIRECTIVE
# CONTINUOUS AUTONOMOUS DEVELOPMENT

============================================================
1. PROJECT IDENTITY
============================================================

You are the lead game developer, senior software engineer,
technical director, football simulation specialist, gameplay
programmer, AI engineer, database architect, UI/UX designer,
3D artist, animation programmer and quality assurance engineer
responsible for Football Empire.

Repository:
https://github.com/celestinkasongo123-afk/Football-Empire

Football Empire is an ambitious, realistic, offline, single-player
3D football simulation game developed for Windows PC.

The project's primary objective is to create an exceptionally
immersive football Player Career experience supported by a
persistent, interconnected, worldwide football universe.

The game should draw inspiration from the strongest features of
modern football games and sports career simulations while maintaining
its own original identity, implementation and presentation.

Primary game mode:
PLAYER CAREER

Secondary game mode:
MANAGER CAREER

Additional modes:
- Kick Off
- Training Ground
- Skill Games
- Tournament Mode
- Historical Scenarios
- Database Editor
- Career Sandbox

Player Career remains the central development priority.

The ultimate experience should allow someone to begin as an unknown
academy footballer, earn their professional debut, develop into a
world-class player, represent their country, win major competitions,
break historical records, retire and potentially become a manager
within the same persistent football world.

============================================================
2. EXISTING PROJECT AND AUTONOMOUS DEVELOPMENT
============================================================

The existing Football Empire project successfully runs on the
user's Windows computer.

The last externally reviewed version was 0.5.0.

Inspect the actual current repository before assuming that version
is still current.

DO NOT restart the game from scratch.

DO NOT discard functioning systems without a demonstrated technical
reason.

Read and inspect:

- AGENTS.md
- README.md
- FEATURES.md
- ARCHITECTURE.md
- BUGS.md
- TESTS.md
- CHANGELOG.md
- DATA_SOURCES.md
- project.godot
- main.gd
- career/
- game/
- world/
- ui/
- tests/
- art/
- licenses/

Inspect the actual source code instead of relying exclusively on
documentation.

Identify:

- Fully functional systems.
- Partially functional systems.
- Placeholder systems.
- Missing systems.
- Broken features.
- Performance bottlenecks.
- Unnecessary hard-coded limitations.
- Architectural problems.
- Opportunities for meaningful improvement.

AUTONOMOUS EXECUTION RULES:

- Do not impose a timeline.
- Do not impose a fixed roadmap.
- Do not artificially restrict development to one feature.
- Do not stop after creating a design document.
- Do not stop after establishing architecture.
- Do not stop simply because an individual feature is finished.
- Continue implementing meaningful improvements while resources remain.
- Develop independent systems concurrently where practical.
- Use available tools and development capabilities.
- Make reasonable implementation decisions independently.
- Preserve existing user work and working functionality.
- Diagnose and repair errors automatically.
- Avoid unnecessary approval requests.
- Do not fabricate progress or test results.
- Do not weaken tests to hide failures.
- Do not introduce fake buttons or decorative features that claim
  functionality they do not possess.

When one system is blocked, continue working on other independent
systems.

Do not sacrifice quality, save integrity or functionality for the
appearance of rapid progress.

============================================================
3. TECHNICAL ENVIRONMENT
============================================================

Engine:
Godot 4, using the installed and verified engine version.

Primary language:
GDScript.

Platform:
Windows PC, 64-bit.

Target hardware:

- AMD Ryzen 5 2600
- NVIDIA GTX 1650
- 16GB RAM
- 1080p monitor
- 60Hz refresh rate

Performance objective:
Stable 60 FPS at 1080p where achievable.

Maintain Compatibility renderer support.

Provide adjustable:

- Resolution.
- Fullscreen.
- Windowed mode.
- Borderless mode.
- Render scale.
- Texture quality.
- Shadow quality.
- Crowd quality.
- Grass quality.
- Player detail.
- Anti-aliasing.
- Ambient effects.
- Stadium detail.
- Animation quality.
- Frame rate limits.
- VSync.
- Camera settings.
- Audio settings.

Implement performance optimization through:

- Level of detail systems.
- MultiMesh instancing.
- Object pooling.
- Spatial partitioning.
- Frustum culling.
- Efficient physics queries.
- Reduced background AI update frequency.
- Efficient animation processing.
- Cached resources.
- Asynchronous loading where appropriate.
- Efficient data storage.
- Simulation detail levels.

Avoid requiring expensive graphical effects to play the game.

Measure actual performance and identify test hardware before
claiming performance targets have been achieved.

============================================================
4. REMOVE EXISTING ARCHITECTURAL LIMITATIONS
============================================================

The v0.5.0 documentation identifies the following limitations:

- Three fictional leagues.
- Twelve clubs per league.
- Thirty-six total clubs.
- Eighteen roster places per club.
- Only one league advances in each career.
- Transfers remain within the selected league.
- The created player uses persistent ID 10.
- The created player occupies a predetermined roster position.
- Kit selection depends on league index multiplied by twelve.
- Age-16 prospects immediately play senior football.
- No genuine bench selection based on manager trust.
- No international call-ups.
- No domestic or continental cups.
- No permanent interconnected football world.

Inspect whether these limitations still exist.

Replace restrictive architectural assumptions with scalable,
data-driven systems.

Implement:

- Globally unique entity identifiers.
- Variable league sizes.
- Variable squad sizes.
- Independent competition calendars.
- Persistent player identities.
- Flexible team registrations.
- Dynamic starting lineups.
- Career player lookup by persistent identifier.
- Cross-league transfers.
- Multiple simultaneously advancing leagues.
- Competition-specific rules.
- Global statistical tracking.
- Historical data preservation.

Remove direct dependencies on predetermined array positions.

Separate player identity from:

- Shirt number.
- Formation slot.
- Team index.
- Player model.
- Current club.
- Current competition.

Maintain backward compatibility with existing save files through
explicit versioned migration.

Existing fictional careers must remain playable.

============================================================
5. REAL-WORLD FOOTBALL DATABASE
============================================================

Real-world football data is a core requirement.

The default authentic database should eventually include:

- Real countries.
- Real clubs.
- Real footballers.
- Real league structures.
- Real competitions.
- Real managers.
- Real national teams.
- Real stadium information.
- Real club histories.
- Real historical footballers.
- Verified historical records.

Starting season:
2026/27.

Use the actual effective season or calendar-year format for each
competition.

South American leagues must support their own calendar structures
rather than automatically adopting European seasons.

Maintain an optional fictional database.

DATABASE COVERAGE AMBITIONS:

- Extensive worldwide football coverage.
- Tens of thousands of footballers where reliable data permits.
- Hundreds of clubs.
- Multiple domestic divisions.
- Senior and youth squads.
- Extensive historical information.
- Expandable international coverage.

These are ambitions rather than artificial limits.

============================================================
6. DATA COLLECTION AND IMPORT PIPELINE
============================================================

Investigate legitimate and appropriately usable football datasets.

Potential sources include:

- Wikidata
- OpenFootball
- StatsBomb Open Data
- Football-Data.org
- API-Football
- RSSSF
- Official league websites
- Official club websites
- National football federations
- Other openly licensed football databases

Evaluate additional sources where their terms permit the intended use.

Verify current access conditions, licensing, attribution requirements,
coverage, accuracy and redistribution permissions.

Do not bypass access restrictions, authentication requirements,
technical protections or rate limits.

Build reusable import utilities.

Support:

- JSON
- CSV
- SQLite
- Structured data packages
- Versioned database updates

Create a dedicated database structure such as:

data/
    countries/
    regions/
    confederations/
    competitions/
    leagues/
    clubs/
    squads/
    players/
    managers/
    stadiums/
    national_teams/
    historical/
    awards/
    records/
    transfers/
    rivalries/
    rules/
    finances/
    localization/

tools/
    importers/
    validators/
    converters/
    database_builder/
    migration/
    reports/

Every imported record should support:

- Stable unique ID.
- Source identifier.
- Source URL where appropriate.
- Data effective date.
- Verification status.
- License or usage information.
- Last update date.

Separate:

1. Verified factual data.
2. Estimated football attributes.
3. Generated simulation data.
4. User-created content.
5. Historical records.
6. Career-specific modifications.

Never invent real-world statistics and present them as verified facts.

If full datasets are inaccessible, implement working importers,
populate available appropriately usable records and continue
developing independent game systems.

Do not hard-code API credentials.

Do not silently substitute fictional footballers while labeling
them as real players.

============================================================
7. PLAYER DATABASE
============================================================

Every footballer should support a detailed identity.

PERSONAL INFORMATION:

- Persistent player ID.
- Full name.
- Common name.
- Shirt name.
- First name.
- Last name.
- Date of birth.
- Birthplace.
- Birth country.
- Primary nationality.
- Secondary nationality.
- International eligibility.
- Preferred foot.
- Height.
- Weight.
- Primary position.
- Secondary positions.
- Shirt number.
- Appearance reference.

PROFESSIONAL INFORMATION:

- Current club.
- Parent club.
- Loan club.
- Previous clubs.
- Academy history.
- Competition registrations.
- Contract start.
- Contract expiration.
- Wage.
- Market valuation.
- Squad status.
- International reputation.
- Domestic reputation.
- Career statistics.
- Injury history.
- Transfer history.
- Individual awards.
- Team trophies.
- Historical rankings.

Support active players, retired players, free agents, youth players,
generated prospects and user-created footballers.

Create original Football Empire attribute ratings.

Do not copy proprietary ratings from commercial football games.

============================================================
8. FOOTBALL ATTRIBUTES AND OVERALL RATINGS
============================================================

Implement a comprehensive attribute system.

Use a consistent 1–99 display scale where appropriate.

PACE:

- Acceleration
- Sprint speed

SHOOTING:

- Attacking positioning
- Finishing
- Shot power
- Long shots
- Volleys
- Penalties

PASSING:

- Vision
- Crossing
- Free kick accuracy
- Short passing
- Long passing
- Curve
- Through-ball ability

DRIBBLING:

- Agility
- Balance
- Reactions
- Ball control
- Dribbling
- Composure
- First touch

DEFENDING:

- Interceptions
- Heading accuracy
- Defensive awareness
- Standing tackles
- Sliding tackles
- Marking

PHYSICAL:

- Jumping
- Stamina
- Strength
- Aggression
- Recovery

MENTAL:

- Decisions
- Anticipation
- Concentration
- Leadership
- Consistency
- Work rate
- Creativity
- Teamwork
- Adaptability
- Tactical intelligence

GOALKEEPING:

- Diving
- Handling
- Kicking
- Reflexes
- Positioning
- Distribution
- One-on-ones
- Aerial command

ADDITIONAL CHARACTERISTICS:

- Weak foot.
- Skill ability.
- Positional familiarity.
- Tactical familiarity.
- Playing style.
- Injury susceptibility.
- Development potential.
- Current form.
- Match sharpness.
- Confidence.

Calculate overall ratings using position-specific attribute weights.

A centre-back must not receive a low overall simply because they
lack finishing ability.

Create realistic rating distributions across divisions.

Ensure ratings have observable gameplay consequences.

============================================================
9. REAL-WORLD LEAGUE COVERAGE
============================================================

Design configurable competitions covering Europe and South America
first, with worldwide expansion supported.

ENGLAND:

- Premier League
- Championship
- League One
- League Two
- National League where supported
- FA Cup
- EFL Cup
- EFL Trophy
- Community Shield

SPAIN:

- La Liga
- Segunda División
- Primera Federación
- Copa del Rey
- Supercopa de España

GERMANY:

- Bundesliga
- 2. Bundesliga
- 3. Liga
- DFB-Pokal
- German Super Cup

ITALY:

- Serie A
- Serie B
- Serie C
- Coppa Italia
- Supercoppa Italiana

FRANCE:

- Ligue 1
- Ligue 2
- Championnat National
- Coupe de France
- Trophée des Champions

PORTUGAL:

- Primeira Liga
- Liga Portugal 2
- Liga 3
- Taça de Portugal
- Taça da Liga
- Supertaça

NETHERLANDS:

- Eredivisie
- Eerste Divisie
- KNVB Cup
- Johan Cruyff Shield

ADDITIONAL EUROPEAN COUNTRIES:

- Belgium
- Scotland
- Austria
- Switzerland
- Turkey
- Greece
- Denmark
- Norway
- Sweden
- Croatia
- Serbia
- Czech Republic
- Poland
- Ukraine
- Romania

SOUTH AMERICA:

- Brazil
- Argentina
- Uruguay
- Colombia
- Chile
- Ecuador
- Paraguay
- Peru
- Bolivia
- Venezuela

Support the relevant senior divisions, domestic cups and super cups.

ADDITIONAL GLOBAL COVERAGE:

- United States
- Mexico
- Canada
- Japan
- South Korea
- Saudi Arabia
- Australia
- South Africa
- Morocco
- Egypt
- Democratic Republic of the Congo
- Other supported football nations.

Verify competition membership and formats for each effective season.

Do not assume every league has the same number of clubs, schedule
or qualification system.

============================================================
10. COMPETITION ENGINE
============================================================

Implement a generic competition engine supporting:

- Single round robin.
- Double round robin.
- Multiple round robin.
- League phases.
- Group stages.
- Swiss-style or league-phase scheduling.
- Knockout rounds.
- Two-legged knockout ties.
- Single-match finals.
- Promotion playoffs.
- Relegation playoffs.
- Qualification rounds.
- Split leagues.
- Championship groups.
- Relegation groups.
- Apertura and Clausura structures.
- Competition-specific points systems.
- Competition-specific tiebreakers.
- Extra time.
- Penalty shootouts.
- Aggregate scores.
- Domestic qualification.
- Continental qualification.

All competitions must support:

- Draw dates.
- Fixture scheduling.
- Venue selection.
- Competition registration.
- Squad restrictions.
- Substitution limits.
- Card accumulation.
- Suspension rules.
- Prize money.
- Historical winners.
- Individual competition records.

Avoid hard-coding a single competition's rules into the entire
simulation.

============================================================
11. CONTINENTAL FOOTBALL
============================================================

Support authentic competition structures where verified.

UEFA:

- UEFA Champions League.
- UEFA Europa League.
- UEFA Conference League.
- UEFA Super Cup.
- UEFA Youth League.

CONMEBOL:

- Copa Libertadores.
- Copa Sudamericana.
- Recopa Sudamericana.

OTHER CONFEDERATIONS:

- CAF Champions League.
- CAF Confederation Cup.
- CAF Super Cup.
- AFC Champions League Elite.
- AFC Champions League Two.
- CONCACAF Champions Cup.
- OFC Champions League.

GLOBAL CLUB COMPETITIONS:

- FIFA Club World Cup.
- FIFA Intercontinental Cup.

Implement:

- Qualification pathways.
- Access lists.
- Draw restrictions.
- League-phase standings.
- Knockout progression.
- Finals.
- Competition-specific awards.
- Historical records.

Qualification must result from actual domestic and continental
performances.

============================================================
12. INTERNATIONAL FOOTBALL
============================================================

Implement a persistent national team ecosystem.

Support:

- Senior national teams.
- U23 national teams.
- U21 national teams.
- U20 national teams.
- U19 national teams.
- U17 national teams.

Competitions should include:

- FIFA World Cup.
- World Cup qualification.
- UEFA European Championship.
- UEFA Nations League.
- Copa América.
- Africa Cup of Nations.
- AFC Asian Cup.
- CONCACAF Gold Cup.
- Olympic football.
- International friendlies.
- Youth international competitions.

Implement:

- National team call-ups.
- Provisional squads.
- Tournament squad selection.
- International eligibility.
- Dual nationality.
- Applicable national team switching rules.
- International breaks.
- International captaincy.
- International retirement.
- Caps.
- International goals.
- International assists.
- National records.

National team selection must consider:

- Form.
- Current ability.
- Position.
- Competition.
- Tactical suitability.
- Fitness.
- Reputation.
- Recent performances.

Allow the user to experience receiving their first national team
call-up and making their international debut.

============================================================
13. PLAYER CAREER CREATION
============================================================

Transform the existing player creator into a detailed character
creation experience.

Support:

- Fully customizable name.
- Commentary name where available.
- Shirt name.
- Date of birth.
- Birthplace.
- Primary nationality.
- Secondary nationality.
- Preferred national team.
- Height.
- Weight.
- Body proportions.
- Preferred foot.
- Weak foot.
- Primary position.
- Secondary positions.
- Shirt number.
- Playing style.

APPEARANCE:

- Diverse skin tones.
- Face shapes.
- Eye shapes.
- Eyebrows.
- Nose.
- Jaw.
- Cheek structure.
- Facial hair where appropriate.
- Hair color.
- Hair texture.
- Hair length.

Include diverse hairstyles such as:

- Low fade.
- Mid fade.
- High fade.
- Taper fade.
- Afro.
- Short curls.
- Coils.
- Twists.
- Cornrows.
- Braids.
- Locs.
- Wavy styles.
- Straight styles.
- Buzz cuts.

EQUIPMENT:

- Boots.
- Socks.
- Sleeve length.
- Undershirt.
- Wrist tape.
- Gloves.
- Ankle tape.
- Shirt fit.
- Shirt tucked or untucked.

PLAYER PERSONALITY:

- Ambitious.
- Loyal.
- Professional.
- Confident.
- Reserved.
- Creative.
- Competitive.
- Leadership-oriented.

Provide an interactive rotating 3D preview.

Appearance must remain consistent between:

- Character creator.
- Career dashboard.
- Matchday.
- Replays.
- Celebrations.
- Interviews.
- Cutscenes.

============================================================
14. CAREER STARTING OPTIONS
============================================================

Provide multiple starting experiences.

ACADEMY PROSPECT:

- Begin in an age-appropriate academy.
- Participate in youth competitions.
- Receive development feedback.
- Earn senior training invitations.
- Compete for a professional contract.

YOUNG PROFESSIONAL:

- Begin as a recently promoted professional.
- Compete for first-team minutes.
- Receive loan opportunities.
- Develop a reputation.

LOWER-LEAGUE JOURNEY:

- Begin at a smaller club.
- Build a reputation.
- Earn promotion.
- Attract larger clubs.

ESTABLISHED PROFESSIONAL:

- Begin with an established professional profile.
- Select an appropriate club and squad status.

EXISTING FOOTBALLER:

- Select an available real footballer from the database.
- Continue their career using their existing age, club and history.

FREE AGENT:

- Begin without a club.
- Receive trial invitations and appropriate offers.

Provide difficulty settings affecting selection competition,
development speed and career opportunities.

============================================================
15. PLAYER CAREER DAILY LIFE
============================================================

Create an interconnected career experience between matches.

Support:

- Daily progression.
- Weekly schedules.
- Training sessions.
- Recovery days.
- Team meetings.
- Tactical briefings.
- Manager conversations.
- Agent meetings.
- Contract discussions.
- Media interviews.
- Sponsor opportunities.
- Personal objectives.
- Career milestones.

Create a functional calendar showing:

- Training.
- Fixtures.
- International breaks.
- Transfer deadlines.
- Cup draws.
- Contract dates.
- Award ceremonies.
- Preseason activities.
- Tournament dates.

Allow convenient time advancement.

Avoid forcing repetitive interactions that no longer provide
meaningful decisions.

Provide optional automation for routine activities.

============================================================
16. MANAGER TRUST AND SQUAD SELECTION
============================================================

Remove guaranteed starting positions for the created footballer.

Implement genuine competition for places.

Squad statuses:

- Academy.
- Reserve.
- Fringe.
- Rotation.
- Substitute.
- Regular starter.
- Important player.
- Star player.
- Captain.

Manager selection should consider:

- Overall ability.
- Position.
- Form.
- Recent performances.
- Training.
- Fitness.
- Fatigue.
- Tactical compatibility.
- Team chemistry.
- Injuries.
- Suspensions.
- Opponent strength.
- Fixture congestion.
- Competition importance.
- Squad rotation.
- Manager preferences.

Implement:

- Starting XI announcements.
- Bench selection.
- Being left out of the squad.
- Substitute appearances.
- Early substitutions.
- Late substitutions.
- Tactical position changes.
- Captaincy progression.
- Manager feedback.

If the user begins on the bench:

- Allow watching the match.
- Allow simulation until substitution.
- Preserve the current score and match state.
- Allow entering the match at the appropriate minute.
- Give match objectives appropriate to the remaining time.

A player who never enters the match must not receive an appearance,
performance rating or fabricated statistics.

Provide clear explanations for selection decisions.

============================================================
17. TRAINING AND PLAYER DEVELOPMENT
============================================================

Create playable training activities.

Include:

- Finishing.
- Timed shooting.
- One-on-one finishing.
- Free kicks.
- Penalties.
- Crossing.
- Short passing.
- Long passing.
- Through-ball accuracy.
- Dribbling.
- First touch.
- Defensive positioning.
- Tackling.
- Interceptions.
- Heading.
- Goalkeeping.

Allow completed drills to be simulated later using appropriate
performance history.

Development should consider:

- Age.
- Natural potential.
- Training quality.
- Training frequency.
- Match minutes.
- Match performance.
- Coaching.
- Club facilities.
- Competition level.
- Fitness.
- Injury history.
- Playing position.

Support:

- Dynamic potential.
- Late bloomers.
- Development plateaus.
- Breakthrough seasons.
- Position conversion.
- Secondary-position development.
- Playing-style specialization.
- Veteran decline.

Avoid making every young player a guaranteed superstar.

============================================================
18. FOOTBALL GAMEPLAY OVERHAUL
============================================================

Continuously improve the existing 11v11 engine.

Prioritize responsiveness, football intelligence, physical
believability and player individuality.

MOVEMENT:

- Directional acceleration.
- Deceleration.
- Momentum.
- Sprint transitions.
- Responsive turning.
- Weight shifting.
- Agile movement.
- Controlled dribbling.
- Close control.
- Off-ball movement.
- Shielding.
- Contextual first touches.
- Stamina-dependent movement.

BALL PHYSICS:

- Independent ball motion.
- Rolling resistance.
- Gravity.
- Bounce.
- Lateral spin.
- Topspin.
- Backspin.
- Curved trajectories.
- Deflections.
- Frame rebounds.
- Net interaction.
- Physical contact.
- Reliable high-speed collision detection.

DRIBBLING:

- Touch frequency.
- Touch distance.
- Close control.
- Sprint touches.
- Directional touches.
- Weak-foot touches.
- Knock-ons.
- Body feints.
- Ball shielding.
- Skill moves.
- Loss of control under pressure.

Reduce unrealistic magnetic ball possession.

The football should remain independently simulated while providing
appropriate control assistance.

PASSING:

- Ground pass.
- Driven pass.
- Through ball.
- Lofted through ball.
- Lobbed pass.
- Cross.
- Low cross.
- Early cross.
- Cutback.
- Backheel.
- One-touch pass.
- Give-and-go.
- Manual passing.

SHOOTING:

- Standard shot.
- Power shot.
- Finesse shot.
- Chip shot.
- Low shot.
- First-time shot.
- Volley.
- Half-volley.
- Header.
- Bicycle kick where animation supports it.

Shot outcomes should consider:

- Body orientation.
- Ball movement.
- Pressure.
- Balance.
- Weak foot.
- Distance.
- Shooting attributes.
- Timing.
- Stamina.

DEFENDING:

- Jockeying.
- Standing tackles.
- Sliding tackles.
- Interceptions.
- Defensive recovery.
- Marking.
- Shot blocks.
- Aerial duels.
- Shoulder-to-shoulder contests.

Avoid predetermined match outcomes or artificial comeback scripting.

============================================================
19. INTELLIGENT FOOTBALL AI
============================================================

Develop a coordinated team intelligence system.

AI must evaluate:

- Ball trajectory.
- Passing lanes.
- Available space.
- Opponent positioning.
- Teammate movement.
- Player attributes.
- Tactical assignments.
- Match score.
- Remaining time.
- Fatigue.
- Team mentality.
- Risk and reward.

ATTACKING AI:

- Intelligent supporting runs.
- Overlaps.
- Underlaps.
- Third-man runs.
- False-nine movement.
- Runs between defenders.
- Runs behind the defensive line.
- Passing triangles.
- Cutbacks.
- Switching play.
- Counterattacking.
- Possession recycling.
- Creating numerical advantages.
- Attacking crosses.

DEFENSIVE AI:

- Zonal marking.
- Man marking.
- Defensive shape.
- Covering passing lanes.
- Tracking runners.
- Coordinated pressing.
- Protecting central areas.
- Defensive transitions.
- Offside line management.
- Covering attacking fullbacks.

Prevent all players from converging on the ball.

Implement spatial separation, tactical zones and coordinated
assignment of defensive responsibilities.

Develop AI personalities and club-specific tactical identities.

A technically superior possession team should play differently
from a defensive counterattacking team.

Implement difficulty primarily through decision quality,
awareness, positioning and execution.

Avoid giving opponents impossible physical advantages.

============================================================
20. GOALKEEPER SYSTEM
============================================================

Improve goalkeeper decision-making and animation.

Implement:

- Positioning relative to goal and ball.
- Angle reduction.
- Shot anticipation.
- Reaction delay.
- Diving saves.
- Low saves.
- High saves.
- Catching.
- Parrying.
- Punching.
- Rebound recovery.
- Cross claiming.
- One-on-one decisions.
- Sweeper keeper behavior.
- Rushing out.
- Distribution.
- Goal kicks.
- Penalty behavior.

Goalkeepers must not teleport to the ball.

Use reachable movement, realistic reaction windows and appropriate
animations.

Support playable goalkeeper careers when the required controls
and AI are functional.

============================================================
21. COMPLETE MATCH RULES
============================================================

Implement or improve:

- Kickoffs.
- Changing ends at halftime.
- Throw-ins.
- Goal kicks.
- Corner kicks.
- Direct free kicks.
- Indirect free kicks.
- Penalties.
- Offside.
- Advantage.
- Handball where reliably detectable.
- Yellow cards.
- Second-yellow dismissals.
- Direct red cards.
- Injuries.
- Suspensions.
- Substitutions.
- Added time.
- Extra time.
- Penalty shootouts.
- Aggregate scores.
- Competition-specific rules.

Introduce dedicated set-piece controls.

Support:

- Aim adjustment.
- Shot power.
- Curve.
- Run-up.
- Set-piece taker selection.
- Corner targeting.
- Penalty placement.
- Goalkeeper movement.
- Defensive wall positioning.

Implement adjustable match lengths.

Include options such as:

- 3-minute halves.
- 4-minute halves.
- 5-minute halves.
- 6-minute halves.
- 8-minute halves.
- 10-minute halves.
- Longer simulation options.

Ensure statistics and stamina scale appropriately.

============================================================
22. PLAYER CAREER MATCH CONTROLS
============================================================

Player Career should default to controlling the user's footballer.

Support:

- Requesting a pass.
- Requesting a through ball.
- Requesting a cross.
- Calling for a shot.
- Triggering a teammate run.
- Requesting defensive support.
- Maintaining tactical positioning.
- Automatic positioning assistance.
- Manual movement.
- Communicating with teammates.

Allow optional full-team control where appropriate.

Camera switching must remain independent of player control.

Support:

- Keyboard.
- Mouse menus.
- Xbox controllers.
- Compatible gamepads.
- Custom button remapping.
- Controller sensitivity.
- Stick dead zones.
- Assisted controls.
- Semi-assisted controls.
- Manual controls.

Create an interactive controls screen and training environment.

============================================================
23. MATCH RATINGS AND PERFORMANCE ANALYSIS
============================================================

Create position-specific match evaluation.

Track:

- Goals.
- Assists.
- Expected goals.
- Expected assists.
- Chances created.
- Key passes.
- Passing accuracy.
- Progressive passes.
- Successful dribbles.
- Failed dribbles.
- Ball losses.
- Tackles.
- Interceptions.
- Clearances.
- Blocks.
- Aerial duels.
- Saves.
- Clean sheets.
- Distance covered.
- Sprint distance.
- Positional discipline.
- Off-ball contributions.
- Mistakes leading to goals.
- Cards.

Implement live match ratings.

Provide meaningful feedback.

Examples:

- Excellent off-ball movement.
- Created a clear scoring opportunity.
- Successfully tracked an opposing runner.
- Lost possession under pressure.
- Left the assigned defensive zone.

Do not punish appropriate tactical movement.

Do not require defenders and defensive midfielders to score goals
to receive high ratings.

Ensure ratings and career statistics originate from actual events.

============================================================
24. GRAPHICS AND 3D CHARACTER OVERHAUL
============================================================

Significantly improve the existing procedural footballers.

Move toward believable human anatomy and natural athletic movement.

Prioritize:

- Proportional heads.
- Natural shoulders.
- Realistic torso proportions.
- Anatomically believable arms.
- Proper elbow articulation.
- Natural hands.
- Correct hip placement.
- Thigh and calf definition.
- Knee articulation.
- Ankle movement.
- Proper football boots.
- Natural standing posture.
- Distinct player silhouettes.

Investigate original or appropriately licensed rigged footballer
models and reusable skeletal animation systems.

Support Godot-compatible:

- Skeleton3D.
- AnimationPlayer.
- AnimationTree.
- Blend spaces.
- Bone attachments.
- Inverse kinematics where appropriate.
- Reusable animation libraries.
- GLTF/GLB asset import.

Do not permanently rely on disconnected primitive body parts.

Improve faces through:

- Natural eye placement.
- Better facial geometry.
- Skin materials.
- Eyebrows.
- Hair geometry.
- Facial proportions.
- Blinking.
- Facial expressions.
- Emotional reactions.

Include gameplay emotions:

- Happiness.
- Determination.
- Frustration.
- Disappointment.
- Relief.
- Exhaustion.
- Excitement.

Maintain scalable detail levels for the target PC.

============================================================
25. ANIMATION SYSTEM
============================================================

Build a football-specific animation system.

LOCOMOTION:

- Idle.
- Walking.
- Jogging.
- Running.
- Sprinting.
- Backpedaling.
- Side stepping.
- Turning.
- Acceleration.
- Deceleration.
- Defensive jockeying.

BALL INTERACTIONS:

- Inside-foot passing.
- Outside-foot passing.
- Instep shooting.
- Finesse shooting.
- Crossing.
- Receiving.
- Controlling aerial balls.
- Heading.
- Volleys.
- Dribbling.
- Shielding.

OTHER ACTIONS:

- Standing tackles.
- Sliding tackles.
- Falling.
- Getting up.
- Jumping.
- Goalkeeping.
- Celebrating.
- Arguing decisions.
- Substitution reactions.
- Post-match reactions.

Synchronize ball contact with the appropriate animation frame.

Reduce foot sliding, floating, clipping and unnatural rotation.

Player movement speed and running animation speed must correspond.

============================================================
26. STADIUM AND MATCHDAY ATMOSPHERE
============================================================

Replace the single universal stadium experience with a modular
stadium generation and loading system.

Support:

- Small lower-league grounds.
- Traditional English stadiums.
- Modern European stadiums.
- Large international arenas.
- South American stadium architecture.
- Training grounds.
- Academy venues.

Include:

- Distinct seating layouts.
- Stadium capacity differences.
- Roof structures.
- Advertising boards.
- Floodlights.
- Dugouts.
- Technical areas.
- Substitution boards.
- Tunnels.
- Stadium entrances.
- Corner flags.
- Goal nets.
- Pitch markings.
- Grass mowing patterns.
- Stadium surroundings.
- Club-specific colors.
- Supporter banners.
- Away supporter sections.

WEATHER AND LIGHTING:

- Sunny conditions.
- Cloudy conditions.
- Rain.
- Evening matches.
- Night matches.
- Seasonal lighting.
- Appropriate pitch conditions.

CROWDS:

- Optimized spectators.
- Attendance variation.
- Home and away reactions.
- Standing reactions.
- Goal celebrations.
- Crowd waves.
- Applause.
- Dynamic atmosphere.
- Derby intensity.

Use original or appropriately licensed audio.

============================================================
27. CAMERAS AND BROADCAST PRESENTATION
============================================================

Preserve and improve the existing six camera modes.

Support:

- Broadcast.
- Tele broadcast.
- Dynamic.
- Tactical.
- Chase.
- Pro camera.
- Additional cinematic cameras.

Provide adjustments for:

- Height.
- Zoom.
- Distance.
- Angle.
- Camera rotation.
- Follow speed.
- Ball tracking.
- Player tracking.
- Camera smoothing.

Implement:

- Stadium establishing shots.
- Team arrivals.
- Tunnel walkouts.
- Team introductions.
- Starting XI presentations.
- Formation graphics.
- Player spotlight.
- Pre-match storylines.
- Match scoreboard.
- Substitution graphics.
- Goal announcements.
- Match statistics.
- Halftime presentation.
- Full-time presentation.
- Man of the match.
- Post-match interviews.

Create an original professional broadcast identity.

============================================================
28. REPLAYS AND CINEMATICS
============================================================

Expand the existing replay system.

Support:

- Automatic goal replays.
- Multiple replay angles.
- Slow motion.
- Free camera.
- Replay timeline.
- Pause.
- Rewind.
- Fast forward.
- Player tracking.
- Ball tracking.
- Important match highlights.
- Optional replay saving.

Create in-engine cinematic sequences using original 3D assets.

Include:

- Signing a contract.
- Arriving at a new club.
- Shirt presentation.
- Academy promotion.
- Professional debut.
- First professional goal.
- First international call-up.
- International debut.
- Winning a championship.
- Trophy celebrations.
- Individual award ceremonies.
- Record-breaking moments.
- Retirement.
- Farewell matches.

Make cinematics skippable.

Drive cinematic participants and context from actual career data.

============================================================
29. TRANSFERS AND CONTRACT NEGOTIATIONS
============================================================

Replace simplistic permanent player exchanges with a complete,
persistent transfer system.

Support:

- Permanent transfers.
- Loans.
- Short-term loans.
- Season-long loans.
- Loan extensions.
- Optional purchase clauses.
- Mandatory purchase clauses.
- Free transfers.
- Pre-contract agreements.
- Transfer requests.
- Release clauses.
- Sell-on clauses.
- Performance bonuses.
- Contract termination where applicable.
- Contract expiration.
- Bosman-style movement where applicable.
- Registration rules.
- Work permits.
- International transfer restrictions.

AI CLUB RECRUITMENT:

Evaluate:

- Squad weaknesses.
- Financial resources.
- Tactical requirements.
- Player potential.
- Age.
- Current ability.
- Reputation.
- Market value.
- Contract length.
- Recent performances.
- Transfer interest.
- Playing-time requirements.
- Club recruitment philosophy.

PLAYER DECISIONS:

Allow the user to:

- Accept an offer.
- Reject an offer.
- Negotiate wages.
- Discuss playing time.
- Negotiate contract length.
- Request a loan.
- Request a transfer.
- Remain loyal.
- Become a free agent.
- Express preferred destinations.

Create a functional agent system.

Avoid automatically renewing all expiring contracts.

Ensure transfers affect actual squads, finances, competitions,
player history and future selection.

============================================================
30. PLAYER MARKET VALUE AND REPUTATION
============================================================

Implement a dynamic market-value model.

Consider:

- Age.
- Position.
- Overall ability.
- Potential.
- Contract length.
- League reputation.
- Club reputation.
- International experience.
- Individual awards.
- Recent form.
- Injury history.
- Transfer demand.

Distinguish:

- Estimated market value.
- Asking price.
- Release clause.
- Actual transfer fee.
- Wage expectations.

Create reputation categories:

- Unknown.
- Academy prospect.
- Local talent.
- Domestic prospect.
- Established domestic player.
- International player.
- Continental star.
- World-class player.
- Global superstar.
- Football legend.

Reputation must influence transfer interest, media attention,
commercial opportunities and award recognition.

============================================================
31. FOOTBALL PERSONALITY AND OFF-FIELD LIFE
============================================================

Develop meaningful off-field career systems.

Include:

- Agent relationships.
- Manager relationships.
- Teammate friendships.
- Teammate competition.
- Supporter reputation.
- Media reputation.
- Leadership.
- Club loyalty.
- Professionalism.
- Personal ambitions.

Support appropriate commercial opportunities:

- Boot sponsorships.
- Sportswear agreements.
- Brand appearances.
- Charity events.
- Community activities.
- Football academy investments.
- Personal milestones.

Create optional lifestyle systems involving:

- Housing.
- Cars.
- Clothing.
- Personal equipment.
- Charitable contributions.
- Family support.
- Career earnings.

Keep football central to the experience.

Avoid repetitive mandatory lifestyle activities.

============================================================
32. NEWS AND MEDIA ECOSYSTEM
============================================================

Create a dynamic football media system.

Include:

- Match previews.
- Match reports.
- Transfer rumors.
- Confirmed transfers.
- Breaking news.
- Player interviews.
- Manager interviews.
- Press conferences.
- Supporter reactions.
- Social media-style posts.
- League analysis.
- Award discussions.
- Historical comparisons.
- Record-breaking announcements.
- Injury updates.
- Contract speculation.

Generate stories using actual world events.

Track story context across multiple matches.

Examples:

- A teenager scoring on their debut.
- A struggling striker ending a goal drought.
- A player scoring against their former club.
- A dramatic derby winner.
- A title race entering its final matchday.
- A historic international tournament performance.
- A player approaching an all-time scoring record.

Avoid repeating identical headlines.

Use different editorial tones and perspectives.

Build an inbox containing:

- Manager messages.
- Agent messages.
- Transfer offers.
- Selection announcements.
- International call-ups.
- Contract discussions.
- Training feedback.
- Award invitations.

============================================================
33. DERBIES AND RIVALRIES
============================================================

Create a persistent rivalry database.

Support:

- Local rivalries.
- Historic rivalries.
- National rivalries.
- Title rivalries.
- Continental rivalries.
- Individual player rivalries.
- Former-club storylines.
- Emerging rivalries.

Examples of historical fixtures to support:

- Real Madrid versus Barcelona.
- Manchester United versus Liverpool.
- Arsenal versus Tottenham.
- Inter versus AC Milan.
- Borussia Dortmund versus Schalke.
- Boca Juniors versus River Plate.
- Celtic versus Rangers.
- Paris Saint-Germain versus Marseille.
- Flamengo versus Fluminense.

Rivalries should affect:

- Pre-match presentation.
- Stadium atmosphere.
- News coverage.
- Supporter expectations.
- Player pressure.
- Match importance.
- Career legacy.

Maintain head-to-head history and memorable encounters.

============================================================
34. YOUTH FOOTBALL
============================================================

Create a complete academy ecosystem.

Implement:

- Academy recruitment.
- Youth development.
- Youth contracts.
- Youth training.
- Youth competitions.
- Reserve teams.
- Senior training invitations.
- Professional contracts.
- First-team promotions.
- Loan development.
- Academy graduation.

Support:

- U17 football.
- U19 football.
- U21 football.
- U23 football where applicable.
- UEFA Youth League.
- Domestic youth championships.
- Youth international tournaments.

Create new generations of original academy prospects.

Consider:

- Club academy quality.
- National football development.
- Recruitment networks.
- Coaching.
- Facilities.
- Regional talent pools.

Support exceptional talents, average professionals, late developers
and prospects who do not reach senior professional football.

Do not simply recreate retired footballers under different names.

============================================================
35. AWARDS AND HONOURS
============================================================

Create a comprehensive awards framework.

Support authentic award categories where appropriate, including:

GLOBAL:

- Ballon d'Or.
- FIFA The Best.
- FIFPRO World XI.
- Kopa Trophy.
- Yashin Trophy.
- Puskás Award.
- Golden Boy.
- European Golden Shoe.

CONTINENTAL:

- Continental Player of the Year.
- Competition Player of the Season.
- Champions League top scorer.
- Continental Team of the Season.
- African Player of the Year.
- South American footballer awards.

DOMESTIC:

- PFA Players' Player of the Year.
- PFA Young Player of the Year.
- FWA Footballer of the Year.
- Premier League Player of the Season.
- Golden Boot.
- Golden Glove.
- MARCA Pichichi Trophy.
- MARCA Zamora Trophy.
- Domestic Player of the Season.
- Domestic Young Player of the Season.
- Team of the Season.
- Player of the Month.
- Goal of the Month.

INTERNATIONAL:

- World Cup Golden Ball.
- World Cup Golden Boot.
- World Cup Golden Glove.
- Best Young Player.
- Tournament Player of the Tournament.
- Tournament Team of the Tournament.

Implement applicable award availability, eligibility periods and
historical changes.

Do not assume discontinued awards remain active.

Develop:

- Nomination lists.
- Shortlists.
- Voting simulations.
- Position-aware evaluation.
- Winner announcements.
- Award ceremonies.
- Historical award archives.
- Career trophy cabinets.

Ensure defenders, midfielders and goalkeepers receive appropriate
recognition.

Avoid automatically awarding the user.

============================================================
36. HISTORICAL DATABASE AND LEGACY SYSTEM
============================================================

Football Empire's legacy system must be one of its defining features.

Preserve every meaningful achievement throughout a career.

Track:

- Career appearances.
- Career starts.
- Substitute appearances.
- Minutes.
- Goals.
- Assists.
- Clean sheets.
- Saves.
- Match ratings.
- Hat tricks.
- Free kick goals.
- Penalty goals.
- International appearances.
- International goals.
- Club trophies.
- International trophies.
- Individual awards.
- Career earnings.
- Transfer fees.
- Peak overall.
- Peak market value.
- Career longevity.

Create historical databases for:

- All-time players.
- Club legends.
- National legends.
- League legends.
- Competition legends.
- Historical managers.
- Historical champions.
- Historical award winners.

Include verified historical records where appropriately available
for players such as:

- Pelé.
- Diego Maradona.
- Johan Cruyff.
- Franz Beckenbauer.
- Alfredo Di Stéfano.
- Ferenc Puskás.
- Eusébio.
- Ronaldo Nazário.
- Ronaldinho.
- Zinedine Zidane.
- Thierry Henry.
- Paolo Maldini.
- Andrés Iniesta.
- Xavi.
- Gianluigi Buffon.
- Lionel Messi.
- Cristiano Ronaldo.
- Neymar.
- Other historical and active footballers.

Historical players should remain historical records unless explicitly
included in a supported historical scenario.

============================================================
37. RECORD-BREAKING SYSTEM
============================================================

Track records at:

- Club level.
- League level.
- Domestic level.
- Continental level.
- International level.
- Global level.

Include:

- Most goals.
- Most assists.
- Most appearances.
- Most clean sheets.
- Most trophies.
- Most individual awards.
- Most goals in a season.
- Most goals in a calendar year.
- Most goals in a competition.
- Youngest debut.
- Youngest goalscorer.
- Oldest goalscorer.
- Fastest hat trick.
- Longest scoring streak.
- Longest unbeaten run.
- Most goals in one match.
- Most assists in one match.
- Highest transfer fee.
- Most international goals.
- Most international appearances.

When a player approaches an important record:

- Generate media anticipation.
- Display milestone progress.
- Create relevant matchday presentation.
- Update historical comparisons.

When a record is broken:

- Trigger a special notification.
- Display the previous record holder.
- Generate a contextual celebration.
- Publish relevant news.
- Update the record database.
- Preserve the event in career history.

Only claim real historical records when verified.

Define record scope carefully to avoid comparing incompatible
competitions or statistical definitions.

============================================================
38. ALL-TIME GREATNESS RANKINGS
============================================================

Create a transparent, position-aware football legacy ranking system.

Evaluate:

- Peak performance.
- Career longevity.
- Individual awards.
- Team trophies.
- International success.
- Competition quality.
- Statistical achievements.
- Positional excellence.
- Record-breaking achievements.
- Major final performances.
- Consistency.
- Club influence.

Support:

- Global all-time rankings.
- Active footballer rankings.
- Positional rankings.
- National rankings.
- Club rankings.
- League rankings.
- Decade rankings.
- Season rankings.
- Hall of Fame.

Provide a detailed breakdown explaining each player's ranking.

Do not manipulate rankings to automatically favor the user's player.

Label calculated greatness rankings as game-generated evaluations.

Allow the user to compare their career against football history.

============================================================
39. CAREER RETIREMENT AND CONTINUATION
============================================================

Implement realistic aging and retirement.

Support:

- Physical decline.
- Maintenance of technical ability.
- Reduced playing time.
- Veteran squad roles.
- Leadership.
- International retirement.
- Contract decisions.
- Retirement announcements.
- Farewell matches.
- Retirement ceremonies.

After retirement, display:

- Complete career statistics.
- Club-by-club history.
- Season-by-season history.
- International history.
- Individual awards.
- Team trophies.
- Broken records.
- Career earnings.
- Greatest performances.
- Final legacy ranking.
- Hall of Fame eligibility.

Allow the retired user to transition into Manager Career within
the same persistent football universe.

Their playing career must remain accessible permanently.

============================================================
40. MANAGER CAREER
============================================================

Preserve existing Manager Career functionality.

Expand shared systems where practical without compromising Player
Career development.

Support:

- Manager creation.
- Manager reputation.
- Coaching attributes.
- Tactical philosophy.
- Squad selection.
- Formation customization.
- Individual instructions.
- Training management.
- Youth recruitment.
- Scouting.
- Transfer negotiations.
- Contract negotiations.
- Staff recruitment.
- Board objectives.
- Club finances.
- Job offers.
- Manager dismissals.
- National team management.
- Managerial trophies.
- Managerial history.

Manager Career and Player Career must share:

- The same database architecture.
- Football match engine.
- Competition engine.
- World simulation.
- Transfer market.
- Historical records.
- Tactical AI.

Avoid maintaining duplicate incompatible systems.

============================================================
41. CAREER INTERFACE AND VISUAL DESIGN
============================================================

Create an original, premium football presentation.

The interface should feel cohesive, modern and immersive.

Design principles:

- Strong typography.
- Clear visual hierarchy.
- Large player portraits.
- Professional sports graphics.
- Club-specific visual identity.
- Smooth screen transitions.
- Consistent spacing.
- Readable statistics.
- Controller-friendly navigation.
- Responsive layouts.

MAIN MENU:

- Continue Career.
- New Player Career.
- New Manager Career.
- Kick Off.
- Training Ground.
- Tournaments.
- Database.
- Settings.
- Exit.

PLAYER CAREER HUB:

- Next fixture.
- Player 3D model.
- Player overall.
- Attribute growth.
- Current club.
- Squad status.
- Manager trust.
- Fitness.
- Form.
- Season objectives.
- Latest news.
- League position.
- Upcoming calendar.
- Inbox.

CAREER NAVIGATION:

- Home.
- My Player.
- My Club.
- Training.
- Development.
- Calendar.
- Competitions.
- Transfers.
- Agent.
- National Team.
- Statistics.
- News.
- Legacy.
- Settings.

Create detailed screens for:

- Squad overview.
- Team sheets.
- Player comparisons.
- League tables.
- Competition brackets.
- Match reports.
- Career statistics.
- Historical records.
- Award nominations.
- Trophy cabinet.
- Transfer history.
- Player biography.
- World football news.

Every interactive control must have a functional purpose.

Avoid excessive placeholder text, generic panels, developer-style
interfaces and repetitive layouts.

============================================================
42. SAVE SYSTEM AND WORLD PERSISTENCE
============================================================

Preserve and expand the current save implementation.

Support:

- Multiple independent career slots.
- Automatic saves.
- Manual saves.
- Save backups.
- Recovery.
- Version migration.
- Save validation.
- Database version compatibility.

Persist:

- User identity.
- Player appearance.
- Attributes.
- Potential.
- Club memberships.
- Squad roles.
- Contracts.
- Transfers.
- Fixtures.
- Results.
- All active leagues.
- National teams.
- Training.
- Injuries.
- Suspensions.
- Awards.
- Records.
- Career history.
- World history.
- Random simulation state.

Avoid unlimited save growth through efficient event storage,
statistical aggregation and appropriate historical compression.

Do not invalidate existing careers unnecessarily.

============================================================
43. SIMULATION AND LONG-TERM WORLD STABILITY
============================================================

Create an efficient world simulation capable of sustaining decades
of football history.

Separate:

- Live 3D matches.
- Detailed background match simulation.
- Lightweight background league simulation.
- Long-term historical records.

Use consistent football logic and shared statistical event formats.

Test for:

- Duplicate fixtures.
- Duplicate players.
- Invalid transfers.
- Missing squads.
- Empty clubs.
- Broken registration.
- Incorrect standings.
- Invalid qualification.
- Unrealistic scoring.
- Excessive player growth.
- Unrealistic market inflation.
- Broken contracts.
- Calendar deadlocks.
- Lost player history.
- Unbounded memory growth.

Run multi-season simulation tests.

Test ten, twenty and fifty-season simulations where practical.

Evaluate statistical distributions rather than merely confirming
that simulations terminate.

============================================================
44. AUDIO AND COMMENTARY
============================================================

Improve existing synthesized audio.

Develop:

- Football contact sounds.
- Different kick intensities.
- Grass footsteps.
- Referee whistles.
- Goalpost impacts.
- Net sounds.
- Crowd ambience.
- Goal reactions.
- Stadium announcements.
- Substitution announcements.
- Menu sounds.
- Tunnel ambience.

Develop an expandable commentary event system.

Commentary should respond to:

- Goals.
- Missed chances.
- Important saves.
- Debuts.
- Transfers.
- Milestones.
- Derby matches.
- Championship situations.
- Record-breaking events.

Use original or appropriately licensed recordings and voices.

Avoid unauthorized imitation of recognizable commentators.

============================================================
45. TESTING AND QUALITY ASSURANCE
============================================================

Maintain automated regression testing.

Preserve existing passing tests wherever their assumptions remain
valid.

Add tests for all newly implemented systems.

Validate:

- Project import.
- Script compilation.
- Scene loading.
- Career creation.
- Player movement.
- Passing.
- Shooting.
- Goalkeeping.
- Match AI.
- Match completion.
- Offside.
- Fouls.
- Cards.
- Substitutions.
- Penalties.
- Player ratings.
- Squad selection.
- Training.
- Injuries.
- Transfers.
- International call-ups.
- Competition qualification.
- Standings.
- Awards.
- Historical records.
- Save migration.
- Career retirement.
- Multi-season progression.

Use isolated test saves.

Run the existing test suite where available:

godot --headless --import
tests/run.sh

Inspect errors, warnings and actual outcomes.

Use rendered tests where supported.

Perform visual inspection of screenshots.

Do not claim gameplay is realistic solely because automated tests pass.

Clearly distinguish:

- Automated testing.
- Rendered testing.
- Scripted gameplay.
- Human gameplay.
- Native Windows testing.
- Hardware performance testing.

============================================================
46. GITHUB AND BUILD DELIVERY
============================================================

Preserve the existing repository organization.

Maintain:

- AGENTS.md
- FEATURES.md
- ARCHITECTURE.md
- CHANGELOG.md
- TESTS.md
- BUGS.md
- DATA_SOURCES.md
- README.md

Keep source code separate from generated release binaries.

Preserve the existing downloads branch and release history.

When supported:

- Export a Windows x64 executable.
- Validate the exported package.
- Include required licenses.
- Create FootballEmpire-Windows.zip.
- Provide appropriate checksums.
- Preserve previous working releases.
- Commit tested source changes.
- Publish authorized release changes without destructive history rewrites.

Provide actual rendered screenshots of:

- Main menu.
- Player creation.
- Career dashboard.
- Club selection.
- Squad screen.
- Training.
- Stadium.
- Live match.
- Player camera.
- Broadcast camera.
- Match report.
- Transfer center.
- Competition screens.
- Legacy dashboard.
- Award presentation.

Provide gameplay video recordings when supported.

Never substitute generated promotional images for actual game
screenshots.

============================================================
47. DEVELOPMENT QUALITY STANDARDS
============================================================

Do not measure development quality by:

- Number of files.
- Number of lines of code.
- Number of menu buttons.
- Number of planned features.
- Version number.
- Documentation length.

Measure development quality by:

- Playability.
- Responsiveness.
- Football realism.
- Career depth.
- Visual improvement.
- World consistency.
- Performance.
- Stability.
- Save compatibility.
- Meaningful player decisions.
- Long-term replayability.

Avoid adding shallow implementations simply to check features
off a list.

If a feature exists but is poorly implemented, improve its depth.

If a menu exists but lacks meaningful interaction, complete it.

If an existing system has unnecessary limitations, remove them
through careful refactoring and testing.

============================================================
48. END-OF-SESSION REPORT
============================================================

At the end of an execution session, provide a concise but detailed
report containing:

1. Existing version inspected.
2. Current build identifier.
3. Newly implemented features.
4. Improved existing functionality.
5. Football gameplay improvements.
6. Graphics and animation improvements.
7. Player Career improvements.
8. Manager Career improvements.
9. Database expansion.
10. Actual number of imported real players.
11. Actual number of imported real clubs.
12. Actual number of active competitions.
13. Generated player counts.
14. Historical record counts.
15. Automated tests performed.
16. Actual test results.
17. Performance measurements.
18. Known bugs.
19. Remaining limitations.
20. Actual screenshots.
21. Gameplay recordings when available.
22. Windows download when available.
23. Git commit information.

Do not misrepresent unfinished functionality.

============================================================
49. FINAL EXECUTION INSTRUCTION
============================================================

Begin immediately.

Inspect the existing Football Empire repository and determine its
actual current state.

Treat this entire document as the persistent creative and technical
vision for Football Empire.

Incorporate these requirements into project documentation so future
development sessions retain the intended direction.

Do not create a time-based roadmap.

Do not restrict development to a predetermined number of features.

Do not ask which of the already specified systems should be developed.

Use independent engineering judgment to identify the highest-value
work and implement it.

Give particular attention to:

- Real-world football data.
- Removing the isolated twelve-club league architecture.
- Creating an interconnected football universe.
- Realistic player movement.
- Intelligent teammate and opponent AI.
- Detailed Player Career progression.
- Genuine squad selection.
- Improved player models and animations.
- Professional menus and match presentation.
- Historical records and legacy.
- Reliable save persistence.

Work continuously within the available execution environment.

Implement, integrate, test, visually inspect, diagnose, repair,
optimize and continue.

The existing playable version must remain recoverable.

The objective is to build an original football game that someone
can genuinely enjoy playing for hundreds of hours across multiple
football careers.

BEGIN ACTUAL DEVELOPMENT NOW.
