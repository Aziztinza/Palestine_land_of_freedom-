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

For a proper locomotion system, use a compatible humanoid animation set rather than relying on the prototype's four-bone procedural swing.

- Quaternius Universal Animation Library: https://quaternius.com/
- Godot Asset Library listing: https://store.godotengine.org/asset/quaternius/universal-animation-library/
- The publisher describes 120+ retargetable humanoid animations and a CC0 license. Verify the license file included with the exact downloaded version before shipping.
- The animation library is a separate download; it is **not installed** by `install_visual_assets.ps1`.

### Required animation states

| State | Required clip | Transition |
|---|---|---|
| Idle | Idle / standing | Default |
| Walk | Walk cycle | Ground speed above 0.15 |
| Run | Jog / sprint | Run input and ground speed |
| Jump | Jump start / loop / land | Airborne |
| Interact | Gesture / talk | Interaction event |

### Godot integration requirements

1. Import the character and animation glTF files in Godot.
2. Confirm the skeleton hierarchy and humanoid bone mapping in the imported scenes.
3. Retarget clips to the character skeleton; do not assume bone names match across packs.
4. Create an `AnimationTree` with an `AnimationNodeStateMachine` for the states above.
5. Blend locomotion using horizontal movement speed; keep jump transitions driven by floor state.
6. Keep the existing `CharacterBody3D` collision capsule independent from the visual rig.
7. Test idle, walk, run, jump, landing, and interaction in the actual project scene.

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

The repository contains an installer and runtime fallbacks. This document does not mean the external assets or animation library are already present in the repository. After downloading and importing them, update the asset register and run the Godot validation workflow. A visual playtest is still required; headless import tests cannot confirm visual quality.
