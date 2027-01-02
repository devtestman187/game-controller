## Where the title page says it exists, for the play stats to count its time. Apart from the rest of the stats, so that
## the title brings none of them in.
extends RefCounted

## The title page; it may be freed, so whoever reads it asks whether it is still there.
static var page: Control = null
