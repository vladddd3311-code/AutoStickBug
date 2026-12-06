# AutoStickBug

Small standalone Stick Bug script. No bundled Atlas framework, external Lua loader, unrelated farms or Atlas configuration dependencies.

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/vladddd3311-code/AutoStickBug/main/main.lua?t="..os.time()))()
```

Settings: Start, Tween In Circle, Destroy Totems, Collect Loot, Auto Spawn, Use Tickets, Maintain Nymph Blessing, Auto Stick Bug Amulet, Auto Keep Old, Collect Bee Tokens In Flight, Use Stingers, Flight Token Radius, Tween Speed, Flight Height, Amulet Tier and JSON minimum-stat filters.

Example minimum stats: `{"Bee Attack":2}`. Unknown or missing stats reject the new amulet. The standalone stat parser supports minimum numeric requirements rather than Atlas's complete per-stat modal.

Start is always off on load. Auto Spawn and Use Tickets default off. With tickets disabled, free-entry time must be verified from ClientStatCache before starting.

All movement is serialized. Flight collection descends to token height then returns to the challenge. Settings are stored in `autostickbug_<UserId>.json`. Closing the window hides it; SB reopens it. Re-executing unloads the old controller.

Compiled with Luau. Live challenge, NPC dialogue and amulet layouts have not yet been verified in Roblox.
