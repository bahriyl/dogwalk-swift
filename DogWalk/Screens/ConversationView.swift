// Screens/ConversationView.swift
import SwiftUI
import PhotosUI
import CoreLocation
import Combine

struct ConversationView: View {
    var thread: ChatThread

    @State private var messages: [ChatMessage] = []
    @State private var draft: String = ""
    @State private var isLoading = false
    @State private var sendError: String?
    @State private var showPhotoPicker = false
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var locationManager = CLLocationManager()
    @State private var isRequestingLocation = false
    @State private var pendingLocationRequest = false
    @StateObject private var locationProxy = LocationProxy()

    var body: some View {
        VStack(spacing: 0) {
            // Top bar
            HStack(spacing: 12) {
                Avatar(symbol: "person.circle.fill", size: 36)
                VStack(alignment: .leading, spacing: 2) {
                    Text(thread.peerName).font(AppFont.h1)
                    Text("TODAY").font(AppFont.body).foregroundStyle(.primary.opacity(0.6))
                }
                Spacer()
            }
            .padding(16)

            // Messages
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 10) {
                        if isLoading && messages.isEmpty {
                            ProgressView().padding(.top, 40)
                        } else {
                            ForEach(messages) { msg in
                                ChatBubble(message: msg)
                                    .id(msg.id)
                            }
                        }
                    }
                    .padding(.horizontal, 8)
                    .padding(.bottom, 8)
                }
                .onChange(of: messages.count) { _ in
                    if let last = messages.last { proxy.scrollTo(last.id, anchor: .bottom) }
                }
            }

            if let sendError {
                Text(sendError)
                    .font(AppFont.body)
                    .foregroundStyle(.red)
                    .padding(.horizontal, 16)
            }

            Divider()

            // Input
            ChatInputBar(text: $draft, onSend: {
                Task { await sendCurrentDraft() }
            }, onPickPhoto: {
                showPhotoPicker = true
            }, onShareLocation: {
                pendingLocationRequest = true
            })
        }
        .background(Color.warmBG.ignoresSafeArea())
        .navigationBarBackButtonHidden(false)
        .task { await loadMessages() }
        .photosPicker(isPresented: $showPhotoPicker, selection: $selectedPhotoItem, matching: .images, preferredItemEncoding: .automatic)
        .onChange(of: selectedPhotoItem) { oldValue, newValue in
            guard let item = newValue else { return }
            Task { await handlePickedPhoto(item) }
        }
        .onChange(of: pendingLocationRequest) { _, newValue in
            guard newValue else { return }
            pendingLocationRequest = false
            requestAndSendLocation()
        }
    }

    // MARK: - Networking

    private func loadMessages() async {
        isLoading = true
        sendError = nil
        do {
            messages = try await ChatService.shared.fetchMessages(chatId: thread.chatId)
        } catch {
            print("[ConversationView] loadMessages error:", error)
            sendError = error.localizedDescription
        }
        isLoading = false
    }

    private func sendCurrentDraft() async {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        let sendingText = text
        draft = ""
        sendError = nil

        do {
            let sent = try await ChatService.shared.sendMessage(chatId: thread.chatId, text: sendingText)
            messages.append(sent)
        } catch {
            print("[ConversationView] send error:", error)
            sendError = error.localizedDescription
        }
    }

    private func handlePickedPhoto(_ item: PhotosPickerItem) async {
        do {
            if let data = try await item.loadTransferable(type: Data.self) {
                // Try to send via backend using base64
                do {
                    let sent = try await ChatService.shared.sendPhoto(chatId: thread.chatId, imageData: data)
                    messages.append(sent)
                } catch {
                    // Fallback: append locally if backend not yet updated
                    let msg = ChatMessage(isMe: true, kind: .photoData(data), timestamp: Date())
                    messages.append(msg)
                }
            }
        } catch {
            print("[ConversationView] photo pick error:", error)
            sendError = error.localizedDescription
        }
        selectedPhotoItem = nil
    }

    private func requestAndSendLocation() {
        guard !isRequestingLocation else { return }
        isRequestingLocation = true
        locationManager.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
        locationProxy.start(using: locationManager) { result in
            Task { await handleLocationResult(result) }
        }
    }

    private func handleLocationResult(_ result: Result<CLLocationCoordinate2D, Error>) async {
        await MainActor.run {
            isRequestingLocation = false
        }
        switch result {
        case .success(let coordinate):
            await sendLocationCoordinate(coordinate)
        case .failure(let error):
            await MainActor.run {
                sendError = error.localizedDescription
            }
        }
    }

    private func sendLocationCoordinate(_ coordinate: CLLocationCoordinate2D) async {
        do {
            let sent = try await ChatService.shared.sendLocation(
                chatId: thread.chatId,
                coordinate: coordinate,
                title: "View Location"
            )
            await MainActor.run {
                messages.append(sent)
            }
        } catch {
            await MainActor.run {
                sendError = error.localizedDescription
            }
        }
    }
}

#Preview {
    NavigationStack {
        ConversationView(thread: PreviewChatData.threads[0])
    }
}

fileprivate final class LocationProxy: NSObject, CLLocationManagerDelegate, ObservableObject {
    private var completion: ((Result<CLLocationCoordinate2D, Error>) -> Void)?

    func start(using manager: CLLocationManager, completion: @escaping (Result<CLLocationCoordinate2D, Error>) -> Void) {
        self.completion = completion
        manager.delegate = self

        guard CLLocationManager.locationServicesEnabled() else {
            finish(.failure(NSError(domain: kCLErrorDomain as String, code: CLError.denied.rawValue, userInfo: [NSLocalizedDescriptionKey: "Location Services are disabled. Enable them in Settings."])) , manager: manager)
            return
        }

        evaluateAuthorization(manager.authorizationStatus, manager: manager)
    }

    private func evaluateAuthorization(_ status: CLAuthorizationStatus, manager: CLLocationManager) {
        switch status {
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .denied, .restricted:
            finish(.failure(NSError(domain: kCLErrorDomain as String, code: CLError.denied.rawValue, userInfo: [NSLocalizedDescriptionKey: "Location permission denied. Please enable it in Settings."])) , manager: manager)
        @unknown default:
            finish(.failure(NSError(domain: kCLErrorDomain as String, code: CLError.locationUnknown.rawValue, userInfo: [NSLocalizedDescriptionKey: "Unknown location authorization state."])) , manager: manager)
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        evaluateAuthorization(manager.authorizationStatus, manager: manager)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        finish(.failure(error), manager: manager)
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        if let coord = locations.last?.coordinate {
            finish(.success(coord), manager: manager)
        } else {
            finish(.failure(NSError(domain: kCLErrorDomain as String, code: CLError.locationUnknown.rawValue, userInfo: [NSLocalizedDescriptionKey: "Location unavailable"])), manager: manager)
        }
    }

    private func finish(_ result: Result<CLLocationCoordinate2D, Error>, manager: CLLocationManager) {
        DispatchQueue.main.async {
            self.completion?(result)
            self.cleanup(manager)
        }
    }

    private func cleanup(_ manager: CLLocationManager) {
        manager.delegate = nil
        completion = nil
    }
}
