# Camera recovery and postal puzzles on Windows

The Windows build runs the source at `50d38b7bb18265808d12b84febf624374603251b`. It ships the previously verified opening and two-room post office from `56000ea` together with an update containing the journal and bag changes, two physical mail puzzles and camera save recovery. Copy the whole game directory when moving this build.

## Package identity

| Shipping file | SHA-256 |
| --- | --- |
| DearSomewhere.exe | `d34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562` |
| DearSomewhere.pck | `247383f6e836994de6c55eadf41fcf22b09aa750fc6704999fdb5bef9aaabef5` |
| DearSomewhereUpdate.zip | `aa421bba79deee0ee4121fd8042a2fc23b61a21f06c0bce9d4ecc23f6bdede62` |
| dear_update_mount.gd | `cf184ce44d43ad80a856ee38d046afe0bcb1ddd7c6b6cff1ca2c712c8774df48` |
| override.cfg | `83a91b60ef5a57dde5207e0cf160959dc111765150e7dbe12f7e9683694d1736` |

The application loads the update ZIP at startup through its sibling configuration and mount script. All 13 changed runtime resources matched the published Git bytes after mounting. The unchanged base PCK alone identifies the earlier build.

## Player paths exercised

- On the released Windows executable, clicked Start, skipped the opening film, entered the approved postal scene and clicked Mossner to begin the conversation. Captured the cover, film, room and dialogue from the game window.
- In a separate cold launch of the released executable, opened the camera, deliberately blocked its isolated photo directory, took a picture, pressed Esc and requested a window close. The window stayed open. After the directory became writable, one press of C saved a single readable 1280 × 720 PNG. The application then closed normally.
- Completed the five-day campaign with simulated input in Chinese and English. Both physical puzzles used rendered controls. One checks a forwarding order against its number, effective date and delivery slot. The other reconciles the missing card in front of the recipient.
- All three shared Latest directories and the dated build matched on the five shipping hashes. Each shared executable loaded the intended update when started from an unrelated working directory.

| Packaged check | Assertions passed |
| --- | --- |
| Runtime assets and shaders | 493 |
| Camera recovery across both languages | 42 |
| Close during failed save, Chinese | 10 |
| Close during failed save, English | 10 |
| Close during normal exposure | 6 |
| Album and corrupt print recovery | 66 |
| Exploration photography | 28 |
| Two postal puzzles, Chinese | 35 |
| Two postal puzzles, English | 35 |
| Bag navigation | 34 |
| Five days, Chinese | 959 |
| Five days, English | 1035 |

The assertion total is 2753. Source checks and desktop startup checks are additional. The content and interaction fixtures ran against the shipped PCK and mounted update in the matching Godot 4.7.2 engine. The two desktop sequences used the shipping EXE directly with native Windows messages. All runs used isolated save directories.

## Diagnostics and remaining evidence

The photo review fixture deliberately supplied a corrupt print. The engine logged the expected decode errors and the album recovered. The bilingual puzzle fixtures still report six retained resources at engine shutdown. Broad tests also log existing image import fallback warnings. No fixture reported a script error. The corrected close fixture at `35918db` returned success in each language with an empty failure list.

These checks cover input, rendering, persistence and story progression. Headphone listening, first-time discovery and the emotional impact of Anne’s final scenes still need player feedback.

[Machine-readable checks and package identity](camera-release-20261205/acceptance.json)
