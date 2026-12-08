# Teleos artwork

The mark assembles six separate blocks into a T, reflecting Teleos's six
independently selectable parts. The warm final block gives the shape a visual
endpoint. This is project artwork, not a product screenshot or a completion badge.

| File | Use |
| --- | --- |
| [logo.svg](logo.svg) | Editable, font-independent mark; transparent background |
| [logo.png](logo.png) | Transparent 256 × 256 raster export |
| [social-preview.svg](social-preview.svg) | Editable 1280 × 640 social card |
| [social-preview.png](social-preview.png) | Opaque social card for upload |

The mark uses teal `#268579` and terracotta `#ce8050`, with clear space around the
six blocks. The social card uses an ivory `#f4f1e9` background and dark green
`#183a36` lettering. Preserve the gaps between blocks at small sizes. The README
uses the mark at 80 pixels; 32 pixels is a useful minimum for showing all six parts.

## Editing and exporting

Edit the SVG sources directly. The social card includes the same mark geometry
inline, so changes to the six blocks should be made in both sources. Its text uses
Arial with Helvetica and sans-serif fallbacks; the mark itself needs no fonts.
The checked-in PNG is the intended upload image. SVG text spacing and regenerated
PNG pixels can vary with the browser version and fonts available on the machine.

With Chrome or Chromium already installed, run from the repository root:

```bash
bash docs/brand/export.sh
```

The script finds Chrome on macOS or a browser executable on `PATH`. Set `CHROME`
to an executable path to select another installed browser. It uses a disposable
browser profile, removes it on exit, and writes only the two PNG exports beside
their sources. It does not install dependencies or upload anything. `TMPDIR` can
select where the temporary profile is created.

Check the exports after editing: the logo should retain transparency, and the
social card should be opaque, 1280 × 640 pixels, and under 1 MB. Inspect small
logos on both light and dark backgrounds, and check the social card for text
clipping. GitHub's [social preview guidance](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/customizing-your-repositorys-social-media-preview)
describes its current upload requirements.
