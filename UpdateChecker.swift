import Cocoa

struct ReleaseVersion: Comparable {
    let parts: [Int]
    init?(_ text: String) {
        let value = text.hasPrefix("v") ? String(text.dropFirst()) : text
        let tokens = value.split(separator: ".", omittingEmptySubsequences: false)
        guard (1...4).contains(tokens.count),
              tokens.allSatisfy({ !$0.isEmpty && $0.allSatisfy { $0.isASCII && $0.isNumber } }),
              tokens.allSatisfy({ Int($0) != nil }) else { return nil }
        parts = tokens.map { Int($0)! }
    }
    static func == (a: Self, b: Self) -> Bool { !(a < b) && !(b < a) }
    static func < (a: Self, b: Self) -> Bool {
        for i in 0..<max(a.parts.count, b.parts.count) {
            let x = i < a.parts.count ? a.parts[i] : 0
            let y = i < b.parts.count ? b.parts[i] : 0
            if x != y { return x < y }
        }
        return false
    }
}
private struct GitHubRelease: Decodable {
    let tag_name: String
    let html_url: String
    let draft: Bool
    let prerelease: Bool
}
final class UpdateChecker {
    private let releases = "https://github.com/Podly27/clipboard-koleckem-bt-baterie/releases/"
    private var timer: Timer?
    private var checking = false
    private var prompted = Set<String>()
    private let session: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 15
        config.timeoutIntervalForResource = 20
        return URLSession(configuration: config)
    }()
    func start() {
        check(manual: false)
        timer = Timer.scheduledTimer(withTimeInterval: 6 * 3600, repeats: true) { [weak self] _ in self?.check(manual: false) }
    }
    func check(manual: Bool) {
        guard !checking else { return }
        checking = true
        var request = URLRequest(url: URL(string: "https://api.github.com/repos/Podly27/clipboard-koleckem-bt-baterie/releases/latest")!)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("BT-Battery-UpdateChecker", forHTTPHeaderField: "User-Agent")
        session.dataTask(with: request) { [weak self] data, response, error in
            DispatchQueue.main.async {
                guard let self else { return }
                self.checking = false
                guard error == nil, (response as? HTTPURLResponse)?.statusCode == 200,
                      let data, data.count < 1_048_576,
                      let release = try? JSONDecoder().decode(GitHubRelease.self, from: data),
                      !release.draft, !release.prerelease,
                      let latest = ReleaseVersion(release.tag_name),
                      let current = ReleaseVersion(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""),
                      let url = URL(string: release.html_url),
                      url.scheme == "https", url.host == "github.com",
                      url.path.hasPrefix("/Podly27/clipboard-koleckem-bt-baterie/releases/") else {
                    if manual { self.message(tr("Kontrola se nezdařila", "Update check failed"), tr("Zkontrolujte připojení a zkuste to později. GitHub může dočasně omezit počet dotazů.", "Check your connection and try again later. GitHub may temporarily rate-limit requests.")) }
                    return
                }
                guard latest > current else {
                    if manual { self.message(tr("Aplikace je aktuální", "You're up to date"), release.tag_name) }
                    return
                }
                guard manual || !self.prompted.contains(release.tag_name) else { return }
                self.prompted.insert(release.tag_name)
                let alert = NSAlert()
                alert.messageText = tr("Je dostupná nová verze", "An update is available") + " " + release.tag_name
                alert.informativeText = tr("Otevřít stránku vydání a stáhnout českou nebo anglickou verzi?", "Open the release page to download the Czech or English version?")
                alert.addButton(withTitle: tr("Otevřít ke stažení", "Open download page"))
                alert.addButton(withTitle: tr("Později", "Later"))
                NSApp.activate(ignoringOtherApps: true)
                if alert.runModal() == .alertFirstButtonReturn { NSWorkspace.shared.open(url) }
            }
        }.resume()
    }
    private func message(_ title: String, _ detail: String) {
        let alert = NSAlert()
        alert.messageText = title; alert.informativeText = detail
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }
}
