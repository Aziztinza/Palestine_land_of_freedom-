# 3D Visual Asset Pipeline

## Installed asset sources

### Characters — Quaternius Universal Base Characters (Standard)
- Male and female humanoid base meshes, humanoid skeletons, textures and normal/roughness maps.
- Official source: https://quaternius.com/packs/universalbasecharacters.html
- License: CC0 1.0 Universal. The license file is saved as `assets/characters/QUATERNIUS-LICENSE.txt`.
- The models are animation-ready, not photorealistic scans. The player receives procedural upper-arm and thigh locomotion motion; Amina retains her traditional head covering.

### Environment — Poly Haven
- `tree_small_02`: scanned/photoreal tree model.
- `boulder_01`: weathered scanned boulder model.
- Official sources: https://polyhaven.com/models and https://polyhaven.com/a/boulder_01
- License: CC0. Model files are resolved from the official Poly Haven API at install time.

## Install

Run from the repository root in PowerShell:

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\install_visual_assets.ps1
```

Then open the project in Godot 4.3 and let the editor import the glTF assets. The game automatically uses imported tree/rock models when present and retains procedural fallbacks if assets have not been installed.

## Important quality note

The Quaternius humanoids are optimized stylized game characters, not photorealistic humans. Their skeletons are real rigged skeletons, but the current walk cycle is procedural and limited to arm/thigh swing. Full authored animation clips, custom Palestinian clothing, and a photorealistic olive-tree model remain future art tasks. Poly Haven models are real scanned assets; use their 1K/2K downloads for mobile performance.
