import SwiftUI

// MARK: - Foreground Mode

/// Determines how foreground color is selected.
public enum ForegroundMode: Sendable {
    /// Classic mode: returns pure white or black based on luminance threshold.
    case blackOrWhite
    
    /// Dynamic mode: returns a color that contrasts well with the background
    /// while maintaining some relationship to it (complementary hue with adjusted lightness).
    case dynamic
}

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
        let (h, s, l) = rgbToHSL(rgb)
        
        var newL = l
        if s > 0.3 && l > maxLightness {
            newL = maxLightness
        }
        
        return hslToRGB(h: h, s: s, l: newL)
    }

    /// WCAG 2.0 relative luminance (0 = darkest, 1 = lightest).
    public static func relativeLuminance(_ rgb: RGB) -> Double {
        func linearize(_ c: UInt8) -> Double {
            let s = Double(c) / 255
            return s <= 0.03928 ? s / 12.92 : pow((s + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linearize(rgb.r) + 0.7152 * linearize(rgb.g) + 0.0722 * linearize(rgb.b)
    }
    
    /// WCAG contrast ratio between two colors (1:1 to 21:1).
    public static func contrastRatio(_ c1: RGB, _ c2: RGB) -> Double {
        let l1 = relativeLuminance(c1)
        let l2 = relativeLuminance(c2)
        let lighter = max(l1, l2)
        let darker = min(l1, l2)
        return (lighter + 0.05) / (darker + 0.05)
    }

    /// Choose foreground color for optimal contrast against the given background.
    ///
    /// - Parameters:
    ///   - bg: Background color
    ///   - mode: Selection mode (`.blackOrWhite` or `.dynamic`)
    /// - Returns: Foreground color with good contrast
    public static func chooseForeground(for bg: RGB, mode: ForegroundMode = .blackOrWhite) -> RGB {
        switch mode {
        case .blackOrWhite:
            return relativeLuminance(bg) > 0.25
                ? RGB(r: 0, g: 0, b: 0)
                : RGB(r: 255, g: 255, b: 255)
            
        case .dynamic:
            return dynamicForeground(for: bg)
        }
    }
    
    /// Compute a dynamic foreground color that contrasts well with the background.
    ///
    /// Strategy:
    /// 1. Get complementary hue (180° rotation)
    /// 2. Adjust lightness to ensure WCAG AA contrast (4.5:1)
    /// 3. If contrast is still insufficient, fall back to black or white
    private static func dynamicForeground(for bg: RGB) -> RGB {
        let (h, s, l) = rgbToHSL(bg)
        let bgLuminance = relativeLuminance(bg)
        
        // Complementary hue (opposite on color wheel)
        let compH = (h + 0.5).truncatingRemainder(dividingBy: 1.0)
        
        // Determine target lightness for good contrast
        // If background is dark, foreground should be light, and vice versa
        let targetL: Double
        if bgLuminance < 0.5 {
            // Dark background → light foreground
            targetL = min(0.95, l + 0.5)
        } else {
            // Light background → dark foreground
            targetL = max(0.15, l - 0.45)
        }
        
        // Use moderate saturation for dynamic color
        let targetS = min(s, 0.6)
        
        var candidate = hslToRGB(h: compH, s: targetS, l: targetL)
        var ratio = contrastRatio(bg, candidate)
        
        // WCAG AA requires 4.5:1 for normal text
        let minContrast = 4.5
        
        if ratio >= minContrast {
            return candidate
        }
        
        // Adjust lightness iteratively to meet contrast requirement
        var adjustedL = targetL
        let step = bgLuminance < 0.5 ? 0.05 : -0.05
        
        for _ in 0..<10 {
            adjustedL += step
            adjustedL = max(0.05, min(0.95, adjustedL))
            candidate = hslToRGB(h: compH, s: targetS, l: adjustedL)
            ratio = contrastRatio(bg, candidate)
            
            if ratio >= minContrast {
                return candidate
            }
        }
        
        // Fallback to black or white if dynamic color can't achieve contrast
        return relativeLuminance(bg) > 0.25
            ? RGB(r: 0, g: 0, b: 0)
            : RGB(r: 255, g: 255, b: 255)
    }

    /// Convenience: extract dominant color, tame it, and compute the foreground in one call.
    public static func analyze(
        image: CGImage,
        maxLightness: Double = 0.45,
        foregroundMode: ForegroundMode = .blackOrWhite
    ) -> (background: RGB, foreground: RGB) {
        let raw = extractDominantColor(from: image)
        let bg = tameColor(raw, maxLightness: maxLightness)
        let fg = chooseForeground(for: bg, mode: foregroundMode)
        return (bg, fg)
    }
    
    // MARK: - HSL Conversion Helpers
    
    /// Convert RGB to HSL.
    /// Returns (hue: 0-1, saturation: 0-1, lightness: 0-1)
    static func rgbToHSL(_ rgb: RGB) -> (h: Double, s: Double, l: Double) {
        let rf = Double(rgb.r) / 255
        let gf = Double(rgb.g) / 255
        let bf = Double(rgb.b) / 255
        let maxC = max(rf, gf, bf)
        let minC = min(rf, gf, bf)
        let d = maxC - minC

        var h = 0.0
        var s = 0.0
        let l = (maxC + minC) / 2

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
        
        return (h, s, l)
    }
    
    /// Convert HSL to RGB.
    static func hslToRGB(h: Double, s: Double, l: Double) -> RGB {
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
}
