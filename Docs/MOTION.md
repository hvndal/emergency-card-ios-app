# Motion, haptics and sound

**Feel:** a quiet safety app, set up once and rarely reopened, where a misread could hurt. Motion is short,
exact and without bounce. **Motion idea:** a card turned over in your hand.

Values live in `DesignTokens.Motion`: quick 140 ms, standard 240 ms, arrival 340 ms, press scale 0.96.

| Moment | What happens | Timing | Haptic |
| --- | --- | --- | --- |
| Press a button or chip | Shrinks a little, returns | 140 ms | none |
| Pick an allergy, condition, blood type, country | Fills, tick fades in | 140 ms | selection |
| Next setup step | Native push; progress bar slides on | 340 ms | none |
| Card arrives | Fades in from 96% | 340 ms | none |
| Turn the card over | Edge-on, then the QR side | 340 ms | soft impact |
| Drag the card | Leans up to 9°, sheen follows | follows finger | none |
| Card saved, picture saved, label scanned | Tick | 140 ms | success |
| Saving or making the PDF | Spinner in the tapped button; others locked | real wait | none |
| Export fails | Message beside the buttons, no shake | instant | error |
| Delete a card | Asks first | system | warning |
| Illustrations | Hand-drawn "boil" for 2 s, then still | 2 s | none |

**No interface sounds.** The app is used in sensitive moments and already reads the card aloud.

**Opening:** straight to content. No logo animation.

**Reduce Motion:** lean, sheen, press scaling and boil go; the card cross-fades instead of turning; ticks,
spinners and messages stay.

**Not done:** there is no Undo after deleting a medicine or allergy (deleting takes a swipe, then it's gone).
