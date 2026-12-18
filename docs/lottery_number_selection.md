# Lottery number selection

Machine picks use direct random draws. They do not read historical results or
apply hot/cold, odd/even, sum, spacing, range-distribution, or candidate-ranking
rules.

For combination games, the generator builds the applicable number pool and
draws one number at a time without replacement. Each draw chooses uniformly
from the numbers still in the pool. This gives every valid combination the
same probability. The displayed combination is sorted by the ticket model
after generation.

For position-based games, each position is generated independently. Repeated
digits are allowed where the game rules allow them. Separate lottery zones,
such as front/back or red/blue, are drawn independently from their own pools.

Dan-tuo picks first draw a valid pool uniformly, then divide the drawn numbers
into dan and tuo according to the active mode. The ticket model continues to
validate the existing game rules.

Single and batch generation are synchronous in-memory operations with no
animation delay. Batch picks share a `Random.secure()` source but each draw
consumes fresh random values. Duplicate tickets within a batch are possible,
as expected for independent draws.

Recent lottery history remains available for display and historical matching,
but is not passed to number generation.
