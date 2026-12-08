# Five-day language consistency

The Windows build uses runtime commit `03c657f03a5269274c6226486dc0a949c9414b3c`. The independently runnable executable and its PCK are in `D:/CodexDeliveries/DearSomewhere-Language-03c657f/`. The PCK SHA-256 is `20ee9406013b597c2a492d77f795e90891a273b0d116954034bacdb3471016cd`. The export comparison read back all 3,676 entries. The named runtime predates later shared-main changes.

## Language and reading

- Both options inside the language menu, automatic resolution and dialogue prompts use the current language. The NPC's bubble and the open conversation can be switched in place.
- Printed matter in the letter studio now resolves copy from the selected language. Chinese advertising headings, shop names, offers, tickets and printed fragments use their Chinese editions. Reopening an older unpainted cutout selects its current edition. The player's handwriting, strokes and painted pixels survive.
- English and Chinese editions of the public notices include headings, rows, captions, registration details, physical hints and availability messages. Both sides of an open record keep their reading state on a language change. When the old paper texture is unavailable, the game draws the supplied stationery.
- The words printed on Xiaoliu’s offer and her reaction to it agree in each language. The reading prompt explains the page keys in the active language. Personal names, established named places, the game title and written initials keep their identities.

## Evidence in the packaged game

| Check | Result | Evidence relative to the release folder |
| --- | --- | --- |
| Live language round trips, printed materials, old drafts, conversations on five days and open observations | 10,006 passed | `QA/locales/trace.log` and the four rendered screenshots in the same folder |
| Chinese five-day input, ending, unsigned deliveries and reload | 1,310 passed | `QA/zh-final/trace.log` |
| English five-day input, ending, unsigned deliveries and reload | 1,334 passed | `QA/en-complete/trace.log` |
| Explicit English values in 48 JSON files under data and modules | 3,308 checked, no Han characters | `QA/catalog-audit.json` |
| Normal Windows executable, isolated player data | Opened the Chinese cover with the mouse, opened Settings, selected English, returned to the English title with Esc and verified the saved language | `QA/native-player.log` and `QA/language-verification.json` |

The packaged coverage includes 678 stationery materials and 17 public observations. The accepted runs contain no engine errors or script errors. Public observations were rendered in both languages. Opaque artwork containing lettering has no exhaustive image-by-image transcription in this pass.

Earlier attempts are kept separately. A headless graphical route crashed, a crowded Windows run exhausted memory, and a run on a full disk could not save its screenshot. Another English run left the framed picture on the gift tray. The accepted English route picked the frame up at its centre and placed it into the box through the two-click interaction. The Chinese route also completed the parcel. Read `zh-final`, `en-complete` and `locales` for the final results.
