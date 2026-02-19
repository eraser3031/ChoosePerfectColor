# ChoosePerfectColor

A Swift package that extracts the dominant color from an image and determines the optimal foreground color for readability.

## Features

- **Edge-Weighted K-Means Clustering** — Prioritizes colors from image edges (3×) over the center (1×) for more aesthetically pleasing results
- **Color Taming** — Reduces overly vivid colors by capping HSL lightness, preventing harsh backgrounds
- **WCAG-Compliant Foreground** — Automatically picks white or black text based on relative luminance
- **Cross-Platform** — Supports iOS 15+ and macOS 12+

## Installation

### Swift Package Manager

Add the dependency to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/kimyaehoon/ChoosePerfectColor.git", from: "1.0.0")
]
```

Or in Xcode: **File → Add Package Dependencies** and enter the repository URL.

## Usage

```swift
import ChoosePerfectColor

// One-call analysis
let (bg, fg) = PerfectColor.analyze(image: cgImage)

// Or step by step
let raw = PerfectColor.extractDominantColor(from: cgImage)
let tamed = PerfectColor.tameColor(raw)
let foreground = PerfectColor.chooseForeground(for: tamed)
```

### SwiftUI Integration

```swift
let (bg, fg) = PerfectColor.analyze(image: cgImage)

Text("Hello")
    .foregroundStyle(fg.color)
    .background(bg.color)
```

### RGB Utilities

```swift
let color = rgb.color       // SwiftUI Color
let hex = rgb.hexString     // "#FF5A2D"
```

## API Reference

| Method | Description |
|---|---|
| `PerfectColor.extractDominantColor(from:)` | Extracts the dominant color via edge-weighted k-means (k=5, 64×64 downsample) |
| `PerfectColor.tameColor(_:maxLightness:)` | Clamps lightness for saturated colors (default max 0.45) |
| `PerfectColor.chooseForeground(for:)` | Returns white or black `RGB` based on WCAG 2.0 luminance |
| `PerfectColor.analyze(image:maxLightness:)` | Convenience that runs extract → tame → foreground in one call |
| `RGB.color` | Converts to SwiftUI `Color` |
| `RGB.hexString` | Converts to hex string (e.g. `"#FF5A2D"`) |

## How It Works

1. **Downsample** the image to 64×64 via CoreGraphics
2. **Weight pixels** by distance from center — edge pixels get 3× weight, center pixels get 1×
3. **K-Means clustering** (k=5, 10 iterations) groups similar colors, weighted by position
4. **Select** the largest cluster by total weight as the dominant color
5. **Tame** the color if it's too vivid (HSL saturation > 0.3 and lightness > 0.45)
6. **Choose foreground** — white if background luminance ≤ 0.25, black otherwise

## Example App

An example iOS app is included in `Example/ChoosePerfectColorDemo/`. Open the `.xcodeproj` in Xcode — the local package dependency is already configured.

The demo app lets you pick a photo from your library and displays the extracted background/foreground colors with smooth transitions.

## License

MIT
