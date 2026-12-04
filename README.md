Bible game project for funzies

devs: 
- Jackson Hanna
- Josh Wren
- Richard Huynh
- Alonna Cannoy

Version 1.0:
  features a player and NPC (Adam and God). Use arrows/WASD to control Adam. Go near to God (do this in real life too) and press 'e' to engage in a test conversation.

Version 2.0 (branch jw/genesis-eden-game):
  The full Genesis 1 to 3 story. Open the project in Godot 4.7 and press Play. The main scene is now res://game/main.tscn. The old sandbox is still in sandobox.tscn.
  - Intro: the seven days of creation, narrated.
  - Eden: walk between rooms with WASD or the arrow keys. Walk up to an animal and press E to name it. Pick a name or type your own.
  - Eve: after the last animal gets its name, God makes Eve. Find her by the trees in the north.
  - The fall: the animals now laugh at Adam. Stay out of their sight cones and hide in bushes. If one catches Adam, fight it, call its name, or run.
  - Ending: Genesis 3:8 to 3:24.
  All art is drawn in code. Adam and Eve are only shown from the shoulders up, with foliage, fig leaves or skins covering the rest.
  Debug flags (pass after --): --phase=intro|garden|eve|fall|ending, --room=x,y, --battle, --auto (plays itself), --shot=/path.png --frames=N.
