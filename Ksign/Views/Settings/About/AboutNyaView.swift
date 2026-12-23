//
//  AboutNyaView.swift
//  Ksign
//

import SwiftUI
import NimbleViews
import NimbleJSON

struct AboutNyaView: View {
    var body: some View {
        NBList(.localized("About")) {
            Section {
                VStack {
                    Image(uiImage: (UIImage(named: Bundle.main.iconFileName ?? ""))!)
                        .appIconStyle(size: 72)

                    Text(Bundle.main.exec)
                        .font(.largeTitle)
                        .bold()
                        .foregroundStyle(.accent)

                    HStack(spacing: 4) {
                        Text("Version")
                        Text(Bundle.main.version)
                    }
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                    Button {
                        _showPatchNotes()
                    } label: {
                        Text("Show patch notes").bg()
                    }
                    .font(.footnote)
                    .padding(.top, 4)
                    .tint(.accent)
                }
            }
            .frame(maxWidth: .infinity)
            .listRowBackground(EmptyView())
        }
    }

    private func _showPatchNotes() {
        UIAlertController.showAlertWithOk(
            title: .localized("Version \\(Bundle.main.version)"),
            message: .localized("This version introduces:\\n\\n- Optimization for iOS 26\\n- Bulk installation support for multiple apps\\n- idevice installation method\\n- Custom injection path & support for injecting tweaks into App Extensions\\n- Support for .bundle files as tweaks (copied directly into the app bundle)\\n- rsd support\\n- Fix empty display name handling in Info.plist\\n- Fix URL scheme issues for Ksign\\n- Fix codesigning errors on specific apps with unusual bundle structures\\n- Localization updates for German, Russian, Arabic, and Vietnamese"),
            isCancel: true
        )
    }
}
