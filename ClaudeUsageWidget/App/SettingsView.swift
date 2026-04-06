import SwiftUI

struct SettingsView: View {
    @State private var apiKey: String = ""
    @State private var isSaved = false
    @State private var showKey = false

    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Anthropic Admin API Key")
                        .font(.headline)

                    Text("Required to fetch usage data. Create one at console.anthropic.com under Settings > Admin Keys.")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    HStack {
                        if showKey {
                            TextField("sk-ant-admin-...", text: $apiKey)
                                .textFieldStyle(.roundedBorder)
                                .font(.system(.body, design: .monospaced))
                        } else {
                            SecureField("sk-ant-admin-...", text: $apiKey)
                                .textFieldStyle(.roundedBorder)
                                .font(.system(.body, design: .monospaced))
                        }

                        Button(action: { showKey.toggle() }) {
                            Image(systemName: showKey ? "eye.slash" : "eye")
                        }
                        .buttonStyle(.borderless)
                    }

                    HStack {
                        Button("Save Key") {
                            saveKey()
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(apiKey.isEmpty)

                        if isSaved {
                            Label("Saved", systemImage: "checkmark.circle.fill")
                                .foregroundStyle(.green)
                                .font(.caption)
                        }

                        Spacer()

                        Button("Clear Key", role: .destructive) {
                            clearKey()
                        }
                        .buttonStyle(.bordered)
                    }
                }
                .padding(.vertical, 8)
            }

            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Widget Setup")
                        .font(.headline)

                    Text("After saving your API key:")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    VStack(alignment: .leading, spacing: 4) {
                        instructionRow("1", "Right-click your desktop or click the time in menu bar")
                        instructionRow("2", "Select \"Edit Widgets...\"")
                        instructionRow("3", "Search for \"Claude Usage\"")
                        instructionRow("4", "Drag the widget to your desktop or Notification Center")
                    }
                }
                .padding(.vertical, 8)
            }
        }
        .formStyle(.grouped)
        .frame(width: 480, height: 380)
        .onAppear {
            loadKey()
        }
    }

    private func instructionRow(_ number: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text(number)
                .font(.system(.caption, design: .rounded).bold())
                .foregroundStyle(.white)
                .frame(width: 18, height: 18)
                .background(Color.accentColor, in: Circle())
            Text(text)
                .font(.caption)
        }
    }

    private func saveKey() {
        let saved = KeychainHelper.save(key: "admin_api_key", value: apiKey)
        if saved {
            // Also save to shared defaults for widget access
            AppGroupConstants.sharedDefaults?.set(apiKey, forKey: AppGroupConstants.apiKeyKey)
            isSaved = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                isSaved = false
            }
        }
    }

    private func clearKey() {
        KeychainHelper.delete(key: "admin_api_key")
        AppGroupConstants.sharedDefaults?.removeObject(forKey: AppGroupConstants.apiKeyKey)
        apiKey = ""
    }

    private func loadKey() {
        if let key = KeychainHelper.load(key: "admin_api_key") {
            apiKey = key
        } else if let key = AppGroupConstants.sharedDefaults?.string(forKey: AppGroupConstants.apiKeyKey) {
            apiKey = key
        }
    }
}
