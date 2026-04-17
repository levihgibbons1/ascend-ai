import SwiftUI

enum Theme {
    enum Colors {
        static let background = Color(hex: "0A0A0A")
        static let backgroundSecondary = Color(hex: "111111")
        static let backgroundTertiary = Color(hex: "1A1A1A")
        static let surface = Color(hex: "111111")
        static let surfaceElevated = Color(hex: "1A1A1A")
        static let accent = Color(hex: "F0B429")
        static let accentLight = Color(hex: "E8C96D")
        static let accentDim = Color(hex: "8A6D2E")
        static let textPrimary = Color(hex: "FFFFFF")
        static let textSecondary = Color(hex: "A0A0A0")
        static let textTertiary = Color(hex: "555555")
        static let success = Color(hex: "34C759")
        static let error = Color(hex: "FF3B30")
        static let warning = Color(hex: "FF9500")
        static let divider = Color(hex: "2A2A2A")
        static let border = Color(hex: "2A2A2A")
        static let analysisCardBackground1 = Color(hex: "#1a1600")
        static let analysisCardBackground2 = Color(hex: "#110e00")
        static let analysisCardLabel = Color(hex: "#6a5520")
        static let analysisCardSubtitle = Color(hex: "#5a4a18")
        static let scoreCardBackground1 = Color(hex: "#1d1900")
        static let scoreCardBackground2 = Color(hex: "#120f00")
        static let scoreCardTrack = Color(hex: "#2a2000")
        static let scoreCardBarStart = Color(hex: "#8a6010")
    }

    enum Typography {
        static func displayLarge() -> Font {
            .system(size: 34, weight: .bold, design: .default)
        }
        static func displayMedium() -> Font {
            .system(size: 28, weight: .bold, design: .default)
        }
        static func displaySmall() -> Font {
            .system(size: 22, weight: .semibold, design: .default)
        }
        static func headingLarge() -> Font {
            .system(size: 20, weight: .semibold, design: .default)
        }
        static func headingMedium() -> Font {
            .system(size: 17, weight: .semibold, design: .default)
        }
        static func bodyLarge() -> Font {
            .system(size: 17, weight: .regular, design: .default)
        }
        static func bodyMedium() -> Font {
            .system(size: 15, weight: .regular, design: .default)
        }
        static func bodySmall() -> Font {
            .system(size: 13, weight: .regular, design: .default)
        }
        static func label() -> Font {
            .system(size: 12, weight: .medium, design: .default)
        }
        static func caption() -> Font {
            .system(size: 11, weight: .regular, design: .default)
        }
    }

    enum Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 16
        static let lg: CGFloat = 24
        static let xl: CGFloat = 32
        static let xxl: CGFloat = 48
        static let xxxl: CGFloat = 64
    }

    enum Radius {
        static let small: CGFloat = 4
        static let input: CGFloat = 8
        static let button: CGFloat = 14
        static let card: CGFloat = 16
        static let pill: CGFloat = 999
    }

    enum Shadow {
        static let cardColor = Color.black.opacity(0.4)
        static let cardRadius: CGFloat = 20
        static let cardX: CGFloat = 0
        static let cardY: CGFloat = 8
    }
}

struct AnimatedGoldSpheres: View {
    @State private var a1 = false
    @State private var a2 = false
    @State private var a3 = false
    @State private var a4 = false
    @State private var a5 = false
    @State private var a6 = false

    var body: some View {
        ZStack {
            // Top-left sphere
            Circle()
                .fill(Color(hex: "F0B429").opacity(0.07))
                .frame(width: 160, height: 160)
                .blur(radius: 50)
                .offset(x: a1 ? -130 : -110, y: a1 ? -360 : -330)

            // Top-right sphere
            Circle()
                .fill(Color(hex: "F0B429").opacity(0.06))
                .frame(width: 120, height: 120)
                .blur(radius: 45)
                .offset(x: a2 ? 150 : 130, y: a2 ? -300 : -270)

            // Center-left sphere
            Circle()
                .fill(Color(hex: "F0B429").opacity(0.08))
                .frame(width: 100, height: 100)
                .blur(radius: 40)
                .offset(x: a3 ? -140 : -120, y: a3 ? 20 : -10)

            // Center large faint sphere (200px, 4% opacity, slow)
            Circle()
                .fill(Color(hex: "F0B429").opacity(0.04))
                .frame(width: 200, height: 200)
                .blur(radius: 60)
                .offset(x: a4 ? 20 : -20, y: a4 ? 30 : -30)

            // Bottom-right sphere
            Circle()
                .fill(Color(hex: "F0B429").opacity(0.07))
                .frame(width: 140, height: 140)
                .blur(radius: 50)
                .offset(x: a5 ? 130 : 110, y: a5 ? 310 : 280)

            // Bottom-left sphere
            Circle()
                .fill(Color(hex: "F0B429").opacity(0.06))
                .frame(width: 80, height: 80)
                .blur(radius: 40)
                .offset(x: a6 ? -100 : -80, y: a6 ? 340 : 310)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .onAppear {
            withAnimation(.easeInOut(duration: 8).repeatForever(autoreverses: true)) { a1 = true }
            withAnimation(.easeInOut(duration: 6).repeatForever(autoreverses: true)) { a2 = true }
            withAnimation(.easeInOut(duration: 9).repeatForever(autoreverses: true)) { a3 = true }
            withAnimation(.easeInOut(duration: 12).repeatForever(autoreverses: true)) { a4 = true }
            withAnimation(.easeInOut(duration: 7).repeatForever(autoreverses: true)) { a5 = true }
            withAnimation(.easeInOut(duration: 10).repeatForever(autoreverses: true)) { a6 = true }
        }
    }
}

struct ShimmerOverlay: View {
    @State private var phase: CGFloat = -1

    var body: some View {
        GeometryReader { geo in
            LinearGradient(
                stops: [
                    .init(color: .clear, location: 0.3),
                    .init(color: .white.opacity(0.15), location: 0.5),
                    .init(color: .clear, location: 0.7),
                ],
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(width: geo.size.width * 2.5)
            .offset(x: phase * geo.size.width * 1.5)
        }
        .clipped()
        .onAppear {
            withAnimation(.linear(duration: 1.2).delay(1.5).repeatForever(autoreverses: false)) {
                phase = 1
            }
        }
    }
}

struct GoldAmbientBackground: View {
    @State private var p1 = false
    @State private var p2 = false
    @State private var p3 = false

    var body: some View {
        ZStack {
            Ellipse()
                .fill(Theme.Colors.accent.opacity(p1 ? 0.06 : 0.04))
                .frame(width: 340, height: 240)
                .blur(radius: 80)
                .offset(x: -60, y: -180)
                .scaleEffect(p1 ? 1.15 : 1.0)

            Ellipse()
                .fill(Theme.Colors.accent.opacity(p2 ? 0.05 : 0.03))
                .frame(width: 280, height: 200)
                .blur(radius: 70)
                .offset(x: 90, y: 80)
                .scaleEffect(p2 ? 1.12 : 1.0)

            Ellipse()
                .fill(Theme.Colors.accent.opacity(p3 ? 0.06 : 0.04))
                .frame(width: 300, height: 180)
                .blur(radius: 75)
                .offset(x: -30, y: 260)
                .scaleEffect(p3 ? 1.1 : 1.0)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .onAppear {
            withAnimation(.easeInOut(duration: 4).repeatForever(autoreverses: true)) { p1 = true }
            withAnimation(.easeInOut(duration: 5).delay(1.3).repeatForever(autoreverses: true)) { p2 = true }
            withAnimation(.easeInOut(duration: 4.5).delay(0.7).repeatForever(autoreverses: true)) { p3 = true }
        }
    }
}

struct GoldGlowBackground: View {
    var body: some View {
        Ellipse()
            .fill(Color(hex: "D4A843").opacity(0.13))
            .frame(width: 360, height: 200)
            .blur(radius: 80)
            .allowsHitTesting(false)
    }
}

struct AnimatedGoldOrbs: View {
    @State private var a1 = false
    @State private var a2 = false
    @State private var a3 = false

    var body: some View {
        ZStack {
            Ellipse()
                .fill(Color(hex: "D4A843").opacity(0.10))
                .frame(width: 260, height: 160)
                .blur(radius: 70)
                .offset(x: a1 ? -50 : -80, y: a1 ? -260 : -295)

            Ellipse()
                .fill(Color(hex: "D4A843").opacity(0.07))
                .frame(width: 190, height: 115)
                .blur(radius: 55)
                .offset(x: a2 ? 90 : 115, y: a2 ? 60 : 30)

            Ellipse()
                .fill(Color(hex: "D4A843").opacity(0.09))
                .frame(width: 220, height: 130)
                .blur(radius: 65)
                .offset(x: a3 ? -20 : 10, y: a3 ? 290 : 320)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .onAppear {
            withAnimation(.easeInOut(duration: 8).repeatForever(autoreverses: true)) { a1 = true }
            withAnimation(.easeInOut(duration: 11).repeatForever(autoreverses: true)) { a2 = true }
            withAnimation(.easeInOut(duration: 9).repeatForever(autoreverses: true)) { a3 = true }
        }
    }
}

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
