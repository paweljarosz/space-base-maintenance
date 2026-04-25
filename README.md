# Space Base Maintenance

A sci-fi space base management game, where you build a colony on an extraterrestial, uncharted planet, maintain machines on the space base and try to survive as long as possible, gather intelligence and sell it to Earth for credits to prolong the mission, buy new buildings and repair the machines. During the mission some events may occur that will influence the base in a positive or nagative way.

Made for GamedevJS Jam 2026 with Defold game engine in 2 weeks.

## Play it

Itch.io: https://paweljarosz.itch.io/space-base-maintenance
Wavedash: https://wavedash.com/games/space-base-maintenance

## Mechanics

1. Buy and place new modules on the grid.
2. Balance power, oxygen, food, waste, and crew capacity.
3. The astronauts work in the base to research intelligence and mine minerals.
4. Export intelligence to mother planet for credits.
5. Trade minerals for credits with trading ships.
6. Buildings condition drops over time - you need to repair them.
7. Survive as long as possible.

## Resources
- `Credits` - game's currency to buy and repairmodules, request new crew and trading ships arrivals.
- `Power` is produced by solar panels at day and by wind turbines when wind is present. It's consumed by other modules.
- `Oxygen` to keep astronauts alive, produced by O2 Modules.
- `Food` to keep astronauts alive, produced by Farms.
- `Waste` accumulates from crew and must be processed in Recycling modules.
- `Minerals` can be mined in mines and traded for credits
- `Intelligence` is the main export score - it's converted to credits when send to mother planet.
- `Crew` drives research - producing intelligence (and waste) and consuming other resources
- `Stability` - measure of sanity of the crew and their willingness and ability to produce

## Tips

- Keep an eye on stats and plan upfront
- Save some funds for repairs and unexpected conditions
- Crew will shrink if the stats will be bad (they can die or leave the base)
- Crew produces intelligences that is exchanged for credits - only source of income until you get a Shuttle Pad
- Shuttle Pad unlocks trading minerals for additional credits, but itself is costly
- Don't grow crew unless you provide good resources
- Solar panels should produce max power during day, and wind turbines should provide support during night, when there is wind
- The game is endless, with survival time as the main score.

Credits:

Game created by Paweł Jarosz
Used free assets and libraries:
- 3D Assets by Kay Louseberg: https://kaylousberg.itch.io/space-base-bits
- Ground texture by FreeStylized: https://freestylized.com/material/ground_08/
- Defold Lights and Shadows by Dragosha: https://github.com/Dragosha/defold-light-and-shadows
- Druid UI Framework by Insality: https://github.com/Insality/druid
- Monarch Screen Manager by Björn Ritzl: https://github.com/britzl/monarch
- Defold Event by Insality: https://github.com/Insality/defold-event
- Defold Saver by Insality: https://github.com/Insality/defold-saver
- Pigeon and Squid by me
- DefString by Subsoap: https://github.com/subsoap/defstring
- DefMath by Subsoap: https://github.com/subsoap/defmath​​​​
- Music Loop by Magmi:  https://freesound.org/people/Magmi.Soundtracks/sounds/476556/
- Sci-Fi sounds by Kenney: https://kenney.nl/assets/sci-fi-sounds
- Interface sounds by Kenney: https://kenney.nl/assets/interface-sounds
- Wind sound by Vital Sounds:  https://freesound.org/people/Vital_Sounds/sounds/559095/

