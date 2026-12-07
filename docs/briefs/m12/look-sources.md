job: read-only — gather everything ever written about the "Toy Box Toon" look and the look-and-sound milestone, and summarize it for Claude's design
stop: after the report.
read: %USERPROFILE%\Documents\deepseek-harness\default-workspace (thumb-party-audio\README.md, INSTALL.md, handoff_history.md) · <work>\thumbparty-demo\graphics, inbox · docs/project-notes.md line 72 · docs/party-ideas.md · tools/audio/README.md

Background: project-notes.md line 72 says the look-and-sound milestone is "brighter colours, Canvas outlines and shadows, then the "Toy Box Toon" shader (Arena first), the 3 extra sounds with looping, and a mute or volume setting", with its source in `game-controller-shaders/DESIGN.md` on another PC (%USERPROFILE%\...), which is not on this PC. Claude needs whatever survives of that design.

What to do:
1. (Claude reads the session logs itself.) Search handoff_history.md, the inbox and the repository's docs for: Toy Box Toon, game-controller-shaders, DESIGN.md, toon, cel shad, look-and-sound, cartoon. Pull any text that holds more than the project-notes line (the design's content, the owner's wishes about the look, colour or style choices, mock-ups, reference games).
3. thumb-party-audio: the 3 extra sounds (lobby, countdown, player_joined): names, lengths, intended use, looping notes.
4. the AI folder/thumbparty-demo\graphics: list what's there (one line per file or folder), and say if anything shows a planned in-game look (not the demo video's own graphics).

in the report: (a) the Toy Box Toon design as far as it can be rebuilt: every concrete detail found (colours, outline widths, shading bands, lighting, textures, shadows, motion, which screens), each with its source file and the quoted line; mark clearly what's the owner's words vs an AI's suggestion; (b) the owner's wishes about the look, quoted; (c) the audio facts; (d) the graphics folder list; (e) what's missing. Keep the report under 250 lines.
rules: change no file but the report.
allow: docs/briefs/m12/look-sources-report.md
report: docs/briefs/m12/look-sources-report.md
