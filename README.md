# AutoStickBug

Standalone Stick Bug profile derived from the local customized Atlas/BssFarmer source. The bundled engine retains Atlas routines; unrelated tabs are hidden.

## Start

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/vladddd3311-code/AutoStickBug/main/main.lua?t="..os.time()))()
```

Settings: Auto Stick Bug, Tween In Circle, Destroy Totems, Collect Loot, Auto Spawn, Use Tickets, Maintain Nymph Blessing, Auto Stick Bug Amulet, Auto Keep Old and amulet filters. Shared combat settings remain available.

Collect Bee Tokens In Flight is off by default. Enable it to divert flight toward recognized bee ability tokens in the current challenge field, then resume the challenge. Flight Token Radius limits diversions. Actual pickup requires reaching token height. No guarantee of pickup under latency or server rejection.

Settings use a separate autostickbug directory. Tickets and automatic challenge spawning remain off unless enabled by the user.

Validation: Luau compiler only; live challenge behavior has not been tested.
