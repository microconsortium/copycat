# Brand

The copycat logo: a kitten and its three copies. The copies are tiles with ears, and they peek at the original. The
kitten is the template, the copies are its projects.

The logo follows version 3.1 of the microconsortium design system. It has tiles on a grid, square corners and 45° cuts.

The name is always one lowercase word: "copycat". Titles and the start of a sentence are no exception. With the
organization, it is "copycat by microconsortium". The titles, alt text and metadata of these files carry it.

## Files

| File | Use |
| --- | --- |
| `svg/copycat-logo.svg`, `svg/copycat-logo-dark.svg` | The logo: the mark with the wordmark, for light and dark grounds |
| `svg/copycat-logo-mono.svg`, `svg/copycat-mark-mono.svg` | One color, from `currentColor`; all eyes are cut out |
| `svg/copycat-mark.svg`, `svg/copycat-mark-dark.svg` | The mark alone |
| `svg/copycat-mark-square*.svg` | The kitten with two copies, for a square under 48 px |
| `svg/copycat-glass.svg`, `svg/copycat-glass-dark.svg` | The kitten behind glass copies, from 48 px |
| `svg/copycat-glass-avatar.svg` | The same on an `ink` plate, for the avatar and app icons |
| `svg/copycat-mark-20.svg`, `-24`, `-32` and their `-dark` | The mark redrawn on whole pixels for 20, 24 and 32 px |
| `svg/copycat-favicon.svg`, `favicon.ico` | The favicon on a 16 px grid |
| `svg/copycat-mark-animated.svg` and its `-dark` | The reveal; it stands still under `prefers-reduced-motion` |
| `svg/copycat-readme-banner.svg` | The README banner, for light and dark themes |
| `svg/copycat-construction.svg` | The grid of the mark |
| `png/apple-touch-icon.png` | iOS home screen, 180 px |
| `png/icon-192.png`, `png/icon-512.png`, `png/icon-maskable-512.png` | Web app icons, the glass kitten on a plate |
| `png/gitlab-avatar-192.png` | The project avatar on GitLab, the glass kitten |
| `png/social-1280x640.png`, `png/og-1200x630.png` | Social and Open Graph cards, with the kitten in tiles |
| `png/copycat-logo*.png`, `png/copycat-mark*-512.png` | For places that take no SVG |

The SVG favicon turns light in a dark browser theme. The banner has its own dark ground, the kitten in tiles and the
member band.

## Mark

- **Grid**: the tile is 20 units, the gap 0.2 of a tile.
- **Head**: two tiles and a gap wide, 1.4 tiles tall. 45° cuts make its ears.
- **Copies**: each fills a tile. Its ears are a quarter of a tile, cut like those of the head.
- **Gaze**: the copies look up at the kitten, and it looks at you. The side ones turn their eyes to the middle.
- **Space**: keep one tile clear around the mark. The mark takes at most a fifth of the frame height.
- **Never**: outline, shadow, rotate or stretch the mark. No copy takes a color outside the palette, looks away or
  loses its ears.

## Colors

| Token | Color |
| --- | --- |
| `ink` | `#161513`, on a dark ground `#f8f6f4` |
| `lime` | `#beec6b` |
| `teal` | `#3dc2b3` |
| `cobalt` | `#2f5bff` |

The copies are three of the five equal members of the system. `ochre` and `berry` stay out of the mark. There is no
gradient inside it.

On a dark ground, the kitten is light. Its eyes take the color of the ground. The copies look the same on both grounds:
their eyes are `ink`, and white on `cobalt`.

In color, the mark reads on white and on `bg`, since lime holds by hue. In grayscale and in print, use the one-color
mark.

## Logo

- **Wordmark**: `copycat` in Onest 650, as outlines. The tracking is −3 %.
- **Size**: the mark is 1.2 times the font size. The gap is 0.4 of the mark.
- **Header**: it never shows the wordmark without the mark.

Onest is under the SIL Open Font License 1.1.

## Small sizes

| Size | Use |
| --- | --- |
| 16 px | the favicon, and only there: the copies keep their ears without eyes |
| 20 to 32 px | the pixel marks, eyes included |
| avatars and app icons under 48 px | the flat square mark on an `ink` plate |
| avatars and app icons from 48 px | the glass kitten |

## Glass

Only the copies are glass. The kitten behind them and all eyes stay matte. Glass never replaces the logo.

The cast scene, `KitScene` of the design system, is for presentations. No file here has it.

## Motion

The copies grow from left to right in 600 ms, the `duration-reveal` of the system. Then the kitten peeks out and blinks
once. The copies repeat the blink one by one.

The curve is `ease-out`, with no overshoot. The reveal is the one staged motion of a page.

## Banner and cards

- **Ground**: `#0c0c0b`, the dark `bg` of the system, with no texture.
- **Picture**: the kitten and its copies stand on the right, in tiles.
- **Member band**: five members in hard steps from left to right, never a smooth gradient. It runs along the foot alone.
- **Command**: a bar with a radius of 20 px and no band under it.
- **Titles of the cards**: Onest 450. The facts above them are in Onest too, with no capitals.
