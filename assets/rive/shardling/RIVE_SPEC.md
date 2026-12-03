# Shardling — Rive rig spec

The mascot, its motion language and the exact state machine the app calls into.

- **Art source:** [`shardling.svg`](./shardling.svg) (400 × 400, every part is a named group)
- **Previews:** [`preview-moods.png`](./preview-moods.png) (all six faces) · [`preview-celebrate.png`](./preview-celebrate.png) (mid-hop)
- **Runtime today:** `lib/widgets/shard_mascot.dart` — a pure Flutter canvas implementation of this spec, so the mascot works on every platform with zero dependencies
- **Runtime target:** an exported `assets/rive/shardling.riv` that replaces the painter without touching any call site

Why both: Rive `.riv` files are authored in the Rive editor (GUI). The painter *is* the spec implemented in code, the SVG is the artboard you import, and this document is the rig. Build the file, drop it in `assets/rive/`, and swap one widget.

---

## 1. File setup

1. Open [rive.app](https://rive.app) → **New file**.
2. **Import `shardling.svg`** (drag it onto the artboard).
3. Rename the imported groups to the layer names below (Rive keeps `<g id>` when it can).
4. Artboard **`Shardling`**, 400 × 400, fits `contain`, background transparent.
5. Export → **Runtime: Flutter** → `shardling.riv` → `assets/rive/shardling.riv`.

`assets/rive/` is already declared in `pubspec.yaml`, so a dropped file is bundled on the next `flutter pub get` / run.

---

## 2. Layer hierarchy (import order = paint order)

```
Shardling (artboard)
├─ shadow              ellipse, blur, opacity 30%
├─ feet
│  ├─ foot_left
│  └─ foot_right
├─ arms
│  ├─ arm_left         (bone: shoulder_l)
│  └─ arm_right        (bone: shoulder_r)
├─ body                (bone: hip → torso)
│  ├─ body_shape       gradient FFA67A → F3784B → C24E2B
│  ├─ rim_light        white 20%, upper-left
│  └─ bounce_light     #FFD9A8 22%, lower-right
├─ cheeks              blur 6 (face group, moves with head)
├─ face                (bone: head)
│  ├─ eyes
│  │  ├─ eye_left  → pupil_left  (bone: pupil_l)
│  │  └─ eye_right → pupil_right (bone: pupil_r)
│  ├─ brows
│  └─ mouth
└─ antenna             (bone: antenna_01 → antenna_02)
   ├─ antenna_stem
   └─ antenna_spark    (bone: spark)
```

**Bones (optional but recommended).** Rive needs bones only for the secondary motion that the painter does procedurally:

| Bone | Parent | Pivot | Used for |
| --- | --- | --- | --- |
| `hip` | root | 200, 330 | squash & stretch (scale X/Y around the feet) |
| `torso` | hip | 200, 200 | head bob, sway |
| `head` | torso | 200, 180 | mood tilts |
| `shoulder_r` | torso | 292, 236 | flipper lift on celebrate |
| `shoulder_l` | torso | 108, 238 | counter-lift |
| `pupil_l` / `pupil_r` | head | 164/236, 192 | eye tracking |
| `antenna_01` | head | 200, 90 | sway |
| `spark` | antenna_01 | 200, 46 | spin + pulse |

Squash & stretch without bones: scale the whole `body` group about (200, 342) in the state machine animations. Pivot must stay on the ground or the character will float.

---

## 3. State machine

Name: **`Shardling`**

### Inputs

| Name | Type | Default | Fired by |
| --- | --- | --- | --- |
| `isListening` | Boolean | false | mic is open |
| `isThinking` | Boolean | false | models are streaming/routing |
| `isTalking` | Boolean | false | first token received |
| `isSad` | Boolean | false | error / no model selected |
| `tap` | Trigger | — | user taps the mascot |
| `celebrate` | Trigger | — | answer completed |

`idle` is the default state (no input set).

### States → animations

| State | Animation | Loops |
| --- | --- | --- |
| Idle | `Idle` | 3.4 s loop |
| Listening | `Listening` | 2 s loop |
| Thinking | `Thinking` | 2 s loop |
| Talking | `Talking` | 0.75 s loop |
| Happy | `Celebrate` | 1.2 s, exit → Idle |
| Sad | `Sad` | 2 s loop |

### Transitions

| From | To | Condition | Exit time | Blend |
| --- | --- | --- | --- | --- |
| Any | Listening | `isListening` | — | 120 ms |
| Any | Thinking | `isThinking` | — | 160 ms |
| Any | Talking | `isTalking` | — | 100 ms |
| Any | Happy | `celebrate` | — | 80 ms |
| Any | Sad | `isSad` | — | 200 ms |
| Any | Idle | none of the booleans | — | 200 ms |
| Idle / Thinking / Sad | Happy | `tap` | — | 80 ms |
| Happy | Idle | exit time 100% | 1.2 s | 220 ms |

Boolean priority: `isSad` > `isThinking` > `isTalking` > `isListening` > idle. Keep the "to Idle" transition last; Rive evaluates in list order.

---

## 4. Timelines (exact motion)

The Duolingo rules applied here: **anticipate → overshoot → settle**, never linear, always keep the eyes alive, and let one small thing (spark, arm, cheek) lag behind the body.

### `Idle` — 3.4 s, loop
| Target | Property | Keyframes |
| --- | --- | --- |
| `hip` | scale X / Y | 100% / 100% → 99.4% / 101.2% @ 1.7 s → 100% / 100% @ 3.4 s (ease-in-out) |
| `torso` | rotation | −1.2° @ 0 s → +1.2° @ 1.7 s → −1.2° @ 3.4 s |
| `spark` | rotation | 0° → 36° @ 3.4 s (linear is fine here) |
| `spark` | scale | 100% → 106% @ 1.1 s → 100% @ 2.2 s |
| `antenna_01` | rotation | −2° @ 0.6 s → +2° @ 2.3 s |
| eyes | scale Y (blink) | 100% → 5% @ 1.58 s → 100% @ 1.72 s; again 100% → 5% @ 4.1 s? No — keep the loop at 3.4 s, so bake **one** blink at 1.58 s and let the state machine re-randomise the loop start |
| `pupil_l/r` | translation | ±5 px toward the pointer (also driven by an input, see §5) |

### `Listening` — 2 s
Idle, plus: eyes scale 106%, pupil offset −2 px Y, spark scale 110% → 120% → 110%, brows +3 px up, mouth = tiny "o" (5 px).

### `Thinking` — 2 s
Eyes look up-left (pupil −6, −6), pupil scale 92%, spark spins 0° → 360° per loop, brows asymmetric (left down 3 px, right up 3 px), mouth 8 px o, torso tilts −3°, one slow blink at 0.9 s.

### `Talking` — 0.75 s
Mouth open 4 → 14 → 5 → 12 → 4 px (3 flaps), head bob 1.5 px up on each flap, spark pulse 100% → 108%.

### `Tap` / `Celebrate` — 0.88 s hop + 1.2 s sparkles
| Beat | Time | Motion |
| --- | --- | --- |
| Anticipation | 0–0.14 s | hip scale Y 100% → 88%, X 100% → 107% |
| Air | 0.14–0.65 s | translate Y 0 → −48 px → 0, scale Y 100% → 103.5% |
| Land | 0.65–0.88 s | scale Y 100% → 92% → 100% (ease-out-back), X inverse |
| Arm | 0.88 s | both flippers lift 18 px (SVG units) with ±12.6° rotate, scale 112%, eased `sin(πt)` |
| Sparkles | 1.2 s | 5 stars scale 0 → 100% → 0%, opacity 0 → 90% → 0, offset radially |

### `Sad`
Brows angled up-inward, mouth frown, pupils down 4 px, spark 70% scale and desaturated to `#D6A23A`, hip scale Y 98%.

---

## 5. Wiring it into Flutter

The call site always looks like this — swap the painter for the Rive widget when the file exists:

```dart
ShardMascotBanner(
  isDark: isDark,
  size: isDesktop ? 164 : 138,
  mood: provider.isGenerating ? MascotMood.thinking : MascotMood.idle,
)
```

With `rive: ^0.13.x` (the `StateMachineController` API):

```dart
import 'package:rive/rive.dart' as rive;

class RiveShardling extends StatefulWidget {
  const RiveShardling({super.key, required this.mood, this.size = 160});
  final MascotMood mood;
  final double size;
  @override
  State<RiveShardling> createState() => _RiveShardlingState();
}

class _RiveShardlingState extends State<RiveShardling> {
  rive.Artboard? _artboard;
  rive.StateMachineController? _sm;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final file = await rive.File.asset('assets/rive/shardling.riv');
    final artboard = file.artboardByName('Shardling') ?? file.mainArtboard;
    final sm = rive.StateMachineController.fromArtboard(artboard, 'Shardling');
    if (sm == null) return;
    artboard.addController(sm);
    if (mounted) {
      setState(() {
        _artboard = artboard;
        _sm = sm;
      });
      _apply(widget.mood);
    }
  }

  void _apply(MascotMood mood) {
    final sm = _sm;
    if (sm == null) return;
    sm.findInput<bool>('isThinking')?.value = mood == MascotMood.thinking;
    sm.findInput<bool>('isTalking')?.value = mood == MascotMood.talking;
    sm.findInput<bool>('isListening')?.value = mood == MascotMood.listening;
    sm.findInput<bool>('isSad')?.value = mood == MascotMood.sad;
    if (mood == MascotMood.happy) {
      (sm.findInput<bool>('celebrate') as rive.SMITrigger?)?.fire();
    }
  }

  @override
  void didUpdateWidget(covariant RiveShardling old) {
    super.didUpdateWidget(old);
    if (old.mood != widget.mood) _apply(widget.mood);
  }

  @override
  void dispose() {
    _sm?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final artboard = _artboard;
    if (artboard == null) {
      // Graceful fallback until the .riv lands in assets/rive/.
      return ShardMascot(size: widget.size, mood: widget.mood);
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        (_sm?.findInput<bool>('tap') as rive.SMITrigger?)?.fire();
      },
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: rive.Rive(
          artboard: artboard,
          fit: rive.BoxFit.contain,
        ),
      ),
    );
  }
}
```

Notes:

- On **rive 0.14+** the widget/controller API changed (`RiveWidgetController` / `RiveWidget`, inputs reached through `controller.stateMachine`). The state machine and input names above are unchanged; only the loader differs.
- For **pointer-following eyes**, add a Number input `lookX` / `lookY` (−1…1) and drive `pupil_l/r` translation with those. The painter already does this, so it is the one feature Rive needs help with.
- Keep the painter as the fallback: it makes the app resilient if the `.riv` is missing or fails to load, and it documents the intended motion frame-by-frame.
- Haptics live in the Dart layer, not in Rive (`HapticFeedback.selectionClick()` on tap).

---

## 6. Rebuilding the `.riv` checklist

- [ ] Import `shardling.svg`, confirm every `<g id>` became a named group.
- [ ] Add the bones from §2, parent/weight as listed.
- [ ] Build the 6 timelines (§4) with the exact timings.
- [ ] Add the `Shardling` state machine + 6 inputs + transitions (§3).
- [ ] Test each transition in Rive's state machine preview at 400 × 400.
- [ ] Export `shardling.riv` to `assets/rive/`.
- [ ] Swap `ShardMascot` → `RiveShardling` in `ShardMascotBanner`; delete nothing else.
