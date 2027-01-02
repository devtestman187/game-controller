## Where the title and the setup page say they exist, for the play stats to count their time. Apart from the rest of the
## stats, so that the title brings none of them in.
extends RefCounted

## The title page; it may be freed, so whoever reads it asks whether it is still there.
static var page: Control = null
## The "How many games?" page, the same way.
static var setup: Control = null
