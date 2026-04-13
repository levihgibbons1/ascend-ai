import SwiftUI
import AVFoundation

struct SelfieUploadView: View {
    @Bindable var vm: OnboardingViewModel
    var analysisVm: AnalysisViewModel
    let onNext: () -> Void
    let onBack: () -> Void

    @State private var showCamera = false
    @State private var showCameraAlert = false
    @State private var cameraAlertMessage = ""
    @State private var borderPulse = false

    var body: some View {
        ZStack {
            Theme.Colors.background.ignoresSafeArea()
            AnimatedGoldSpheres()

            VStack(spacing: 0) {
                Button(action: onBack) {
                    Text("←")
                        .font(.system(size: 20))
                        .foregroundColor(Theme.Colors.textPrimary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.bottom, 24)

                Text("Let's Analyze Your Face")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(Theme.Colors.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.bottom, 10)

                Text("Take a selfie for your Ascend analysis. Your photo is private and never shared.")
                    .font(.system(size: 15))
                    .foregroundColor(Theme.Colors.textSecondary)
                    .lineSpacing(4)
                    .padding(.bottom, 36)

                // Selfie circle
                ZStack {
                    Circle()
                        .fill(Color(hex: "111111"))
                        .frame(width: 200, height: 200)
                        .overlay(
                            Circle()
                                .stroke(
                                    Theme.Colors.accent.opacity(borderPulse ? 1.0 : 0.5),
                                    lineWidth: 2
                                )
                        )

                    if let image = vm.selectedImage {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 200, height: 200)
                            .clipShape(Circle())
                    } else {
                        Image(systemName: "camera")
                            .font(.system(size: 48))
                            .foregroundColor(Theme.Colors.accent)
                    }
                }
                .shadow(color: Theme.Colors.accent.opacity(0.20), radius: 24, x: 0, y: 0)

                Spacer()

                if let image = vm.selectedImage {
                    OnboardingPrimaryButton("Continue →") {
                        Task { await analysisVm.analyze(image: image) }
                        onNext()
                    }
                    .padding(.bottom, 12)
                }

                OnboardingPrimaryButton(
                    vm.selectedImage == nil ? "Take Selfie" : "Retake Selfie"
                ) {
                    requestCameraAccess()
                }
                .padding(.bottom, 16)

                Text("🔒 Private & encrypted — never shared")
                    .font(.system(size: 12))
                    .foregroundColor(Theme.Colors.textTertiary)

                #if DEBUG
                Button("Skip (Debug)") { onNext() }
                    .font(.system(size: 12))
                    .foregroundColor(Theme.Colors.textTertiary)
                    .padding(.top, 8)
                #endif
            }
            .padding(.horizontal, 24)
            .padding(.top, 12)
            .padding(.bottom, 40)
        }
        .sheet(isPresented: $showCamera) {
            CameraPickerView(image: $vm.selectedImage)
        }
        .alert(cameraAlertMessage, isPresented: $showCameraAlert) {
            Button("OK") {}
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                borderPulse = true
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
                if granted {
                    showCamera = true
                } else {
                    cameraAlertMessage = "Camera access denied. Please enable it in Settings."
                    showCameraAlert = true
                }
            }
        }
    }
}
