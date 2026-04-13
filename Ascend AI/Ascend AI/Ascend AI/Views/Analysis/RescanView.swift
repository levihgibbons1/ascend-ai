import SwiftUI
import AVFoundation

struct RescanView: View {
    @State private var analysisVm = AnalysisViewModel()
    @State private var capturedImage: UIImage? = nil
    @State private var showCamera = false
    @State private var showCameraAlert = false
    @State private var cameraAlertMessage = ""
    let onComplete: () -> Void

    var body: some View {
        ZStack {
            Theme.Colors.background.ignoresSafeArea()

            if capturedImage != nil {
                AnalysisRevealView(
                    analysisVm: analysisVm,
                    onNext: {
                        analysisVm.reset()
                        capturedImage = nil
                        onComplete()
                    },
                    onBack: {
                        analysisVm.reset()
                        capturedImage = nil
                    }
                )
            } else {
                captureScreen
            }
        }
        .sheet(isPresented: $showCamera) {
            CameraPickerView(image: Binding(
                get: { capturedImage },
                set: { image in
                    capturedImage = image
                    if let img = image {
                        Task { await analysisVm.analyze(image: img) }
                    }
                }
            ))
        }
        .alert(cameraAlertMessage, isPresented: $showCameraAlert) {
            Button("OK") {}
        }
    }

    private var captureScreen: some View {
        ZStack {
            AnimatedGoldSpheres()

            VStack(spacing: Theme.Spacing.xl) {
                Spacer()

                Text("Rescan")
                    .font(Theme.Typography.displayMedium())
                    .foregroundColor(Theme.Colors.textPrimary)

                Text("Take a new selfie to track your progress since your last analysis.")
                    .font(Theme.Typography.bodyMedium())
                    .foregroundColor(Theme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, Theme.Spacing.xl)

                ZStack {
                    Circle()
                        .fill(Color(hex: "111111"))
                        .frame(width: 160, height: 160)
                        .overlay(
                            Circle()
                                .stroke(Theme.Colors.accent.opacity(0.5), lineWidth: 2)
                        )
                    Image(systemName: "camera")
                        .font(.system(size: 40))
                        .foregroundColor(Theme.Colors.accent)
                }
                .shadow(color: Theme.Colors.accent.opacity(0.2), radius: 20)

                Spacer()

                Button {
                    requestCameraAccess()
                } label: {
                    Text("Take Selfie")
                        .font(Theme.Typography.bodyMedium())
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Theme.Colors.accent)
                        .foregroundColor(.black)
                        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.button))
                }
                .padding(.horizontal, Theme.Spacing.lg)
                .padding(.bottom, Theme.Spacing.xl)
            }
        }
    }

    private func requestCameraAccess() {
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
            cameraAlertMessage = "Camera is not available on this device."
            showCameraAlert = true
            return
        }
        Task {
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            await MainActor.run {
                if granted { showCamera = true }
                else {
                    cameraAlertMessage = "Camera access denied. Please enable it in Settings."
                    showCameraAlert = true
                }
            }
        }
    }
}
