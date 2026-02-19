import SwiftUI

// MARK: - RGB Convenience

extension RGB {
    /// SwiftUI Color representation.
    public var color: Color {
        Color(red: Double(r) / 255, green: Double(g) / 255, blue: Double(b) / 255)
    }

    /// Hex string (e.g. "#FF5A2D").
    public var hexString: String {
        String(format: "#%02X%02X%02X", r, g, b)
    }
}

// MARK: - Color Processing

extension PerfectColor {

    /// Tame overly vivid colors by capping lightness in HSL space.
    ///
    /// High-saturation colors (s > 0.3) get their lightness clamped to `maxLightness`.
    /// This prevents overly bright backgrounds from hurting readability.
    public static func tameColor(_ rgb: RGB, maxLightness: Double = 0.45) -> RGB {
        let rf = Double(rgb.r) / 255
        let gf = Double(rgb.g) / 255
        let bf = Double(rgb.b) / 255
        let maxC = max(rf, gf, bf)
        let minC = min(rf, gf, bf)
        let d = maxC - minC

        var h = 0.0
        var s = 0.0
        var l = (maxC + minC) / 2

        if d > 0 {
            s = l > 0.5 ? d / (2 - maxC - minC) : d / (maxC + minC)
            if maxC == rf {
                h = ((gf - bf) / d + (gf < bf ? 6 : 0)) / 6
            } else if maxC == gf {
                h = ((bf - rf) / d + 2) / 6
            } else {
                h = ((rf - gf) / d + 4) / 6
            }
        }

        if s > 0.3 && l > maxLightness {
            l = maxLightness
        }

        // HSL → RGB
        if s == 0 {
            let v = UInt8(clamping: Int((l * 255).rounded()))
            return RGB(r: v, g: v, b: v)
        }

        let q = l < 0.5 ? l * (1 + s) : l + s - l * s
        let p = 2 * l - q

        func hue2rgb(_ t: Double) -> Double {
            var t = t
            if t < 0 { t += 1 }
            if t > 1 { t -= 1 }
            if t < 1.0 / 6.0 { return p + (q - p) * 6 * t }
            if t < 1.0 / 2.0 { return q }
            if t < 2.0 / 3.0 { return p + (q - p) * (2.0 / 3.0 - t) * 6 }
            return p
        }

        return RGB(
            r: UInt8(clamping: Int((hue2rgb(h + 1.0 / 3.0) * 255).rounded())),
            g: UInt8(clamping: Int((hue2rgb(h) * 255).rounded())),
            b: UInt8(clamping: Int((hue2rgb(h - 1.0 / 3.0) * 255).rounded()))
        )
    }

    /// WCAG 2.0 relative luminance (0 = darkest, 1 = lightest).
    public static func relativeLuminance(_ rgb: RGB) -> Double {
        func linearize(_ c: UInt8) -> Double {
            let s = Double(c) / 255
            return s <= 0.03928 ? s / 12.92 : pow((s + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linearize(rgb.r) + 0.7152 * linearize(rgb.g) + 0.0722 * linearize(rgb.b)
    }

    /// Choose white or black foreground for optimal contrast against the given background.
    public static func chooseForeground(for bg: RGB) -> RGB {
        relativeLuminance(bg) > 0.25
            ? RGB(r: 0, g: 0, b: 0)
            : RGB(r: 255, g: 255, b: 255)
    }

    /// Convenience: extract dominant color, tame it, and compute the foreground in one call.
    public static func analyze(image: CGImage, maxLightness: Double = 0.45) -> (background: RGB, foreground: RGB) {
        let raw = extractDominantColor(from: image)
        let bg = tameColor(raw, maxLightness: maxLightness)
        let fg = chooseForeground(for: bg)
        return (bg, fg)
    }
}
