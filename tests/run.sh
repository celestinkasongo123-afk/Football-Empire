#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
export FE_TEST=1
for suite in career_test legacy_test athlete_test model_detail hand_motion motion picker scoring creator squads likeness season_kits play_styles replays contracts medical growth ratings match_test control cross_test practice navigation cameras_test inputs roles_test pad kits leagues long_pass selection6 gameplay6 settings6 world6 travel6 archive6 slots6 retirement cups international academy prospects challenge buyout inbox terms pathway pathway_awards coach agents graduates grounds youth livecup registered identities national country_transfer club_record club_kits presentation wardrobe shootout commentary rivals set_pieces tournaments life news youthcups saga youthworld promotion flow nations summer longrun awards prizes evenings suits office story week drills farewell farewell_match footwork tackles air craft restarts calls ricochet keeper keeper_drills keeper_career block strikes changes positions scenes film film_days fittings contest classics controls marks bin instinct agenda tricks whistle mind attack weather shade manners drape wings ahead talks moments guard chronicle tally arrival camera_flow legend smooth eleven broadcast; do
  export XDG_DATA_HOME="$(mktemp -d)"
  log="$XDG_DATA_HOME/$suite.log"
  timeout 180 godot --headless --script "tests/$suite.gd" >"$log" 2>&1 || { cat "$log"; exit 1; }
  cat "$log"
  if grep -q 'ERROR:' "$log"; then exit 1; fi
done
