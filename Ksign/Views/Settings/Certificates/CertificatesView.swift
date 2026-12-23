//
//  CertificatesView.swift
//  Feather
//
//  Created by samara on 15.04.2025.
//

import SwiftUI
import NimbleViews
import UIKit

// MARK: - View
struct CertificatesView: View {
	@AppStorage("feather.selectedCert") private var _storedSelectedCert: Int = 0
	
	@State private var _isAddingPresenting = false
	@State private var _isFetchingRemote = false
	@State private var _remoteItems: [(name: String, p12: Data, provision: Data, password: String)] = []
	@State private var _remoteError: String?
	@State private var _isSelectedInfoPresenting: CertificatePair?

	// MARK: Fetch
	@FetchRequest(
		entity: CertificatePair.entity(),
		sortDescriptors: [NSSortDescriptor(keyPath: \CertificatePair.date, ascending: false)],
		animation: .snappy
	) private var certificates: FetchedResults<CertificatePair>
	
	//
	private var _bindingSelectedCert: Binding<Int>?
	private var _selectedCertBinding: Binding<Int> {
		_bindingSelectedCert ?? $_storedSelectedCert
	}
	
	init(selectedCert: Binding<Int>? = nil) {
		self._bindingSelectedCert = selectedCert
	}
	
	// MARK: Body
	var body: some View {
		certificateGrid
			.navigationTitle(.localized("Certificates"))
			.navigationBarTitleDisplayMode(.inline)
			.overlay { emptyStateOverlay }
			.toolbar { certificateToolbar }
			.sheet(item: $_isSelectedInfoPresenting) { cert in
				CertificatesInfoView(cert: cert)
			}
			.sheet(isPresented: $_isAddingPresenting) {
				CertificatesAddView()
					.presentationDetents([.medium])
			}
			.confirmationDialog(
				"选择要导入的证书",
				isPresented: _remoteItemsPresented,
				actions: { remoteCertificateActions },
				message: { Text("检测到两个账号均有证书\\n请选择要导入的证书\\n两个账号的证书相互独立") }
			)
			.alert(
				"远程获取失败",
				isPresented: _remoteErrorPresented,
				actions: { Button("好", role: .cancel) { _remoteError = nil } },
				message: { Text(_remoteError ?? "") }
			)
	}

	private var certificateGrid: some View {
		NBGrid {
			ForEach(Array(certificates.enumerated()), id: \.element.uuid) { index, cert in
				_cellButton(for: cert, at: index)
			}
		}
	}

	@ViewBuilder
	private var emptyStateOverlay: some View {
		if certificates.isEmpty {
			if #available(iOS 17, *) {
				ContentUnavailableView {
					Label(.localized("No Certificates"), systemImage: "questionmark.folder.fill")
				} description: {
					Text(.localized("Get started signing by importing your first certificate."))
				} actions: {
					Button {
						_isAddingPresenting = true
					} label: {
						Text("Import").bg()
					}
				}
			}
		}
	}

	@ToolbarContentBuilder
	private var certificateToolbar: some ToolbarContent {
		if _bindingSelectedCert == nil {
			ToolbarItem(placement: .topBarTrailing) {
				Menu {
					Button("本地导入", systemImage: "key.horizontal") {
						_isAddingPresenting = true
					}
					Button("远程获取证书", systemImage: "icloud.and.arrow.down") {
						Task { await _fetchRemoteCertificates() }
					}
					.disabled(_isFetchingRemote)
				} label: {
					Image(systemName: "plus").font(.system(size: 18, weight: .bold))
				}
			}
		}
		if !certificates.isEmpty {
			NBToolbarButton(
				systemImage: "arrow.counterclockwise",
				style: .icon,
				placement: .topBarTrailing
			) {
				for cert in certificates {
					Storage.shared.revokagedCertificate(for: cert)
				}
			}
		}
	}

	private var _remoteItemsPresented: Binding<Bool> {
		Binding(
			get: { !_remoteItems.isEmpty },
			set: { isPresented in
				if !isPresented { _remoteItems = [] }
			}
		)
	}

	@ViewBuilder
	private var remoteCertificateActions: some View {
		ForEach(_remoteItems.indices, id: \.self) { index in
			Button(_remoteItems[index].name) {
				let item = _remoteItems[index]
				_remoteItems = []
				Task { await _importRemote(item) }
			}
		}
		if _remoteItems.count > 1 {
			Button("全部导入") {
				let items = _remoteItems
				_remoteItems = []
				Task {
					for item in items {
						await _importRemote(item)
					}
				}
			}
		}
		Button("取消", role: .cancel) { _remoteItems = [] }
	}

	private var _remoteErrorPresented: Binding<Bool> {
		Binding(
			get: { _remoteError != nil },
			set: { isPresented in
				if !isPresented { _remoteError = nil }
			}
		)
	}
}

extension CertificatesView {
	@ViewBuilder
	private func _cellButton(for cert: CertificatePair, at index: Int) -> some View {
		Button {
			_selectedCertBinding.wrappedValue = index
		} label: {
			CertificatesCellView(
				cert: cert
			)
			.padding()
			.background(
				RoundedRectangle(cornerRadius: _cornerRadius)
					.fill(Color(uiColor: .quaternarySystemFill))
			)
			.overlay(
				RoundedRectangle(cornerRadius: _cornerRadius)
					.strokeBorder(
						_selectedCertBinding.wrappedValue == index ? Color.accentColor : Color.clear,
						lineWidth: 2
					)
			)
			.contextMenu {
				_contextActions(for: cert)
				Divider()
				_actions(for: cert)
			}
			.animation(.smooth, value: _selectedCertBinding.wrappedValue)
		}
		.buttonStyle(.plain)
	}
    
    private var _cornerRadius: CGFloat {
        if #available(iOS 26.0, *) {
            return 28.0
        } else {
            return 17.0
        }
    }
    
	@ViewBuilder
	private func _actions(for cert: CertificatePair) -> some View {
		Button(role: .destructive) {
			if certificates.count == 1 {
                UIAlertController.showAlertWithOk(
                    title: .localized("You don't want to do this!"),
                    message: .localized("You don't want to delete your only certificate, right >.<?"),
                    isCancel: true
                )
            } else {
                Storage.shared.deleteCertificate(for: cert)
            }
		} label: {
			Label(.localized("Delete"), systemImage: "trash")
		}
	}
	
	@ViewBuilder
	private func _contextActions(for cert: CertificatePair) -> some View {
		Button {
			_isSelectedInfoPresenting = cert
		} label: {
			Label(.localized("Get Info"), systemImage: "info.circle")
		}
	}
	

}

extension CertificatesView {
    private func _fetchRemoteCertificates() async {
        guard !_isFetchingRemote else { return }
        _isFetchingRemote = true
        defer { _isFetchingRemote = false }
        let udid = UserDefaults.standard.string(forKey: "signingDeviceUDID") ?? ""
        guard !udid.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            _remoteError = "请先在设置中填写设备 UDID。"
            return
        }
        do {
            let url = URL(string: "https://cert-api-proxy.hongchadaren.workers.dev/")!
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.timeoutInterval = 60
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONSerialization.data(withJSONObject: ["udid": udid])
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode),
                  let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let payload = json["data"] as? [String: Any],
                  let accounts = payload["accounts"] as? [[String: Any]],
                  (json["code"] as? Int ?? (json["code"] as? NSNumber)?.intValue ?? 1) == 1 else {
                throw NSError(domain: "KKsignRemote", code: 1, userInfo: [NSLocalizedDescriptionKey: "代理响应无效或请求失败。"])
            }
            var found: [(name: String, p12: Data, provision: Data, password: String)] = []
            for (accountIndex, account) in accounts.enumerated() where (account["available"] as? Bool) == true {
                guard let cert = account["certificate"] as? [String: Any],
                      let p12String = cert["p12"] as? String, let p12 = Data(base64Encoded: p12String),
                      let profileString = cert["mobileprovision"] as? String, let profile = Data(base64Encoded: profileString) else { continue }
                let name = "账号\(accountIndex + 1)"
                if let state = cert["state"] as? Bool, !state { continue }
                if let status = cert["status"] as? String, status != "normal" { continue }
                found.append((name, p12, profile, (cert["p12_password"] as? String) ?? "1"))
            }
            guard !found.isEmpty else {
                throw NSError(domain: "KKsignRemote", code: 2, userInfo: [NSLocalizedDescriptionKey: "两个账号都没有可用证书。"])
            }
            if found.count == 1 { await _importRemote(found[0]) } else { _remoteItems = found }
        } catch { _remoteError = error.localizedDescription }
    }

    private func _importRemote(_ item: (name: String, p12: Data, provision: Data, password: String)) async {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let p12URL = directory.appendingPathComponent("remote.p12")
        let provisionURL = directory.appendingPathComponent("remote.mobileprovision")
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try item.p12.write(to: p12URL)
            try item.provision.write(to: provisionURL)
            guard FR.checkPasswordForCertificate(for: p12URL, with: item.password, using: provisionURL) else {
                throw NSError(domain: "KKsignRemote", code: 3, userInfo: [NSLocalizedDescriptionKey: "远程证书密码验证失败：\(item.name)"])
            }
            let handler = CertificateFileHandler(key: p12URL, provision: provisionURL, password: item.password, nickname: item.name)
            try await handler.copy()
            try await handler.addToDatabase()
            try? FileManager.default.removeItem(at: directory)
        } catch {
            _remoteError = error.localizedDescription
            try? FileManager.default.removeItem(at: directory)
        }
    }
}
