# Character and Environment Asset Pipeline

## Current asset decision

The prototype uses Quaternius Universal Base Characters (Standard) as **rigged, stylized game-ready placeholders**. They are not photorealistic humans and the Standard pack does not itself provide a complete set of finished character animation clips.

- Official pack: https://quaternius.com/packs/universalbasecharacters.html
- Official download: https://quaternius.itch.io/universal-base-characters
- License stated by the publisher: CC0 1.0 Universal
- Formats include glTF; the humanoid rig is intended for animation retargeting.
- Keep the original license file with the downloaded assets.

The environment installer currently targets Poly Haven's `tree_small_02` and `boulder_01` models. These are scanned environment assets; preserve the source/license records alongside the imported files.

## Animation upgrade

The player controller now searches an imported character scene for an `AnimationPlayer` and detects clips by name. Recognized keyword groups are:

| State | Recognized name fragments |
|---|---|
| Idle | idle, stand, breath |
| Walk | walk, walking |
| Run | run, jog, sprint |
| Jump | jump, fall, air |
| Interact (reserved) | talk, wave, gesture, interact |

When a matching clip exists, the controller plays it with a short crossfade. If the imported model has no matching clip, the controller retains the procedural movement fallback. This makes the project compatible with animation-ready character scenes, but it does **not** create animation clips or retarget a separate animation pack automatically.

### Recommended animation source

- Quaternius Universal Animation Library: https://quaternius.com/
- Godot Asset Library listing: https://store.godotengine.org/asset/quaternius/universal-animation-library/
- The publisher describes 120+ retargetable humanoid animations and a CC0 license. Verify the license file included with the exact downloaded version before shipping.
- The animation library is a separate download; it is **not installed** by `install_visual_assets.ps1`.

### Integration still required for a full animation system

1. Download the animation library and preserve its license.
2. Import the animation scenes in Godot.
3. Retarget the required clips to the exact player skeleton; do not assume bone names match across packs.
4. Ensure the final character scene exposes the clips through an `AnimationPlayer`.
5. Use names containing the recognized fragments above, or update the keyword map in `scripts/player.gd`.
6. Add a proper `AnimationTree` state machine and blend spaces when the final clips are available.
7. The player now requests the `interact` clip for 1.35 seconds when dialogue with Amina begins. If no matching clip exists, the controller safely falls back to its procedural animation.
8. Test idle, walk, run, jump, landing, and interaction in the actual project scene.

## Character quality gate

Do not mark a character as final until all of these pass:

- Correct scale, forward axis, ground contact, and neutral pose.
- No visible mesh deformation during the required clips.
- Feet remain close to the ground during idle and locomotion.
- Clothing and head coverings are separate, properly weighted meshes where appropriate.
- Materials use appropriate base-colour, normal, and roughness maps.
- Polygon count and texture sizes are suitable for the target device.
- The source URL and exact license file are recorded.

## Environment quality gate

- Verify imported tree and rock scenes load without missing textures.
- Add collision only where gameplay requires it.
- Use LODs and sensible texture sizes for mobile.
- Avoid placing dense high-poly assets in every visible area.
- Compare imported assets against the procedural fallback before removing the fallback.

## Honest project status

The repository contains an installer, runtime fallbacks, and animation-clip detection in the player controller. The character pack and separate animation library are external downloads; their presence in the repository has not been verified. Retargeting, an AnimationTree state machine, final character art, and visual playtesting remain outstanding. The dialogue event is now connected to the optional interaction clip, but the clip itself is only visible if the imported character asset provides a matching animation. Headless import tests cannot confirm visual quality.
