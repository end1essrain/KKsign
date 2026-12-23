//
//  AboutNyaView.swift
//  Ksign
//

import SwiftUI
import NimbleViews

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


                }
            }
            .frame(maxWidth: .infinity)
            .listRowBackground(EmptyView())
        }
    }

}
