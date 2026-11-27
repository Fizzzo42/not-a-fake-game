# What makes gate runners feel good (v2 research notes, Nov 2026)

Sources: PocketGamer.biz "how to make a successful gate runner", AppiReview Count Masters review,
Abtach "Crowd Race 3D formula", FreePlay/Unity case study, Count Masters teardown (teletype).

- **Instant payoff, exaggerated**: a x5 gate must visibly balloon the crowd *now* (spawn burst, sound, counter punch).
  Make transformations hard to miss.
- **The arithmetic is the game**: with 3 runners +10 beats x3; with 20, x3 wins. Gates should be chosen so the
  "obvious" one is sometimes the trap. Finale (boss/castle) gives every gate a purpose.
- **Near-miss / last-chance**: a bonus right before the boss ("could still get +80") keeps hope alive to the end.
- **Short sessions**: ~30 s levels, no loading, win screen -> next level instantly. Several levels per sitting.
- **Onboarding**: first 3-5 runs nearly fail-proof, then add hazards one at a time.
- **Audio is half the juice**: collect blips, booming clash thud, triumphant jingle.
- **Meta loop**: start-crowd / income upgrades, cosmetics, frequent small unlocks; daily reward; streaks.
- **Minimal UI**: count, coins, progress only. One finger.

## Applied in v2
Auto profile + tap-to-play, auto NEXT, upgrades on result screen, chest every 3 wins, daily gift, win-streak
coin multiplier, unlock progress bar, pitch-rising gate sounds, hit-stop + FOV kick + slow-mo boss kill,
confetti/coin fly, trap gates (obvious-looking but worse), last-chance barrels before bosses, harder tuning.
