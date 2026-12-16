# Pulling files out of DMC5's PAK archives

- `pakx.py <game_dir> <out_dir> <paths.txt>`: extracts the listed paths from `re_chunk_000.pak` and its
  patch paks (newest patch wins). Stdlib only. Deflate entries are written decompressed; zstd entries
  are written as `<path>.zst` (decompress with the `zstandard` package).
- `tex2png.py`: `tex2img(bytes)` decodes the top mip of a `.tex.11` (BC1/2/3/4/5/7, RGBA8) with
  `texture2ddecoder` + Pillow.
- File paths: Ekey's REE.PAK.Tool list `Projects/DMC5_STM_Release.list` (github.com/Ekey/REE.PAK.Tool).
  Hash = murmur3_32 (seed 0xFFFFFFFF) of the UTF-16LE path, lower- and upper-cased.

The tutorial illustrations (Nico's reports) are atlases in `natives/x64/ui/gui/ui7000/tex/ui7000_0N_iam.tex.11`
(1024 x 1024, BC7 sRGB). Style Actions is the top-left cell of `ui7000_04` (0,3)-(318,199).
