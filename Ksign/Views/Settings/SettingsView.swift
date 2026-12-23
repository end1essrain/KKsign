//
//  SettingsView.swift
//  Ksign
//

import SwiftUI
import NimbleViews
import UIKit

struct SettingsView: View {
    @AppStorage("signingDeviceUDID") private var _deviceUDID: String = ""
    @AppStorage("feather.selectedCert") private var _storedSelectedCert: Int = 0
    @FetchRequest(
        entity: CertificatePair.entity(),
        sortDescriptors: [NSSortDescriptor(keyPath: \CertificatePair.date, ascending: false)],
        animation: .snappy
    ) private var _certificates: FetchedResults<CertificatePair>

    private var selectedCertificate: CertificatePair? {
        guard _storedSelectedCert >= 0, _storedSelectedCert < _certificates.count else {
            return nil
        }
        return _certificates[_storedSelectedCert]
    }

    var body: some View {
        NBNavigationView(.localized("Settings")) {
            Form {
                NBSection("设备 UDID") {
                    TextField("输入或粘贴 UDID", text: $_deviceUDID)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                    HStack(spacing: 12) {
                        Button {
                            UIApplication.open(URL(string: "https://p12.iggos.cn/udid.mobileconfig")!)
                        } label: {
                            Text("获取 UDID").font(.system(size: 13, weight: .bold))
                                .frame(maxWidth: .infinity).padding(.vertical, 8)
                        }
                        .buttonStyle(.plain).foregroundStyle(.white)
                        .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 10))
                        .frame(width: 112)

                        Button {
                            _deviceUDID = UIPasteboard.general.string ?? _deviceUDID
                        } label: {
                            Text("粘贴").font(.system(size: 13, weight: .bold))
                                .frame(maxWidth: .infinity).padding(.vertical, 8)
                        }
                        .buttonStyle(.plain).foregroundStyle(Color.accentColor)
                        .background(Color.accentColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
                        .frame(width: 112)
                    }
                    .frame(maxWidth: .infinity).padding(.horizontal, 20)
                }

                Section {
                    NavigationLink(destination: AppearanceView()) {
                        Label(.localized("Appearance"), systemImage: "paintbrush")
                    }
                }

                NBSection(.localized("Certificates")) {
                    if let cert = selectedCertificate {
                        CertificatesCellView(cert: cert)
                    } else {
                        Text(.localized("No Certificate"))
                            .font(.footnote)
                            .foregroundColor(.disabled())
                    }
                    NavigationLink(destination: CertificatesView()) {
                        Label(.localized("Certificates"), systemImage: "key.horizontal")
                    }
                } footer: {
                    Text(.localized("Add and manage certificates used for signing applications."))
                }

                NBSection(.localized("Features")) {
                    NavigationLink(destination: LogsView(manager: LogsManager.shared)) {
                        Label(.localized("Logs"), systemImage: "apple.terminal")
                    }
                    NavigationLink(destination: AppFeaturesView()) {
                        Label(.localized("App Features"), systemImage: "sparkles")
                    }
                    NavigationLink(destination: ConfigurationView()) {
                        Label(.localized("Signing Options"), systemImage: "gear")
                    }
                    NavigationLink(destination: ArchiveView()) {
                        Label(.localized("Archive & Extraction"), systemImage: "archivebox")
                    }
                    NavigationLink(destination: InstallationView()) {
                        Label(.localized("Installation"), systemImage: "server.rack")
                    }
                }

                Section {
                    NavigationLink(destination: ResetView()) {
                        Label(.localized("Reset"), systemImage: "trash")
                    }
                } footer: {
                    Text("Reset the applications sources, certificates, apps, and general contents.")
                }
                _feedback()
            }
        }
    }

    @ViewBuilder
    private func _feedback() -> some View {
        Section {
            NavigationLink(destination: AboutNyaView()) {
                Label(.localized("About"), systemImage: "info.circle")
            }
        }
    }

}
