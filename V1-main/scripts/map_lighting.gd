class_name BLKMapLighting
extends RefCounted
## Lightweight color grading for the battlefield atlas.
## No real-time lights, glow, bloom, or per-frame processing are used.

static func grade_texture(
    source: Texture2D,
    brightness: float = 0.94,
    contrast: float = 1.06,
    saturation: float = 0.86,
    warmth: float = 0.012
) -> ImageTexture:
    var image := source.get_image()
    if image == null:
        return ImageTexture.new()

    brightness = clampf(brightness, 0.70, 1.20)
    contrast = clampf(contrast, 0.80, 1.30)
    saturation = clampf(saturation, 0.0, 1.25)
    warmth = clampf(warmth, -0.08, 0.08)

    for y in range(image.get_height()):
        for x in range(image.get_width()):
            var color := image.get_pixel(x, y)
            if color.a <= 0.0:
                continue

            var luminance := color.r * 0.299 + color.g * 0.587 + color.b * 0.114
            var red := lerpf(luminance, color.r, saturation)
            var green := lerpf(luminance, color.g, saturation)
            var blue := lerpf(luminance, color.b, saturation)

            red = ((red - 0.5) * contrast + 0.5) * brightness + warmth
            green = ((green - 0.5) * contrast + 0.5) * brightness
            blue = ((blue - 0.5) * contrast + 0.5) * brightness - warmth * 0.55

            image.set_pixel(
                x,
                y,
                Color(
                    clampf(red, 0.0, 1.0),
                    clampf(green, 0.0, 1.0),
                    clampf(blue, 0.0, 1.0),
                    color.a
                )
            )

    return ImageTexture.create_from_image(image)
