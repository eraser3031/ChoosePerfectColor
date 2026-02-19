import CoreGraphics

/// An RGB color with 8-bit per channel precision.
public struct RGB: Equatable, Sendable, Hashable {
    public let r: UInt8
    public let g: UInt8
    public let b: UInt8

    public init(r: UInt8, g: UInt8, b: UInt8) {
        self.r = r
        self.g = g
        self.b = b
    }
}

/// Extracts dominant colors from images and determines optimal foreground colors.
public enum PerfectColor {

    /// Extract the dominant color from a CGImage using edge-weighted k-means clustering.
    ///
    /// The algorithm downsamples the image to 64×64, weights edge pixels more heavily
    /// (3× at edges vs 1× at center), then runs k-means with k=5 to find the
    /// largest weighted cluster.
    public static func extractDominantColor(from image: CGImage) -> RGB {
        let size = 64

        guard let context = CGContext(
            data: nil,
            width: size,
            height: size,
            bitsPerComponent: 8,
            bytesPerRow: size * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return RGB(r: 0, g: 0, b: 0)
        }

        context.draw(image, in: CGRect(x: 0, y: 0, width: size, height: size))

        guard let data = context.data else {
            return RGB(r: 0, g: 0, b: 0)
        }

        let pixels = data.bindMemory(to: UInt8.self, capacity: size * size * 4)

        var samples: [RGB] = []
        var weights: [Double] = []
        let half = Double(size) / 2.0

        for y in 0..<size {
            for x in 0..<size {
                let offset = (y * size + x) * 4
                let r = pixels[offset]
                let g = pixels[offset + 1]
                let b = pixels[offset + 2]
                let a = pixels[offset + 3]

                if a < 128 { continue }

                let dx = (Double(x) - half) / half
                let dy = (Double(y) - half) / half
                let dist = min(1.0, (dx * dx + dy * dy).squareRoot())

                // Weight: 1 (center) → 3 (edge)
                let w = 1.0 + 2.0 * dist

                samples.append(RGB(r: r, g: g, b: b))
                weights.append(w)
            }
        }

        if samples.isEmpty {
            return RGB(r: 0, g: 0, b: 0)
        }

        return kMeans(pixels: samples, weights: weights, k: 5, maxIter: 10)
    }

    // MARK: - K-Means

    static func kMeans(pixels: [RGB], weights: [Double], k: Int, maxIter: Int) -> RGB {
        let step = max(1, pixels.count / k)
        var centroids: [(r: Double, g: Double, b: Double)] = (0..<k).map { i in
            let idx = min(i * step, pixels.count - 1)
            let p = pixels[idx]
            return (Double(p.r), Double(p.g), Double(p.b))
        }

        var assignments = [Int](repeating: 0, count: pixels.count)

        for _ in 0..<maxIter {
            // Assign each pixel to the nearest centroid
            for i in 0..<pixels.count {
                var minDist = Double.infinity
                var best = 0
                let pr = Double(pixels[i].r)
                let pg = Double(pixels[i].g)
                let pb = Double(pixels[i].b)
                for j in 0..<k {
                    let dr = pr - centroids[j].r
                    let dg = pg - centroids[j].g
                    let db = pb - centroids[j].b
                    let dist = dr * dr + dg * dg + db * db
                    if dist < minDist {
                        minDist = dist
                        best = j
                    }
                }
                assignments[i] = best
            }

            // Update centroids using weighted average
            for j in 0..<k {
                var sumR = 0.0, sumG = 0.0, sumB = 0.0, sumW = 0.0
                for i in 0..<pixels.count {
                    if assignments[i] == j {
                        let w = weights[i]
                        sumR += Double(pixels[i].r) * w
                        sumG += Double(pixels[i].g) * w
                        sumB += Double(pixels[i].b) * w
                        sumW += w
                    }
                }
                if sumW > 0 {
                    centroids[j] = (sumR / sumW, sumG / sumW, sumB / sumW)
                }
            }
        }

        // Find the largest cluster by total weight
        var totals = [Double](repeating: 0, count: k)
        for i in 0..<assignments.count {
            totals[assignments[i]] += weights[i]
        }
        var maxIdx = 0
        for i in 1..<k {
            if totals[i] > totals[maxIdx] { maxIdx = i }
        }

        let c = centroids[maxIdx]
        return RGB(
            r: UInt8(clamping: Int(c.r.rounded())),
            g: UInt8(clamping: Int(c.g.rounded())),
            b: UInt8(clamping: Int(c.b.rounded()))
        )
    }
}
