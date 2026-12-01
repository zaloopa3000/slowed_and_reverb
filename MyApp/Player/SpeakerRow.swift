import SwiftUI

/// Row under the GIF: compact L/R level meter, status LED and the EJECT / REC keys side by side.
struct SpeakerRow: View {
    let meter: LevelMeter
    let isPlaying: Bool
    let canRecord: Bool
    /// REC stays latched down while a tape is being recorded.
    var isRecording = false
    /// EJECT stays down with a spinner instead of its glyph while a picked track loads.
    var isLoadingTrack = false
    let onEject: () -> Void
    let onRecord: () -> Void
    /// Row height; the parent scales it with the screen height.
    var height: CGFloat = 86

    @Environment(\.pixelUnit) private var unit
    @Environment(\.displayScale) private var displayScale

    var body: some View {
        let keySpacing: CGFloat = 8
        let keyHeight = height

        HStack(spacing: 12) {
            StereoMeterView(meter: meter, isPlaying: isPlaying)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            StatusLED(isOn: isPlaying)

            HStack(spacing: keySpacing) {
                roundKey(glyph: "⏏", title: "Eject", height: keyHeight, isLatched: isLoadingTrack, isBusy: isLoadingTrack, action: onEject)
                    .disabled(isRecording)
                    .accessibilityValue(isLoadingTrack ? "Loading" : "")
                roundKey(glyph: "●", title: "Rec", height: keyHeight, isLatched: isRecording, glyphColor: isRecording ? RetroTheme.accentRed : nil, action: onRecord)
                    .disabled(!canRecord)
                    .accessibilityHint(isRecording ? "Cancels recording" : "Records the track with the current speed and reverb")
            }
        }
        .frame(height: height)
    }

    private func roundKey(
        glyph: String,
        title: String,
        height: CGFloat,
        isLatched: Bool = false,
        isBusy: Bool = false,
        glyphColor: Color? = nil,
        action: @escaping () -> Void
    ) -> some View {
        let labelPixel = PixelText.snapped(unit * 0.5, scale: displayScale)
        return Button(action: action) {
            VStack(spacing: labelPixel * 2) {
                if isBusy {
                    PixelSpinner(pixel: labelPixel * 1.5)
                } else if let glyphColor {
                    PixelText(glyph, pixel: labelPixel * 1.5)
                        .foregroundStyle(glyphColor)
                        .lcdGlow(glyphColor, radius: 4)
                } else {
                    PixelText(glyph, pixel: labelPixel * 1.5)
                }
                PixelText(title, pixel: labelPixel)
            }
            // The key's travel (thickness) is added below the face by the style.
            .frame(width: 46, height: max(height - 3.5, 24))
        }
        .buttonStyle(PhysicalKeyStyle(cornerRadius: 12, thickness: 3.5, isLatched: isLatched))
        .accessibilityLabel(title)
    }
}

/// 3×3 ring of pixels with a bright head running clockwise, sized like a glyph
/// of the pixel font (7 pixels tall). Only animates while it's on screen.
struct PixelSpinner: View {
    let pixel: CGFloat

    /// Ring cells clockwise from the top-left corner (column, row).
    private static let ring = [(0, 0), (1, 0), (2, 0), (2, 1), (2, 2), (1, 2), (0, 2), (0, 1)]
    private static let stepInterval = 0.09
    /// Opacity of the head and its tail; the rest of the ring stays dim.
    private static let tail: [Double] = [1, 0.6, 0.35]

    var body: some View {
        let cell = pixel * 2
        TimelineView(.periodic(from: .now, by: Self.stepInterval)) { context in
            let head = Int(context.date.timeIntervalSinceReferenceDate / Self.stepInterval) % Self.ring.count
            ZStack(alignment: .topLeading) {
                ForEach(Self.ring.indices, id: \.self) { index in
                    let (column, row) = Self.ring[index]
                    // Distance behind the head: 0 = head, then a fading two-pixel tail.
                    let behind = (head - index + Self.ring.count) % Self.ring.count
                    Rectangle()
                        .frame(width: cell, height: cell)
                        .opacity(behind < Self.tail.count ? Self.tail[behind] : 0.15)
                        .offset(x: CGFloat(column) * cell, y: CGFloat(row) * cell)
                }
            }
            .frame(width: cell * 3, height: cell * 3, alignment: .topLeading)
        }
        // Same height as a 7-pixel glyph so the key label doesn't shift.
        .frame(height: pixel * 7)
        .accessibilityHidden(true)
    }
}

/// Small red LED that glows while playing.
struct StatusLED: View {
    let isOn: Bool

    var body: some View {
        Circle()
            .fill(isOn ? RetroTheme.accentRed : RetroTheme.accentRed.mix(with: .black, by: 0.65))
            .frame(width: 10, height: 10)
            .overlay(alignment: .topLeading) {
                // Specular highlight on the LED dome.
                Circle()
                    .fill(Color.white.opacity(isOn ? 0.75 : 0.25))
                    .frame(width: 3, height: 3)
                    .offset(x: 2, y: 2)
            }
            .overlay(Circle().strokeBorder(Color.black.opacity(0.6), lineWidth: 1))
            .shadow(color: RetroTheme.accentRed.opacity(isOn ? 0.9 : 0), radius: 6)
            .shadow(color: RetroTheme.accentRed.opacity(isOn ? 0.5 : 0), radius: 14)
            .animation(.easeInOut(duration: 0.25), value: isOn)
            .accessibilityHidden(true)
    }
}

#Preview {
    VStack(spacing: 24) {
        SpeakerRow(meter: LevelMeter(), isPlaying: false, canRecord: true, onEject: {}, onRecord: {}, height: 48)
        SpeakerRow(meter: LevelMeter(), isPlaying: true, canRecord: true, isRecording: true, onEject: {}, onRecord: {}, height: 48)
        SpeakerRow(meter: LevelMeter(), isPlaying: false, canRecord: false, isLoadingTrack: true, onEject: {}, onRecord: {}, height: 48)
    }
    .playerPreview()
}
