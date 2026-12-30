# Online racing: hosting and latency

## How it works now

- **One small server** connects everyone. It is the same program as the game, started with `-- server`.
- **UDP, port 24680.** Late positions are dropped instead of holding up newer ones. Joining, starting, and finishing always arrive.
- **Your own boat runs on your computer,** so paddling has no network delay.
- **Friends' boats are predicted.** Each position carries a time and speed, so it is drawn where the boat is now.
- **One shared clock.** Everyone starts at the same moment, and each game times its own finish. A slow connection never costs a place.
- Games trust each other's times. That is fine among friends, but a public leaderboard would need checks.
- Traffic is not encrypted. It holds only names, room codes, and boat positions.

If a message in `online_messages.gd` changes, raise `PROTOCOL` there. Old games are then told to update.

## Where to host [Proposed]

Distance matters most: the server's city sets the delay. Pick one between the players, not the cheapest one far away.

| Choice | Rough cost | Notes |
|---|---|---|
| **Small Linux server (VPS)**, such as DigitalOcean or Vultr | About $4 to $5 a month | Recommended. Simple, always on, and easy to move |
| Fly.io | About $4 to $5 a month | Needs a paid address for UDP, and extra setup we have not written |
| A computer at home | Free | Needs port 24680/UDP opened on the router, and shows friends your home address |

Prices were checked in December 2026. The server used about 120 MB of memory, so 512 MB is enough.
Most free web hosts do not accept UDP.

## Setting up the server once

1. Make an Ubuntu server in a city near everyone, with your SSH key. If the host has its own firewall, allow **UDP 24680**.
2. Put its address in `game/project.godot`, so friends never type it:
   ```
   [online]
   server_address="race.example.com"
   ```
   A domain name is better than a number, because the server can then move without a new release.
3. Commit, then `row publish`.
4. When the release is ready, `row deploy root@the-address`.

`row deploy` also updates the server later. It restarts the server, so do it between races.

## Releasing a version

`row publish` runs the tests, asks before sending anything, then sends a version tag. GitHub builds Linux, Windows, and Mac and makes the release.

The builds are not signed. Windows shows a warning (More info, then Run anyway). Macs block it until it is allowed in Privacy & Security.

## Later: several people in one boat [Proposed]

Low delay helps, but fair timing matters more. The plan:

- **Judge timing by when a stroke happened, not when it arrived.** Every stroke already can be stamped with the shared clock. Two strokes 30 ms apart count as 30 ms apart, however slow the connections are.
- **Your own oar moves at once.** Only the shared boat's reaction waits.
- **The server moves the shared boat,** because no single player owns it. It already runs Godot, so it can use the same `boat_movement.gd`.
- **Help the crew find the beat.** A drum or call that every game plays at the same moment on the shared clock.
- **The sync bonus comes slightly late,** by about one trip through the server. Playing its sound with the end of the stroke would hide that.

The clock is accurate to about one frame (17 ms), so start with a sync window of 80 ms or more.
**To test first:** two people in one boat, with the pretend bad connection from `tests/slow_network.gd`.
