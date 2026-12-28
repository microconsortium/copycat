# Brand

The kit logo: a kitten peeks out from behind three tiles. kit means a set of tools, and a kitten.

The logo follows version 3.0 of the microconsortium design system. It has tiles on a grid, square corners and a 45° cut.

The name is always lowercase, "kit", like microconsortium. This holds in titles and at the start of a sentence too. With
the organization, it is "kit by microconsortium". The titles, alt text and metadata of these files carry it.

## Files

| File | Use |
| --- | --- |
| `svg/kit-logo.svg`, `svg/kit-logo-dark.svg` | The logo: the mark with the wordmark, for light and dark grounds |
| `svg/kit-logo-mono.svg`, `svg/kit-mark-mono.svg` | One color, from `currentColor`; the eyes are cut out |
| `svg/kit-mark.svg`, `svg/kit-mark-dark.svg` | The mark alone |
| `svg/kit-mark-square*.svg` | The mark on two tiles, for a square under 48 px |
| `svg/kit-glass.svg`, `svg/kit-glass-dark.svg` | The kitten behind glass tiles, from 48 px |
| `svg/kit-glass-avatar.svg` | The same on an `ink` plate, for the avatar and app icons |
| `svg/kit-mark-20.svg`, `-24`, `-32` and their `-dark` | The mark redrawn on whole pixels for 20, 24 and 32 px |
| `svg/kit-favicon.svg`, `favicon.ico` | The favicon on a 16 px grid |
| `svg/kit-mark-animated.svg` and its `-dark` | The reveal; it stands still under `prefers-reduced-motion` |
| `svg/kit-readme-banner.svg` | The README banner, for light and dark themes |
| `svg/kit-construction.svg` | The grid of the mark |
| `png/apple-touch-icon.png` | iOS home screen, 180 px |
| `png/icon-192.png`, `png/icon-512.png`, `png/icon-maskable-512.png` | Web app icons, the glass kitten on a plate |
| `png/gitlab-avatar-192.png` | The project avatar on GitLab, the glass kitten |
| `png/social-1280x640.png`, `png/og-1200x630.png` | Social and Open Graph cards, with the kitten in tiles |
| `png/kit-logo*.png`, `png/kit-mark*-512.png` | For places that take no SVG |

The SVG favicon turns light in a dark browser theme. The banner has its own dark ground, the glass scene and the member
band.

## Mark

- **Grid**: the tile is 20 units, the gap 0.2 of a tile.
- **Cut**: only the last tile has one, 45° and 0.3 of a tile.
- **Head**: two tiles and a gap wide, 1.4 tiles tall. 45° cuts make its ears.
- **Space**: keep one tile clear around the mark. The mark takes at most a fifth of the frame height.
- **Never**: outline, shadow, rotate or stretch the mark. No tile takes a color outside the palette.

## Colors

| Token | Color |
| --- | --- |
| `ink` | `#161513`, on a dark ground `#f8f6f4` |
| `lime` | `#beec6b` |
| `teal` | `#3dc2b3` |
| `cobalt` | `#2f5bff` |

The tiles are three of the five equal members of the system. `ochre` and `berry` stay out of the mark. There is no
gradient inside it.

On a dark ground, the kitten is light. Its eyes take the color of the ground.

In color, the mark reads on white and on `bg`, since lime holds by hue. In grayscale and in print, use the one-color
mark.

## Logo

- **Wordmark**: `kit` in Onest 650, as outlines. The tracking is −3 %, and the pair `ki` has 16 more units.
- **Dot**: the dot of the `i` is a square tile.
- **Size**: the mark is 1.2 times the font size. The gap is 0.4 of the mark.
- **Header**: it never shows the wordmark without the mark.

Onest is under the SIL Open Font License 1.1.

## Small sizes

| Size | Use |
| --- | --- |
| 16 px | the favicon, and only there |
| 20 to 32 px | the pixel marks |
| avatars and app icons under 48 px | the flat square mark on an `ink` plate |
| avatars and app icons from 48 px | the glass kitten |

## Glass

Only the tiles are glass: the kitten behind them stays matte. Glass never replaces the logo.

The cast scene is `KitScene` of the design system. It is for covers from 320 px wide. Use one per cover, with
no text over it.

## Motion

The tiles grow from left to right in 600 ms, the `duration-reveal` of the system. Then the kitten peeks out and blinks
once. The curve is `ease-out`, with no overshoot. The reveal is the one staged motion of a page.

## Banner and cards

- **Ground**: `#0c0c0b`, the dark `bg` of the system, with no texture.
- **Picture**: it stands on the right. The banner has the cast scene. The cards have the kitten in tiles, as on the
  site.
- **Member band**: five members in hard steps from left to right, never a smooth gradient. It runs along the foot alone.
- **Command**: a bar with a radius of 20 px and no band under it.
- **Titles of the cards**: Onest 450. The facts above them are in Onest too, with no capitals.
