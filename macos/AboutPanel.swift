import SwiftUI

struct AboutPanel:View {
    @State private var selectedLicense = "LICENSE"
    @ObservedObject private var checker = ReleaseChecker.shared
    @AppStorage("checkStableReleases") private var automatic = false
    private var license:String {
        guard let path = Bundle.main.path(forResource:selectedLicense,ofType:nil), let text = try? String(contentsOfFile:path,encoding:.utf8) else { return "License text is unavailable in this bundle." }
        return text
    }
    var body:some View {
        VStack(alignment:.leading,spacing:20) {
            HStack(spacing:18) {

                VStack(alignment:.leading,spacing:6) { Text("Sushi Control").font(.title.bold()).accessibilityAddTraits(.isHeader); Text("Version \(ReleaseChecker.version) (\(ReleaseChecker.build)) · Apple Silicon").foregroundStyle(.secondary); Text("Native controls for your local Sushi server.") }
                Spacer()
            }
            HStack {
                Link("Sushi on GitHub",destination:URL(string:"https://github.com/beamivalice/sushi")!)
                Spacer()
                Link("Documentation",destination:URL(string:"https://github.com/sudo-holla/sushi-control#readme")!)
                Spacer()
                Link("Report an Issue",destination:URL(string:"https://github.com/sudo-holla/sushi-control/issues")!)
            }
            VStack(alignment:.leading,spacing:6) {
                HStack {
                    Button(checker.checking ? "Checking…" : "Check for Updates") { checker.check() }.disabled(checker.checking)
                    Text(checker.status).foregroundStyle(.secondary)
                }
                ReleaseNotice()
                Toggle("Check GitHub daily while the app is open",isOn:$automatic)
                    .onChange(of:automatic) { _,_ in checker.schedule() }
                Text("Requests public release information only. Installation is manual.").font(.caption).foregroundStyle(.secondary)
            }
            Divider()
            Text("Licenses & acknowledgements").font(.headline)
            Picker("Document",selection:$selectedLicense) { Text("MIT License").tag("LICENSE"); Text("Apache 2.0").tag("LICENSE-APACHE-2.0"); Text("Third-party notices").tag("NOTICE") }.pickerStyle(.segmented)
            SushiScrollView { Text(license).font(.system(.caption,design:.monospaced)).textSelection(.enabled).frame(maxWidth:.infinity,alignment:.leading).padding(14) }.background(Color(nsColor:.textBackgroundColor),in:RoundedRectangle(cornerRadius:10))
        }.padding(24).frame(minWidth:620,minHeight:540)
    }
}

@MainActor final class ReleaseChecker:ObservableObject {
    static let shared = ReleaseChecker()
    static var version:String { Bundle.main.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String ?? "0.2.0" }
    static var build:String { Bundle.main.object(forInfoDictionaryKey:"CFBundleVersion") as? String ?? "—" }
    static let releases = URL(string:"https://github.com/sudo-holla/sushi-control/releases/latest")!
    @Published var status = ""
    @Published var checking = false
    @Published var available:String?
    private var timer:Timer?
    func schedule() {
        timer?.invalidate()
        guard UserDefaults.standard.bool(forKey:"checkStableReleases") else { return }
        checkIfDue()
        timer = Timer.scheduledTimer(withTimeInterval:3600,repeats:true) { _ in
            Task { @MainActor in ReleaseChecker.shared.checkIfDue() }
        }
    }
    private func checkIfDue() {
        let defaults = UserDefaults.standard
        guard defaults.bool(forKey:"checkStableReleases") else { return }
        if let tag = defaults.string(forKey:"lastStableRelease"), ReleaseVersion.isNewer(tag,than:Self.version) == true { available = tag }
        if let last = defaults.object(forKey:"lastStableCheck") as? Date, (0..<86400).contains(Date().timeIntervalSince(last)) { return }
        check()
    }
    func check() {
        guard !checking else { return }
        checking = true
        UserDefaults.standard.set(Date(),forKey:"lastStableCheck")
        Task {
            defer { checking = false }
            let config = URLSessionConfiguration.ephemeral
            config.httpShouldSetCookies = false
            config.httpCookieStorage = nil
            config.urlCredentialStorage = nil
            config.urlCache = nil
            config.timeoutIntervalForResource = 20
            let session = URLSession(configuration:config,delegate:LocalRedirectPolicy(),delegateQueue:nil)
            defer { session.invalidateAndCancel() }
            do {
                let url = URL(string:"https://api.github.com/repos/sudo-holla/sushi-control/releases/latest")!
                var request = URLRequest(url:url)
                request.setValue("Sushi-Control",forHTTPHeaderField:"User-Agent")
                let (bytes,response) = try await session.bytes(for:request)
                guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
                var data = Data()
                for try await byte in bytes {
                    guard data.count < 512*1024 else { throw URLError(.dataLengthExceedsMaximum) }
                    data.append(byte)
                }
                struct Release:Decodable { let tag_name:String; let draft:Bool; let prerelease:Bool }
                let release = try JSONDecoder().decode(Release.self,from:data)
                guard !release.draft, !release.prerelease, let newer = ReleaseVersion.isNewer(release.tag_name,than:Self.version) else { throw URLError(.cannotParseResponse) }
                UserDefaults.standard.set(release.tag_name,forKey:"lastStableRelease")
                available = newer ? release.tag_name : nil
                status = newer ? "A newer version is available." : "You’re up to date."
            } catch { status = "Couldn’t check GitHub. Try again later." }
        }
    }
}

struct ReleaseNotice:View {
    @ObservedObject var checker = ReleaseChecker.shared
    var body:some View {
        if let tag = checker.available {
            Link("Sushi Control \(tag) available · View release",destination:ReleaseChecker.releases)
        }
    }
}
