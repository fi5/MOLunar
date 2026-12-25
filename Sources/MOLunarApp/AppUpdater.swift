import AppKit
import Foundation
import MOLunarCore
import SwiftUI

private struct GitHubReleaseResponse: Decodable {
    let tagName: String
    let htmlURL: String
    let name: String?

    enum CodingKeys: String, CodingKey {
        case tagName = "tag_name"
        case htmlURL = "html_url"
        case name
    }
}

/// 应用版本更新检查器（基于 GitHub Releases API）
@MainActor
final class AppUpdater: ObservableObject {
    @Published var isChecking: Bool = false
    @Published var latestVersion: String?
    @Published var releaseURL: URL?
    @Published var hasUpdate: Bool = false
    @Published var statusMessage: String = ""

    private let defaults = UserDefaults.standard
    #if OFFLINE_BUILD
    // 离线版不包含任何外部网址
    private let latestReleaseAPI = URL(string: "about:blank")!
    private let repoReleasesPage = URL(string: "about:blank")!
    #else
    private let latestReleaseAPI = URL(string: "https://api.github.com/repos/fi5/MOLunar/releases/latest")!
    private let repoReleasesPage = URL(string: "https://github.com/fi5/MOLunar/releases")!
    #endif

    private enum Keys {
        static let lastCheckAt = "appUpdateLastCheckAt"
    }

    var currentVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
    }

    /// 静默自动检查（24 小时内最多一次）
    func autoCheckIfNeeded(enabled: Bool, now: Date = Date()) async {
        guard enabled, !BuildFlavor.isOffline else { return }
        if let last = defaults.object(forKey: Keys.lastCheckAt) as? Date,
           now.timeIntervalSince(last) < 24 * 3600 {
            return
        }
        await checkForUpdates(silent: true)
    }

    /// 检查最新版本（silent=true 时无更新或失败不提示文案）
    func checkForUpdates(silent: Bool = false) async {
        guard !BuildFlavor.isOffline, !isChecking else { return }
        isChecking = true
        if !silent {
            statusMessage = "正在检查新版本…"
        }
        defer { isChecking = false }

        defaults.set(Date(), forKey: Keys.lastCheckAt)

        var request = URLRequest(url: latestReleaseAPI, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 8)
        request.setValue("MOLunar/\(currentVersion)", forHTTPHeaderField: "User-Agent")
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                if !silent { statusMessage = "检查失败，网络响应异常" }
                return
            }
            if http.statusCode == 404 {
                hasUpdate = false
                latestVersion = nil
                if !silent { statusMessage = "当前已是最新版本（v\(currentVersion)）" }
                return
            }
            guard (200...299).contains(http.statusCode) else {
                if !silent { statusMessage = "检查失败（HTTP \(http.statusCode)）" }
                return
            }

            let release = try JSONDecoder().decode(GitHubReleaseResponse.self, from: data)
            let remoteVersion = release.tagName.trimmingCharacters(in: .whitespacesAndNewlines)
            latestVersion = remoteVersion
            releaseURL = URL(string: release.htmlURL) ?? repoReleasesPage

            if AppVersionComparator.isNewer(latest: remoteVersion, than: currentVersion) {
                hasUpdate = true
                statusMessage = "发现新版本 \(remoteVersion)（当前 v\(currentVersion)）"
            } else {
                hasUpdate = false
                if !silent { statusMessage = "当前已是最新版本（v\(currentVersion)）" }
            }
        } catch {
            if !silent { statusMessage = "检查失败：\(error.localizedDescription)" }
        }
    }

    func openReleasePage() {
        guard !BuildFlavor.isOffline else { return }
        NSWorkspace.shared.open(releaseURL ?? repoReleasesPage)
    }
}
