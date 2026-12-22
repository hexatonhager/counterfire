## The trademark mark for Counterfire, in visible text only.
##
## The mark is written as an escape, so no source file holds the literal symbol.
## Use these helpers to build the words a player reads: the main menu title, the
## pause header, the mission select header and the debrief header. Never use the
## mark in package names, node names, file names, project settings, catalogue or
## API strings.
class_name CFTitleMark

## The trademark mark, as an escape.
const TM := "\u2122"
## The plain name. Nothing that a save, a node, a file or an API sees uses this
## with the mark on it.
const NAME := "COUNTERFIRE"
## The brand line a player reads: the name with the mark, once.
const BRAND := NAME + TM

## The brand line, for the main menu title.
static func brand() -> String:
	return BRAND

## The pause header's clock line: the brand, then the clock and the mode.
static func pause_line(clock: String, mode: String) -> String:
	return "%s  \u00b7  TACTICAL CLOCK  %s  \u00b7  %s" % [BRAND, clock, mode]

## The mission select header: the brand, then the page.
static func mission_header() -> String:
	return "%s  \u00b7  MISSIONS  /  CHOOSE ONE" % BRAND

## The debrief header: the brand, then the report line the screen builds.
static func report_header(head: String) -> String:
	return "%s  \u00b7  AFTER-ACTION REPORT  /  %s" % [BRAND, head]

## True when the words hold the mark exactly once.
static func shows_mark_once(words: String) -> bool:
	return words.count(TM) == 1
