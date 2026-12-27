# Spirit Swarm: Elemental Harvest

A portrait swarm game for iPhone, iOS 17 or later, in Swift and SpriteKit. Everything works offline: there is no server, no account and no cloud sync.

**Status:** prototype. See [What was checked](#what-was-checked) before you rely on it. **It has not run on a real iPhone.**

## Open it

1. Open `SpiritSwarm.xcodeproj` in Xcode 26. The first time, Xcode downloads Google's ad package, so the Mac needs a connection once.
2. Choose the target **SpiritSwarm**, then **Signing & Capabilities**, and pick your team. Change `com.example.spiritswarm` to your own bundle ID.
3. Choose an iPhone or a simulator and press Command-R. Command-U runs the tests.

`Web/index.html` is the same game for a browser, for quick playtests without a Mac.

## How it plays

One finger does everything. **Dragging** steers. **Holding** gathers the swarm, and **letting go** spreads it.

| Mechanic | What happens |
| --- | --- |
| Form shifting | Each pair of gates offers two forms. The same form again raises it, up to level 3. Another form starts at level 1. |
| Air | **Wind blade:** flies ahead and cuts every foe in its way. Also more spirits, a faster walk, and it slips from some blasts. |
| Fire | **Ember:** flies in an arc, bursts among foes and leaves burning ground. Best against barricades. |
| Earth | **Stone ward:** a ring that throws foes back, breaks spells and raised arms, and renews the armor of each spirit. Best against brutes. |
| Lightning | **Chain bolt:** leaps from foe to foe and holds each one for 0.6 seconds. Also a stronger Spirit Link. |
| Soul Harvest | Fallen foes leave sparks. The swarm absorbs them in the middle of the fight and grows. A spread swarm reaches further. |
| Spirit Link | A gathered swarm of 10 or more ties itself together while there is something to cut: it cuts roots and hurts every foe it touches. The link runs out and comes back faster while the swarm is spread. |
| Ritual Assault | The swarm charges the seal in front of the shrine by itself. One large bar shows the seal, one clock counts down 24 seconds. Every spirit strikes, fire strikes the seal 1.3 times as hard, and the Spirit Link tears at it. The player steers out of the shrine's rings. The seal cracks at each third, which clears the small foes around it and stops the shrine for a moment. It breaks and the shrine is free, or the time runs out and the run is lost. There is no third way. |

A sign beside a strength bar shows the form that hurts it most. Barricades crack and burn as they lose strength. Once nothing is left on the path, the swarm runs to the shrine. Two arrows over a gate mean that it raises the present form. During a run the screen shows only the number of spirits, one dot for each level, the way and the pause button. The bar of the Spirit Link appears while it matters. Hints are signs without words. Each one shows once, for two seconds.

Every gate also answers at once, and the game stands still for 0.07 seconds so it is felt (`GameConfig.answer`, rules in `Swarm+Powers`, bodies and shake in `Effects`):

| Gate | The swarm | What stands ahead |
| --- | --- | --- |
| Air | stretches into an arrow and shoots ahead | is blown back and aside |
| Fire | bursts apart and swells | gets three embers, one of them for the planks |
| Earth | hops, lands flat as one block | is thrown back by a wedge of breaking ground, planks crack |
| Lightning | jumps apart in a zigzag and crackles for a second | stands still for 1.2 seconds, arcs run over the planks and along the railing |

The great attack of a form comes by itself every 1.2 to 3.4 seconds, as soon as something is in reach. More spirits and higher levels make it stronger (`GameConfig.power`, rules in `Swarm+Powers`). Each form also has its own spirit shape, gate, sign, single strike and sound.

There are five stages. After them the path starts again with more corruption, without an end.

## Where things are

| Folder | Content |
| --- | --- |
| `Sources/Core` | The rules, without any drawing: `Swarm`, the pilot of the menu and the tests, the saved `Profile` |
| `Sources/Config` | All numbers (`GameConfig`), stages, shop items, colors |
| `Sources/Rendering` | SpriteKit: camera, sprite pools, world, effects |
| `Sources/App`, `Sources/UI` | Scene, touch, model, SwiftUI menus and numbers inside the safe area |
| `Sources/Services` | Ads, store, reminders |
| `Sources/Audio` | Sounds, computed at the start |
| `Web/src`, `Tools` | The browser version and the scripts that make the files below |

**Pooling:** sprites and pop-up numbers come from pools that are used again in every frame. Pictures share one atlas, apart from the stones of the bridge and the six layers of the backdrop. The limits are 120 spirits, 130 short effects, 12 numbers and 12 sound voices, with at most 3 new sounds per frame.

**Feedback never changes the rules.** `Effects`, `HitWatch` and `WorldNode` only look at the swarm. A heavy hit holds the game for up to 0.13 seconds between two steps of the rules, so the recorded runs stay the same.

| File in `Sources/Rendering` | Draws |
| --- | --- |
| `Backdrop` | Six layers cut from EmirHAN's painting (sky, woods, torii, shrine, two sakura islands), mist, petals, embers, dark edges |
| `WorldNode+Bridge` | Floor tiled from `bridge.png` in pooled strips with real perspective, railing, lanterns. `PathCamera` holds the one curve of depth for everything on the bridge |
| `WorldNode+Swarm` | Spirits, trails and light of each form, the great attacks, Spirit Link, flying sparks |
| `WorldNode` | Gates (blue is Air, gold is Earth, red is Fire, purple is Lightning, all painted by EmirHAN; the older drawn `gate-lightning` stays in the atlas unused), barricades, foes, ritual, short effects |
| `HitWatch` | What lights up when it is hit, and the numbers |

After a change in `Web/src`, run what applies: `python3 Tools/build-web.py` (browser page), `python3 Tools/make-strings.py` (words), `python3 Tools/cut-backdrop.py` (cuts the backdrop layers from `Tools/backdrop/shrine-ground.png`), `python3 Tools/cut-gates.py` (cuts the four gates from EmirHAN's paintings in `Tools/gates`), `node Tools/export-art.js` (all other pictures, except `bridge.png`: that one is EmirHAN's own and is never overwritten; `Web/src/bridge.jpg` is its smaller copy for the browser), `node Tools/record-runs.js` (runs for the tests). Rules and numbers must be changed in Swift and in `Web/src/rules.js` alike.

## Purchases, ads and reminders

**Money in the game.** Essence is earned by playing and buys upgrades and some looks. Gems are only bought, never earned, and buy the other looks. Looks never change the rules.

**Store (StoreKit 2).** Two bundles and Remove Ads are bought once and can be restored with **Restore Purchases** in the shop and in the settings. Three gem packs can be bought again and again. In Xcode, `Config/SpiritSwarm.storekit` sells for pretend. A debug build that finds no products uses its own test store.

**Ads (AdMob).** While the ad unit IDs are empty, debug builds show a test card and release builds show no ads. Launch with `-googleAds YES` to try Google's public test ads.

- Videos that the player chooses: call the spirits back once per run, or double the essence of a run.
- Short ads: only from a result to the next stage or the menu, after at least 2 runs and 3 minutes. Never during a run and never before **Try again** or **Restart**. Remove Ads turns them off. Chosen videos stay.
- No connection, no ad or a failed ad never holds up the game.

**Reminders.** Two local notifications, after one and after three days without playing, never at night. Opening or leaving the game plans them anew, so they never pile up. The game asks once, after the first freed shrine, and never at the first launch. The switch is in the settings.

## Go live

1. **App Store Connect:** sign the Paid Apps Agreement, create the app with your bundle ID, and create six products with your prefix: `foxfire`, `moonlit`, `noads` (non-consumable), `gems300`, `gems800`, `gems2000` (consumable).
2. **AdMob:** create the app, one interstitial unit and one rewarded unit. Set up the consent message under Privacy & messaging.
3. **`Config/Info.plist`:** set `GADApplicationIdentifier`, `InterstitialAdUnitID`, `RewardedAdUnitID` and `ProductPrefix`. Use the same prefix in `Config/SpiritSwarm.storekit`.
4. **App privacy** in App Store Connect: AdMob collects data, so follow Google's page on App Store data disclosure. The app does not ask to track.

## What was checked

| | |
| --- | --- |
| Browser version | Played through by script: menus, shop, a won and a lost run, drag, keys, pause. English and Turkish. |
| Balance | Simulated players only. No person has judged the difficulty yet. |
| Build | The unsigned release build for iPhone passes in Xcode 26 on GitHub's Macs. |
| Tests | 49 of 50 pass on macOS 15 (commit 52955c5). The other one, `testBuyingRestoringAndRefunding`, uses Apple's test store and hung there. It passed on macOS 26 in the build before (commit fe4f29e, 45 of 45); the newest commit got no macOS 26 machine. The cause is not proven, so check purchases with a sandbox account before release. |
| Same rules as the browser | 16 recorded runs from the browser version end the same in Swift (part of the tests). |
| Simulator | Pictures of the menus and of scripted runs on an iPhone 17 Pro Max and an iPhone SE, in English and Turkish. Nobody has steered it by touch there. |
| Real iPhone | **Not done.** Open: touch, frame rate with a full swarm, sound, vibration, notifications, real purchases, real ads |
