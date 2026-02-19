import SwiftUI
import PhotosUI
import ChoosePerfectColor

struct ContentView: View {
    @State private var selectedItem: PhotosPickerItem?
    @State private var image: UIImage?
    @State private var bgColor: RGB?
    @State private var fgColor: RGB = RGB(r: 0, g: 0, b: 0)

    private var backgroundColor: Color {
        bgColor?.color ?? Color(.systemBackground)
    }

    private var foregroundColor: Color {
        fgColor.color
    }

    var body: some View {
        ZStack {
            backgroundColor
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 0.6), value: bgColor)

            VStack(spacing: 32) {
                Text("Album Art Color")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(foregroundColor)

                PhotosPicker(selection: $selectedItem, matching: .images) {
                    Group {
                        if let image {
                            Image(uiImage: image)
                                .resizable()
                                .aspectRatio(1, contentMode: .fill)
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                        } else {
                            RoundedRectangle(cornerRadius: 16)
                                .strokeBorder(
                                    foregroundColor.opacity(0.2),
                                    style: StrokeStyle(lineWidth: 2, dash: [8])
                                )
                                .aspectRatio(1, contentMode: .fit)
                                .overlay {
                                    Text("Tap to select\nan album art")
                                        .multilineTextAlignment(.center)
                                        .font(.subheadline)
                                        .foregroundStyle(foregroundColor.opacity(0.5))
                                }
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)

                if let bgColor {
                    VStack(spacing: 16) {
                        colorRow(label: "Background", rgb: bgColor)
                        colorRow(label: "Foreground", rgb: fgColor)
                    }
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
                }
            }
            .padding(24)
            .frame(maxWidth: 400)
            .animation(.easeInOut(duration: 0.6), value: bgColor)
        }
        .onChange(of: selectedItem) { _, newItem in
            Task {
                guard let data = try? await newItem?.loadTransferable(type: Data.self),
                      let uiImage = UIImage(data: data),
                      let cgImage = uiImage.cgImage else { return }

                image = uiImage
                let (bg, fg) = PerfectColor.analyze(image: cgImage)
                bgColor = bg
                fgColor = fg
            }
        }
    }

    private func colorRow(label: String, rgb: RGB) -> some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 8)
                .fill(rgb.color)
                .frame(width: 40, height: 40)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(foregroundColor.opacity(0.1))
                )
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.caption)
                    .foregroundStyle(foregroundColor.opacity(0.5))
                Text(rgb.hexString)
                    .font(.body.monospaced().weight(.medium))
                    .foregroundStyle(foregroundColor)
            }
            Spacer()
        }
    }
}

#Preview {
    ContentView()
}
