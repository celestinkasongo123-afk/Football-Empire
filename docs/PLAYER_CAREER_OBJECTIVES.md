# Player Career objectives

Use the master directive and player feedback to pick a playable change for each update. Record the feature, its test and any remaining limits. Keep the list open to new ideas.

## Delivered in 0.8.4

- [x] Position-specific match objectives with scaled minutes and trust rewards. Covered by tests/challenge.gd and tests/flow.gd.

## Delivered in 0.8.3

- [x] Let a loan host make a permanent bid. Verify acceptance, rejection, expiry, affordability and both players in tests/buyout.gd.

## Delivered in 0.8.2

- [x] Add an agent inbox for expiring offers, extension eligibility and selection feedback. Keep messages across reloads without duplicates.
- [x] Agree on playing time before joining. Compare promised minutes with actual minutes and allow the player to request a review.

Covered by tests/inbox.gd and tests/navigation.gd.

## Delivered in 0.8.1

- [x] Compare one, two and three year domestic contracts. Keep wage counters independent of duration. Test directional access and rejection in navigation.gd.
- [x] Choose guaranteed money or a six-round target. In terms.gd check that the club reserves funds, that an earned bonus pays once after reload and that missed targets refund the club.
- [x] Try a six-round domestic loan. Test automatic return and an extension for reaching 180 league minutes in terms.gd. Preserve season-long loans in pathway.gd.

## Open objectives

- [x] Replace forced renewals with an expiry decision and a playable unsigned state. Preserve the player's ID and keep other leagues advancing between offers.
