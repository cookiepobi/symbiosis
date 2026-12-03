# Web and mobile optimized release — 2026-12-04

- Godot release export, Compatibility renderer, existing gameplay and assets preserved.
- Lossless gzip transport for each PCK segment and WebAssembly. Browser decompresses
  streams directly; older browsers retain the original uncompressed download path.
- Generated engine loader has an explicit integration assertion for Godot upgrades.
- Desktop rendering density capped at 2; mobile at 1.5. UI content scale uses the same
  density so layout, touch coordinates and readable UI sizes are preserved.
- Viewport follows window resize and portrait/landscape changes without changing FOV.
- Content-versioned engine script and PCK segments prevent stale deployment mixing.

Measured payload (PCK + WASM): 312,919,754 -> 275,102,351 bytes, 12.1% reduction.
This measures transfer size, not device FPS or total startup time. GPU cost on a DPR 3
phone falls from 9 to 2.25 rendered pixels per CSS pixel (75% fewer pixels); actual FPS
depends on device and scene. Data still expands to its original size in memory.

Validation: 92/92 Godot tests; exported loader JavaScript syntax; gzip roundtrip
SHA-256 and length checks; actual desktop/mobile browser startup and console review.
The original PCK/WASM remains published for browsers without DecompressionStream.
