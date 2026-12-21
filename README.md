### ABOUT THIS PROJECT
This is a 2D platformer shooter game developed using Godot 4.7 and GDScript. Still work in progress.

Still working on the story :P (I'm getting the main mechanics done though)


### WHY DID I MAKE THIS?
Why not?

Seriously though, I just like game dev and I like making games in Godot :D


### STATE OF DEVELOPMENT
Currently shooting, movement, stamina, inventory (partially) and enemies (partially) is finished.
There is a dev room where you can try out the movement and shooting mechanics.

To see the changelog, see CHANGELOG.md


### HOW TO RUN/PLAY
Head over to https://kyteidev.itch.io/rogueshot-itchio and click play!

CONTROLS:

- WASD/Arrow keys: move and jump
- Space: jump
- Left mouse button: shoot
- Z: facing lock (player direction follows movement instead of cursor)
- R: reload
- Q: cycle weapon
  - 1: Equip Primary
  - 2: Equip Secondary
- E: open inventory
  - R: rotate item (in inventory)

NOTE: weapons are NOT equipped by default, you have to equip them by going to the inventory and dragging a weapon to a suitable slot on the left.

HOW TO LOAD A WEAPON

Drag compatible ammo to a magazine, and then drag the magazine to a compatible weapon.
You can check compatibility by hovering over an item and looking at the tooltip.

To reload a weapon using the reload key, have at least one compatible magazine with ammo in it.
Then, press the reload key and the reload animation should start playing.


### TROUBLESHOOTING
- If shooting is not working, check the following:
	- Make sure that the left mouse button is bound correctly. You can check that in the controls menu of the options page. You can access it by going to main menu → options → controls.
	- Make sure you have a magazine equipped in the active weapon with ammo loaded. There should be a small number in the top left corner of the item in the inventory showing the ammo count.


### SCREENSHOTS
![In game](./screenshots/1.png)
![Inventory screen](./screenshots/2.png)


### THIRD PARTY ASSETS
See THIRD_PARTY_ASSETS.md


### CREDITS
- Celeste for inspiring me to add the wallbounce mechanic
- Road to Vostok for inspiring me to implement weapon stamina
- The Legends of Zelda: Breath of the Wild for inspiring me to add a tiered player detection for enemies
- Escape from Duckov giving me inspirations for the recoil system
