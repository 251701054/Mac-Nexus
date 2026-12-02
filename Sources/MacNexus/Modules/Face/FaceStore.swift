import SwiftUI
@preconcurrency import AVFoundation
@preconcurrency import Vision
import CoreML
import AppKit
import CoreImage
import CryptoKit

// Explicitly experimental. Never used to grant access to secrets or macOS authentication.
@MainActor final class FaceStore: NSObject, ObservableObject, AVCapturePhotoCaptureDelegate {
    @Published private(set) var cameraRunning = false
    @Published private(set) var modelLoaded = false
    @Published private(set) var enrolled = false
    @Published private(set) var score: Double?
    @Published private(set) var faces: Int?
    @Published private(set) var livenessPassed: Bool?
    @Published var status = "Start camera with consent; optional model required for experimental identity matching."
    @Published private(set) var busy = false

    let session = AVCaptureSession()
    private let output = AVCapturePhotoOutput()
    private let captureQueue = DispatchQueue(label: "com.macnexus.face.session", qos: .userInitiated)
    private let visionQueue = DispatchQueue(label: "com.macnexus.face.vision", qos: .userInitiated)
    private let ciContext = CIContext()

    private var visionModel: VNCoreMLModel?
    private var template: [Double]?
    private var enrollNext = false
    private var stopRequested = false

    private let biometricService = "com.macnexus.app.biometric"
    private let keyAccount = "face.aes.key.v1"
    private let blobKey = "nexus.face.encrypted.template.v1"

    override init() {
        super.init()
        loadEncryptedTemplate()
    }

    func chooseModel() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = true
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        guard ["mlmodel", "mlmodelc", "mlpackage"].contains(url.pathExtension.lowercased()) else {
            status = "Choose a Core ML face embedding model."
            return
        }
        do {
            let compiled = url.pathExtension == "mlmodelc" ? url : try MLModel.compileModel(at: url)
            let ml = try MLModel(contentsOf: compiled)
            guard ml.modelDescription.inputDescriptionsByName.count == 1,
                  ml.modelDescription.inputDescriptionsByName.values.first?.type == .image,
                  ml.modelDescription.outputDescriptionsByName.count == 1,
                  ml.modelDescription.outputDescriptionsByName.values.first?.type == .multiArray else {
                status = "Model contract: one image input, one multi-array embedding output."
                return
            }
            visionModel = try VNCoreMLModel(for: ml)
            modelLoaded = true
            status = "Model loaded. Matching remains experimental and non-authorizing."
        } catch {
            status = error.localizedDescription
        }
    }

    func start() {
        guard !cameraRunning, !busy else { return }
        busy = true
        stopRequested = false
        faces = nil
        score = nil
        status = "Preparing camera…"
        Task {
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            guard granted, !stopRequested else {
                status = granted ? "Camera start cancelled." : "Camera permission denied."
                busy = false
                return
            }
            let sessionRef = session
            let outputRef = output
            let result: Result<Bool, Error> = await withCheckedContinuation { cont in
                captureQueue.async {
                    do {
                        if sessionRef.inputs.isEmpty {
                            guard let camera = AVCaptureDevice.default(for: .video) else {
                                throw NSError(domain: "NexusFace", code: 1, userInfo: [NSLocalizedDescriptionKey: "No camera available."])
                            }
                            let input = try AVCaptureDeviceInput(device: camera)
                            guard sessionRef.canAddInput(input), sessionRef.canAddOutput(outputRef) else {
                                throw NSError(domain: "NexusFace", code: 2, userInfo: [NSLocalizedDescriptionKey: "Camera session configuration failed."])
                            }
                            sessionRef.beginConfiguration()
                            sessionRef.addInput(input)
                            sessionRef.addOutput(outputRef)
                            sessionRef.commitConfiguration()
                        }
                        sessionRef.startRunning()
                        cont.resume(returning: .success(sessionRef.isRunning))
                    } catch {
                        cont.resume(returning: .failure(error))
                    }
                }
            }
            switch result {
            case .success(let running):
                if stopRequested { busy = false; stop(); return }
                cameraRunning = running
                status = running ? "Center one face in the oval, then scan." : "Camera failed to start."
            case .failure(let error):
                status = error.localizedDescription
            }
            busy = false
        }
    }

    func stop() {
        stopRequested = true
        guard !busy else { return }
        let sessionRef = session
        captureQueue.async {
            if sessionRef.isRunning { sessionRef.stopRunning() }
            Task { @MainActor in
                self.cameraRunning = false
                self.status = "Camera stopped."
            }
        }
    }

    func clearEnrollment() {
        template = nil
        enrolled = false
        score = nil
        livenessPassed = nil
        UserDefaults.standard.removeObject(forKey: blobKey)
        try? KeychainStore.remove(keyAccount, service: biometricService)
        status = "Face template deleted."
    }

    func capture(enroll: Bool = false) {
        guard cameraRunning, !busy else { return }
        if enroll && !modelLoaded {
            status = "Load a face embedding model first."
            return
        }
        enrollNext = enroll
        status = enroll ? "Capturing your reference…" : "Scanning on this Mac…"
        busy = true
        score = nil
        livenessPassed = nil
        output.capturePhoto(with: AVCapturePhotoSettings(), delegate: self)
    }

    nonisolated func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        let data = photo.fileDataRepresentation()
        let message = error?.localizedDescription
        Task { @MainActor in self.process(data: data, error: message) }
    }

    private func process(data: Data?, error: String?) {
        guard !stopRequested else {
            busy = false; enrollNext = false; stop()
            return
        }
        guard let data, error == nil else {
            status = error ?? "Photo unavailable."
            busy = false; enrollNext = false
            return
        }
        let vModel = visionModel
        let ctx = ciContext
        let enrollMode = enrollNext
        let existingTemplate = template

        visionQueue.async { [weak self] in
            guard let self else { return }
            let outcome: (faces: Int?, liveness: Bool?, vector: [Double]?, score: Double?, message: String)
            guard let image = CIImage(data: data, options: [.applyOrientationProperty: true]) else {
                Task { @MainActor in self.finishProcess(faces: nil, liveness: nil, vector: nil, score: nil, message: "Photo decoding failed.", enrollMode: enrollMode) }
                return
            }
            do {
                let landmarkReq = VNDetectFaceLandmarksRequest()
                try VNImageRequestHandler(ciImage: image).perform([landmarkReq])
                let found = landmarkReq.results ?? []
                guard found.count == 1, let face = found.first else {
                    Task { @MainActor in self.finishProcess(faces: found.count, liveness: false, vector: nil, score: nil, message: "Exactly one face required (found \(found.count)).", enrollMode: enrollMode) }
                    return
                }
                let hasLandmarks = face.landmarks?.leftEye != nil && face.landmarks?.rightEye != nil && face.landmarks?.nose != nil
                let yawOK = abs(face.yaw?.doubleValue ?? 0) < 0.5
                let liveness = hasLandmarks && yawOK

                guard let vModel else {
                    Task { @MainActor in self.finishProcess(faces: 1, liveness: liveness, vector: nil, score: nil, message: liveness ? "One face + landmarks detected. Load Core ML model for embeddings." : "Face landmarks unclear; center face.", enrollMode: enrollMode) }
                    return
                }
                let b = face.boundingBox
                let e = image.extent
                let crop = CGRect(x: e.minX + b.minX * e.width, y: e.minY + b.minY * e.height, width: b.width * e.width, height: b.height * e.height).intersection(e)
                guard !crop.isEmpty, let cg = ctx.createCGImage(image, from: crop) else {
                    Task { @MainActor in self.finishProcess(faces: 1, liveness: liveness, vector: nil, score: nil, message: "Face crop failed.", enrollMode: enrollMode) }
                    return
                }
                let req = VNCoreMLRequest(model: vModel)
                req.imageCropAndScaleOption = .scaleFill
                try VNImageRequestHandler(cgImage: cg).perform([req])
                guard let feature = (req.results as? [VNCoreMLFeatureValueObservation])?.first?.featureValue.multiArrayValue,
                      feature.count > 0, feature.count <= 4096 else {
                    Task { @MainActor in self.finishProcess(faces: 1, liveness: liveness, vector: nil, score: nil, message: "Invalid embedding output (1–4096).", enrollMode: enrollMode) }
                    return
                }
                let vector = (0..<feature.count).map { feature[$0].doubleValue }
                guard FaceMath.cosine(vector, vector) != nil else {
                    Task { @MainActor in self.finishProcess(faces: 1, liveness: liveness, vector: nil, score: nil, message: "Invalid embedding vector.", enrollMode: enrollMode) }
                    return
                }
                if enrollMode {
                    outcome = (1, liveness, vector, nil, "Encrypted reference enrolled locally.")
                } else if let existingTemplate {
                    let sim = FaceMath.cosine(existingTemplate, vector)
                    outcome = (1, liveness, nil, sim, "Similarity computed locally; not system authentication.")
                } else {
                    outcome = (1, liveness, nil, nil, "Embedding obtained. Enroll a reference first.")
                }
            } catch {
                outcome = (nil, nil, nil, nil, error.localizedDescription)
            }
            Task { @MainActor in
                self.finishProcess(
                    faces: outcome.faces,
                    liveness: outcome.liveness,
                    vector: outcome.vector,
                    score: outcome.score,
                    message: outcome.message,
                    enrollMode: enrollMode
                )
            }
        }
    }

    private func finishProcess(faces: Int?, liveness: Bool?, vector: [Double]?, score: Double?, message: String, enrollMode: Bool) {
        if stopRequested { busy = false; enrollNext = false; stop(); return }
        self.faces = faces
        self.livenessPassed = liveness
        self.score = score
        self.status = message
        if enrollMode, let vector {
            do {
                try saveEncryptedTemplate(vector)
                self.template = vector
                self.enrolled = true
            } catch {
                self.status = "Could not save the encrypted reference. " + error.localizedDescription
            }
        }
        self.busy = false
        self.enrollNext = false
        if stopRequested { stop() }
    }

    private func saveEncryptedTemplate(_ vector: [Double]) throws {
        let raw = try JSONEncoder().encode(vector)
        let key: SymmetricKey
        if let existing = KeychainStore.readData(keyAccount, service: biometricService) {
            key = SymmetricKey(data: existing)
        } else {
            key = SymmetricKey(size: .bits256)
            let keyData = key.withUnsafeBytes { Data($0) }
            try KeychainStore.saveData(keyData, account: keyAccount, service: biometricService)
        }
        guard let sealed = try AES.GCM.seal(raw, using: key).combined else {
            throw CocoaError(.fileWriteUnknown)
        }
        UserDefaults.standard.set(sealed, forKey: blobKey)
    }

    private func loadEncryptedTemplate() {
        guard let sealedData = UserDefaults.standard.data(forKey: blobKey),
              let keyData = KeychainStore.readData(keyAccount, service: biometricService) else { return }
        let key = SymmetricKey(data: keyData)
        if let box = try? AES.GCM.SealedBox(combined: sealedData),
           let raw = try? AES.GCM.open(box, using: key),
           let vector = try? JSONDecoder().decode([Double].self, from: raw) {
            self.template = vector
            self.enrolled = true
        }
    }
}

struct CameraPreview: NSViewRepresentable {
    let session: AVCaptureSession
    func makeNSView(context: Context) -> NSView {
        let v = NSView()
        v.wantsLayer = true
        let layer = AVCaptureVideoPreviewLayer(session: session)
        layer.videoGravity = .resizeAspectFill
        v.layer = layer
        return v
    }
    func updateNSView(_ nsView: NSView, context: Context) {
        (nsView.layer as? AVCaptureVideoPreviewLayer)?.session = session
    }
}

struct FaceView: View {
    @ObservedObject var store: FaceStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showSetup = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 20) {
                TimelineView(.animation(minimumInterval: 1 / 24, paused: reduceMotion || !store.cameraRunning)) { time in
                    let phase = reduceMotion ? 0 : time.date.timeIntervalSinceReferenceDate
                    ZStack {
                        Ellipse().fill(Color.indigo.opacity(0.18))
                        if store.cameraRunning {
                            CameraPreview(session: store.session).clipShape(Ellipse())
                        } else {
                            Image(systemName: "person.crop.circle").font(.system(size: 46, weight: .thin))
                        }
                        Ellipse().strokeBorder(Color.teal.opacity(0.4), lineWidth: 2)
                        if store.cameraRunning {
                            Ellipse().trim(from: 0.08, to: 0.40)
                                .stroke(Color.mint, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                                .rotationEffect(.degrees(180))
                                .opacity(reduceMotion ? 1 : 0.7 + 0.3 * sin(phase * 2))
                            if store.busy {
                                Capsule().fill(.mint).frame(width: 66, height: 2)
                                    .offset(y: reduceMotion ? 0 : sin(phase * 6) * 32)
                            }
                        }
                    }
                }
                .frame(width: 94, height: 112)
                .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 8) {
                    Label("Nexus Face", systemImage: "viewfinder").font(.headline)
                    Text(store.status).font(.callout).foregroundStyle(.secondary)
                    if let score = store.score {
                        Text(String(format: "Reference similarity  %.3f", score)).monospacedDigit()
                    } else if store.cameraRunning, !store.busy, let faces = store.faces {
                        Text("Faces detected: \(faces)").font(.caption)
                    }
                    HStack {
                        Button(store.cameraRunning ? (store.enrolled && store.modelLoaded ? "Compare face" : "Scan face") : "Start camera") {
                            if store.cameraRunning { store.capture() } else { store.start() }
                        }.buttonStyle(.borderedProminent).tint(.indigo).disabled(store.busy)
                        if store.cameraRunning { Button("Stop") { store.stop() } }
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(14)
            .background(Color.indigo.opacity(0.12), in: RoundedRectangle(cornerRadius: 16))
            DisclosureGroup("Local enrollment", isExpanded: $showSetup) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Choose a face embedding model, start the camera, then save a reference for comparison.").font(.caption)
                    HStack {
                        Button(store.modelLoaded ? "Change model…" : "Choose model…") { store.chooseModel() }
                        Button("Save reference") { store.capture(enroll: true) }.disabled(!store.cameraRunning || !store.modelLoaded)
                        Button("Clear reference") { store.clearEnrollment() }.disabled(!store.enrolled)
                    }.disabled(store.busy)
                }.padding(.vertical, 6)
            }
            Text("On-device comparison for Mac Nexus. Device unlock is managed by macOS.").font(.caption).foregroundStyle(.secondary)
        }.onDisappear { store.stop() }
    }
}
