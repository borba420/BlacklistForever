# Blacklisted: Forever artwork

`blacklist-ledger.png` is the original transparent artwork generated with the built-in image generation tool. The addon uses `Media/Emblem.tga`, a 256 x 256, uncompressed, 32-bit BGRA texture with alpha and top-left origin. No image-generation API key or runtime library is required.

Generation prompt:

> Use case: stylized-concept. Asset type: small painted fantasy RPG addon emblem, square 1024x1024 transparent PNG. Subject: a closed charcoal leather blacklist ledger, three-quarter front view, restrained antique brass corner guards, a deep crimson wax seal with a simple diagonal slash engraved in it, tiny amber rim illumination. Bold simple silhouette readable at 32px; detailed enough for a 64px header badge. Centered isolated object occupies 85 percent of canvas; absolutely transparent background outside object, no floor, no backdrop, no words or letters, no watermark. Hand-painted fantasy inventory icon aesthetic, dark leather, warm brass, muted red, polished without excessive glow. One emblem only.

The generated source is 1280 x 1280 with transparency. Conversion used Windows System.Drawing to resample it and write the game-compatible TGA; no new package dependencies were added.
