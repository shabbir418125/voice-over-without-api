import Cocoa
import AVFoundation

// MARK: - Settings

let engineBase = "http://127.0.0.1:8765"

struct VoiceOption {
    let title: String
    let key: String
}

let voiceOptions: [VoiceOption] = [
    VoiceOption(title: "My Voice", key: "my"),
    VoiceOption(title: "Clive", key: "clive")
]

// MARK: - Colors

let colMain = NSColor(white: 0.075, alpha: 1)
let colSidebar = NSColor(white: 0.095, alpha: 1)
let colPanel = NSColor(white: 0.105, alpha: 1)
let colBorder = NSColor(white: 1.0, alpha: 0.12)
let colGreen = NSColor(red: 0.66, green: 0.82, blue: 0.62, alpha: 1)
let colDarkBtn = NSColor(white: 0.19, alpha: 1)
let colTextDim = NSColor(white: 0.62, alpha: 1)

// MARK: - Helpers

func fmtTime(_ t: Double) -> String {
    let total = Int(t)
    return String(format: "%d:%02d", total / 60, total % 60)
}

class BoxView: NSView {
    init(fill: NSColor, border: NSColor?, radius: CGFloat) {
        super.init(frame: .zero)
        wantsLayer = true
        layer?.backgroundColor = fill.cgColor
        layer?.cornerRadius = radius
        if let b = border {
            layer?.borderColor = b.cgColor
            layer?.borderWidth = 1
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

enum ButtonKind {
    case green
    case dark
}

func styleButton(_ b: NSButton, title: String, kind: ButtonKind) {
    b.isBordered = false
    b.wantsLayer = true
    b.layer?.cornerRadius = 8
    b.layer?.backgroundColor = (kind == .green ? colGreen : colDarkBtn).cgColor
    let para = NSMutableParagraphStyle()
    para.alignment = .center
    let textColor: NSColor = (kind == .green) ? NSColor(white: 0.08, alpha: 1) : NSColor.white
    b.attributedTitle = NSAttributedString(string: "     " + title + "     ", attributes: [
        .foregroundColor: textColor,
        .font: NSFont.systemFont(ofSize: 14, weight: .medium),
        .paragraphStyle: para
    ])
}

func makeButton(_ title: String, _ kind: ButtonKind, _ target: AnyObject?, _ action: Selector?) -> NSButton {
    let b = NSButton(title: title, target: target, action: action)
    styleButton(b, title: title, kind: kind)
    b.translatesAutoresizingMaskIntoConstraints = false
    b.heightAnchor.constraint(equalToConstant: 36).isActive = true
    return b
}

func setEnabled(_ b: NSButton, _ on: Bool) {
    b.isEnabled = on
    b.alphaValue = on ? 1.0 : 0.5
}

func makeText(_ s: String, size: CGFloat, weight: NSFont.Weight = .regular, color: NSColor = NSColor.white) -> NSTextField {
    let t = NSTextField(labelWithString: s)
    t.font = NSFont.systemFont(ofSize: size, weight: weight)
    t.textColor = color
    t.translatesAutoresizingMaskIntoConstraints = false
    return t
}

func makeWrap(_ s: String, size: CGFloat, color: NSColor) -> NSTextField {
    let t = NSTextField(wrappingLabelWithString: s)
    t.font = NSFont.systemFont(ofSize: size)
    t.textColor = color
    t.isSelectable = true
    t.translatesAutoresizingMaskIntoConstraints = false
    return t
}

func makeMono(_ s: String) -> NSTextField {
    let t = NSTextField(labelWithString: s)
    t.font = NSFont.monospacedSystemFont(ofSize: 12, weight: .regular)
    t.textColor = colTextDim
    t.translatesAutoresizingMaskIntoConstraints = false
    return t
}

func makePopup(_ items: [String]) -> NSPopUpButton {
    let p = NSPopUpButton(frame: .zero, pullsDown: false)
    p.addItems(withTitles: items)
    return p
}

func pinEdges(_ child: NSView, _ parent: NSView) {
    child.translatesAutoresizingMaskIntoConstraints = false
    parent.addSubview(child)
    NSLayoutConstraint.activate([
        child.leadingAnchor.constraint(equalTo: parent.leadingAnchor),
        child.topAnchor.constraint(equalTo: parent.topAnchor),
        child.trailingAnchor.constraint(equalTo: parent.trailingAnchor),
        child.bottomAnchor.constraint(equalTo: parent.bottomAnchor)
    ])
}

func fillWidth(_ views: [NSView], _ stack: NSStackView) {
    for v in views {
        v.translatesAutoresizingMaskIntoConstraints = false
        v.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
    }
}

func makeHeader(_ title: String) -> NSView {
    let h = NSView()
    h.translatesAutoresizingMaskIntoConstraints = false
    let t = makeText(title, size: 17, weight: .medium)
    let line = BoxView(fill: colBorder, border: nil, radius: 0)
    line.translatesAutoresizingMaskIntoConstraints = false
    h.addSubview(t)
    h.addSubview(line)
    NSLayoutConstraint.activate([
        h.heightAnchor.constraint(equalToConstant: 64),
        t.leadingAnchor.constraint(equalTo: h.leadingAnchor, constant: 28),
        t.centerYAnchor.constraint(equalTo: h.centerYAnchor),
        line.leadingAnchor.constraint(equalTo: h.leadingAnchor),
        line.trailingAnchor.constraint(equalTo: h.trailingAnchor),
        line.bottomAnchor.constraint(equalTo: h.bottomAnchor),
        line.heightAnchor.constraint(equalToConstant: 1)
    ])
    return h
}

func makeSliderRow(_ slider: NSSlider, _ valueLabel: NSTextField) -> NSStackView {
    valueLabel.alignment = .right
    valueLabel.translatesAutoresizingMaskIntoConstraints = false
    valueLabel.widthAnchor.constraint(equalToConstant: 52).isActive = true
    slider.translatesAutoresizingMaskIntoConstraints = false
    slider.setContentHuggingPriority(NSLayoutConstraint.Priority(1), for: .horizontal)
    slider.trackFillColor = colGreen
    let s = NSStackView(views: [slider, valueLabel])
    s.orientation = .horizontal
    s.alignment = .centerY
    s.distribution = .fill
    s.spacing = 8
    return s
}

// MARK: - Controller

final class AppController: NSObject, NSApplicationDelegate {
    var window: NSWindow!
    var engineLabel: NSTextField!

    let voicePopup = makePopup(voiceOptions.map { $0.title })
    let exagSlider = NSSlider(value: 0.5, minValue: 0.25, maxValue: 2.0, target: nil, action: nil)
    let cfgSlider = NSSlider(value: 0.5, minValue: 0.0, maxValue: 1.0, target: nil, action: nil)
    let exagValueLabel = makeText("0.50", size: 12, color: colTextDim)
    let cfgValueLabel = makeText("0.50", size: 12, color: colTextDim)
    let transcriptView = NSTextView(frame: NSRect(x: 0, y: 0, width: 600, height: 300))
    var generateButton: NSButton!
    var playButton: NSButton!
    var downloadButton: NSButton!
    var playerTitle: NSTextField!
    var playerSub: NSTextField!
    var progress: NSProgressIndicator!
    let ttsStatus = makeWrap("", size: 12, color: colTextDim)

    var lastAudio: Data?
    var player: AVAudioPlayer?
    var playShowsPause = false
    var lastVoiceName = ""
    var uiTimer: Timer?
    var healthTimer: Timer?
    var engineProcess: Process?
    var engineStarting = false

    // MARK: Launch

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.appearance = NSAppearance(named: .darkAqua)
        buildMenu()
        buildWindow()
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }

    func applicationWillTerminate(_ notification: Notification) {
        if let p = engineProcess, p.isRunning {
            p.terminate()
        }
    }

    func buildMenu() {
        let mainMenu = NSMenu()

        let appItem = NSMenuItem()
        mainMenu.addItem(appItem)
        let appMenu = NSMenu()
        appItem.submenu = appMenu
        appMenu.addItem(NSMenuItem(title: "Quit Voice Studio", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))

        let editItem = NSMenuItem()
        mainMenu.addItem(editItem)
        let editMenu = NSMenu(title: "Edit")
        editItem.submenu = editMenu
        editMenu.addItem(NSMenuItem(title: "Undo", action: Selector(("undo:")), keyEquivalent: "z"))
        editMenu.addItem(NSMenuItem.separator())
        editMenu.addItem(NSMenuItem(title: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x"))
        editMenu.addItem(NSMenuItem(title: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c"))
        editMenu.addItem(NSMenuItem(title: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v"))
        editMenu.addItem(NSMenuItem(title: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a"))

        NSApp.mainMenu = mainMenu
    }

    func buildWindow() {
        let root = BoxView(fill: colMain, border: nil, radius: 0)

        let sidebar = buildSidebar()
        let main = NSView()
        main.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(sidebar)
        root.addSubview(main)

        NSLayoutConstraint.activate([
            sidebar.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            sidebar.topAnchor.constraint(equalTo: root.topAnchor),
            sidebar.bottomAnchor.constraint(equalTo: root.bottomAnchor),
            sidebar.widthAnchor.constraint(equalToConstant: 220),
            main.leadingAnchor.constraint(equalTo: sidebar.trailingAnchor),
            main.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            main.topAnchor.constraint(equalTo: root.topAnchor),
            main.bottomAnchor.constraint(equalTo: root.bottomAnchor)
        ])

        let page = buildTTSPage()
        pinEdges(page, main)

        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1120, height: 760),
                          styleMask: [.titled, .closable, .miniaturizable, .resizable],
                          backing: .buffered,
                          defer: false)
        window.title = "Voice Studio"
        window.appearance = NSAppearance(named: .darkAqua)
        window.isReleasedWhenClosed = false
        window.minSize = NSSize(width: 920, height: 680)
        window.contentView = root
        window.center()
        window.makeKeyAndOrderFront(nil)

        uiTimer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            self.updateUI()
        }
        healthTimer = Timer.scheduledTimer(withTimeInterval: 3.0, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            self.checkHealth { ok in
                self.refreshEngineLabel(ok)
            }
        }
        checkHealth { ok in
            self.refreshEngineLabel(ok)
        }
    }

    // MARK: Sidebar

    func buildSidebar() -> NSView {
        let sb = BoxView(fill: colSidebar, border: nil, radius: 0)
        sb.translatesAutoresizingMaskIntoConstraints = false

        let brand = makeText("VOICE STUDIO", size: 15, weight: .bold)
        let models = makeText("Models", size: 12, weight: .medium, color: colTextDim)

        let nav = NSButton(title: "", target: nil, action: nil)
        nav.isBordered = false
        nav.alignment = .left
        nav.wantsLayer = true
        nav.layer?.cornerRadius = 8
        nav.layer?.backgroundColor = NSColor(white: 0.22, alpha: 1).cgColor
        let para = NSMutableParagraphStyle()
        para.alignment = .left
        nav.attributedTitle = NSAttributedString(string: "   Text-to-Speech", attributes: [
            .foregroundColor: NSColor.white,
            .font: NSFont.systemFont(ofSize: 14, weight: .medium),
            .paragraphStyle: para
        ])
        nav.translatesAutoresizingMaskIntoConstraints = false
        nav.heightAnchor.constraint(equalToConstant: 38).isActive = true

        engineLabel = makeWrap("Engine: checking...", size: 12, color: colTextDim)
        let localNote = makeWrap("Runs on this Mac. No internet, no API key.", size: 11, color: colTextDim)

        sb.addSubview(brand)
        sb.addSubview(models)
        sb.addSubview(nav)
        sb.addSubview(engineLabel)
        sb.addSubview(localNote)

        NSLayoutConstraint.activate([
            brand.leadingAnchor.constraint(equalTo: sb.leadingAnchor, constant: 20),
            brand.topAnchor.constraint(equalTo: sb.topAnchor, constant: 26),
            models.leadingAnchor.constraint(equalTo: sb.leadingAnchor, constant: 20),
            models.topAnchor.constraint(equalTo: brand.bottomAnchor, constant: 34),
            nav.leadingAnchor.constraint(equalTo: sb.leadingAnchor, constant: 10),
            nav.trailingAnchor.constraint(equalTo: sb.trailingAnchor, constant: -10),
            nav.topAnchor.constraint(equalTo: models.bottomAnchor, constant: 8),
            localNote.leadingAnchor.constraint(equalTo: sb.leadingAnchor, constant: 20),
            localNote.trailingAnchor.constraint(equalTo: sb.trailingAnchor, constant: -16),
            localNote.bottomAnchor.constraint(equalTo: sb.bottomAnchor, constant: -18),
            engineLabel.leadingAnchor.constraint(equalTo: sb.leadingAnchor, constant: 20),
            engineLabel.trailingAnchor.constraint(equalTo: sb.trailingAnchor, constant: -16),
            engineLabel.bottomAnchor.constraint(equalTo: localNote.topAnchor, constant: -8)
        ])
        return sb
    }

    func refreshEngineLabel(_ ok: Bool) {
        if ok {
            engineStarting = false
            engineLabel.stringValue = "Engine: ready"
            engineLabel.textColor = colGreen
        } else if engineStarting {
            engineLabel.stringValue = "Engine: starting..."
            engineLabel.textColor = colTextDim
        } else {
            engineLabel.stringValue = "Engine: off (starts when you click Generate)"
            engineLabel.textColor = colTextDim
        }
    }

    func setStatus(_ label: NSTextField, _ text: String, error: Bool = false) {
        label.stringValue = text
        label.textColor = error ? NSColor.systemRed : colTextDim
    }

    // MARK: Text-to-Speech page

    func buildTTSPage() -> NSView {
        let page = NSView()
        page.translatesAutoresizingMaskIntoConstraints = false
        let header = makeHeader("Text-to-Speech")
        page.addSubview(header)

        let left = BoxView(fill: colPanel, border: colBorder, radius: 10)
        let right = BoxView(fill: colPanel, border: colBorder, radius: 10)
        left.translatesAutoresizingMaskIntoConstraints = false
        right.translatesAutoresizingMaskIntoConstraints = false
        page.addSubview(left)
        page.addSubview(right)

        NSLayoutConstraint.activate([
            header.topAnchor.constraint(equalTo: page.topAnchor),
            header.leadingAnchor.constraint(equalTo: page.leadingAnchor),
            header.trailingAnchor.constraint(equalTo: page.trailingAnchor),
            right.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 20),
            right.trailingAnchor.constraint(equalTo: page.trailingAnchor, constant: -24),
            right.bottomAnchor.constraint(equalTo: page.bottomAnchor, constant: -24),
            right.widthAnchor.constraint(equalToConstant: 300),
            left.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 20),
            left.leadingAnchor.constraint(equalTo: page.leadingAnchor, constant: 24),
            left.trailingAnchor.constraint(equalTo: right.leadingAnchor, constant: -16),
            left.bottomAnchor.constraint(equalTo: page.bottomAnchor, constant: -24)
        ])

        buildTranscriptPanel(left)
        buildSettingsPanel(right)
        return page
    }

    func buildTranscriptPanel(_ panel: NSView) {
        let title = makeMono("transcript (English)")

        transcriptView.isRichText = false
        transcriptView.font = NSFont.systemFont(ofSize: 15)
        transcriptView.textColor = NSColor.white
        transcriptView.insertionPointColor = NSColor.white
        transcriptView.drawsBackground = false
        transcriptView.textContainerInset = NSSize(width: 10, height: 10)
        transcriptView.isVerticallyResizable = true
        transcriptView.isHorizontallyResizable = false
        transcriptView.autoresizingMask = [.width]
        transcriptView.minSize = NSSize(width: 0, height: 0)
        transcriptView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        transcriptView.textContainer?.widthTracksTextView = true
        transcriptView.isAutomaticQuoteSubstitutionEnabled = false
        transcriptView.isAutomaticDashSubstitutionEnabled = false

        let scroll = NSScrollView()
        scroll.hasVerticalScroller = true
        scroll.drawsBackground = false
        scroll.borderType = .noBorder
        scroll.documentView = transcriptView
        scroll.translatesAutoresizingMaskIntoConstraints = false

        generateButton = makeButton("Generate", .green, self, #selector(generateTapped))
        let bar = buildPlayerBar()

        panel.addSubview(title)
        panel.addSubview(scroll)
        panel.addSubview(ttsStatus)
        panel.addSubview(generateButton)
        panel.addSubview(bar)

        NSLayoutConstraint.activate([
            title.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 14),
            title.topAnchor.constraint(equalTo: panel.topAnchor, constant: 12),
            scroll.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 8),
            scroll.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -8),
            scroll.topAnchor.constraint(equalTo: title.bottomAnchor, constant: 8),
            scroll.bottomAnchor.constraint(equalTo: generateButton.topAnchor, constant: -10),
            generateButton.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -14),
            generateButton.bottomAnchor.constraint(equalTo: bar.topAnchor, constant: -12),
            ttsStatus.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 14),
            ttsStatus.trailingAnchor.constraint(equalTo: generateButton.leadingAnchor, constant: -12),
            ttsStatus.centerYAnchor.constraint(equalTo: generateButton.centerYAnchor),
            bar.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 14),
            bar.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -14),
            bar.bottomAnchor.constraint(equalTo: panel.bottomAnchor, constant: -14),
            bar.heightAnchor.constraint(equalToConstant: 90)
        ])
    }

    func buildPlayerBar() -> NSView {
        let bar = BoxView(fill: NSColor(white: 0.07, alpha: 1), border: colBorder, radius: 12)
        bar.translatesAutoresizingMaskIntoConstraints = false

        playButton = makeButton("Play", .green, self, #selector(playPauseTapped))
        downloadButton = makeButton("Download", .dark, self, #selector(saveTapped))
        playerTitle = makeText("No audio generated yet", size: 14, weight: .semibold)
        playerTitle.lineBreakMode = .byTruncatingTail
        playerTitle.setContentCompressionResistancePriority(NSLayoutConstraint.Priority(1), for: .horizontal)
        playerSub = makeText("Click Generate to create speech", size: 12, color: colTextDim)
        playerSub.lineBreakMode = .byTruncatingTail
        playerSub.setContentCompressionResistancePriority(NSLayoutConstraint.Priority(1), for: .horizontal)

        progress = NSProgressIndicator()
        progress.style = .bar
        progress.isIndeterminate = false
        progress.minValue = 0
        progress.maxValue = 1
        progress.doubleValue = 0
        progress.translatesAutoresizingMaskIntoConstraints = false

        bar.addSubview(playButton)
        bar.addSubview(downloadButton)
        bar.addSubview(playerTitle)
        bar.addSubview(playerSub)
        bar.addSubview(progress)

        NSLayoutConstraint.activate([
            playButton.leadingAnchor.constraint(equalTo: bar.leadingAnchor, constant: 12),
            playButton.topAnchor.constraint(equalTo: bar.topAnchor, constant: 12),
            downloadButton.trailingAnchor.constraint(equalTo: bar.trailingAnchor, constant: -12),
            downloadButton.topAnchor.constraint(equalTo: bar.topAnchor, constant: 12),
            playerTitle.leadingAnchor.constraint(equalTo: playButton.trailingAnchor, constant: 12),
            playerTitle.trailingAnchor.constraint(equalTo: downloadButton.leadingAnchor, constant: -12),
            playerTitle.topAnchor.constraint(equalTo: bar.topAnchor, constant: 12),
            playerSub.leadingAnchor.constraint(equalTo: playerTitle.leadingAnchor),
            playerSub.trailingAnchor.constraint(equalTo: playerTitle.trailingAnchor),
            playerSub.topAnchor.constraint(equalTo: playerTitle.bottomAnchor, constant: 3),
            progress.leadingAnchor.constraint(equalTo: bar.leadingAnchor, constant: 14),
            progress.trailingAnchor.constraint(equalTo: bar.trailingAnchor, constant: -14),
            progress.bottomAnchor.constraint(equalTo: bar.bottomAnchor, constant: -14)
        ])
        return bar
    }

    func buildSettingsPanel(_ panel: NSView) {
        exagSlider.target = self
        exagSlider.action = #selector(sliderChanged(_:))
        cfgSlider.target = self
        cfgSlider.action = #selector(sliderChanged(_:))

        let exagRow = makeSliderRow(exagSlider, exagValueLabel)
        let cfgRow = makeSliderRow(cfgSlider, cfgValueLabel)
        let tip = makeWrap("Tip: a higher exaggeration sounds more expressive. A lower cfg_weight gives a slower, calmer pace.", size: 12, color: colTextDim)

        let stack = NSStackView(views: [
            makeMono("voice"), voicePopup,
            makeMono("model"), makeText("chatterbox (local)", size: 13, color: NSColor.white),
            makeMono("generation_config"),
            makeMono("exaggeration"), exagRow,
            makeMono("cfg_weight"), cfgRow,
            tip
        ])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 6
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.setCustomSpacing(16, after: voicePopup)
        stack.setCustomSpacing(18, after: stack.arrangedSubviews[3])
        stack.setCustomSpacing(14, after: exagRow)
        stack.setCustomSpacing(18, after: cfgRow)
        fillWidth([voicePopup, exagRow, cfgRow, tip], stack)

        panel.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -16),
            stack.topAnchor.constraint(equalTo: panel.topAnchor, constant: 16)
        ])
    }

    @objc func sliderChanged(_ sender: NSSlider) {
        let v = (sender.doubleValue * 100).rounded() / 100
        if sender === exagSlider {
            exagValueLabel.stringValue = String(format: "%.2f", v)
        } else {
            cfgValueLabel.stringValue = String(format: "%.2f", v)
        }
    }

    // MARK: Engine

    func checkHealth(_ done: @escaping (Bool) -> Void) {
        guard let url = URL(string: engineBase + "/health") else {
            done(false)
            return
        }
        var req = URLRequest(url: url)
        req.timeoutInterval = 2
        URLSession.shared.dataTask(with: req) { _, response, _ in
            let ok = (response as? HTTPURLResponse)?.statusCode == 200
            DispatchQueue.main.async {
                done(ok)
            }
        }.resume()
    }

    func startEngineProcess() -> Bool {
        if let p = engineProcess, p.isRunning {
            return true
        }
        let python = NSHomeDirectory() + "/VoiceEngine/venv/bin/python"
        if !FileManager.default.fileExists(atPath: python) {
            return false
        }
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/bash")
        p.arguments = ["-c", "cd \"$HOME/VoiceEngine\" && exec ./venv/bin/python engine.py >> engine.log 2>&1"]
        do {
            try p.run()
            engineProcess = p
            engineStarting = true
            return true
        } catch {
            return false
        }
    }

    func ensureEngine(_ done: @escaping (Bool, String) -> Void) {
        checkHealth { ok in
            if ok {
                done(true, "")
                return
            }
            if !self.startEngineProcess() {
                done(false, "The engine is not installed yet. Follow the setup steps (run setup.sh inside the VoiceEngine folder in your home folder).")
                return
            }
            self.refreshEngineLabel(false)
            self.setStatus(self.ttsStatus, "Starting the engine... this can take up to a minute.")
            self.waitForEngine(attempt: 0, done: done)
        }
    }

    func waitForEngine(attempt: Int, done: @escaping (Bool, String) -> Void) {
        if attempt > 150 {
            done(false, "The engine did not start. Look at the file engine.log inside the VoiceEngine folder.")
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            if let p = self.engineProcess, !p.isRunning {
                self.engineStarting = false
                done(false, "The engine stopped. Look at the file engine.log inside the VoiceEngine folder.")
                return
            }
            self.checkHealth { ok in
                if ok {
                    self.refreshEngineLabel(true)
                    done(true, "")
                } else {
                    self.waitForEngine(attempt: attempt + 1, done: done)
                }
            }
        }
    }

    // MARK: Generate

    @objc func generateTapped() {
        let text = transcriptView.string.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty {
            setStatus(ttsStatus, "Type some English text in the transcript box first.", error: true)
            return
        }
        let vIndex = max(0, voicePopup.indexOfSelectedItem)
        let voice = voiceOptions[vIndex]
        lastVoiceName = voice.title
        let snippet = String(text.prefix(70))
        let exag = (exagSlider.doubleValue * 100).rounded() / 100
        let cfg = (cfgSlider.doubleValue * 100).rounded() / 100

        setEnabled(generateButton, false)
        styleButton(generateButton, title: "Generating...", kind: .green)
        setStatus(ttsStatus, "")

        ensureEngine { ready, message in
            if !ready {
                self.finishGenerate()
                self.setStatus(self.ttsStatus, message, error: true)
                return
            }
            self.setStatus(self.ttsStatus, "Generating speech...")
            self.sendTTS(text: text, voiceKey: voice.key, exaggeration: exag, cfgWeight: cfg, snippet: snippet)
        }
    }

    func finishGenerate() {
        setEnabled(generateButton, true)
        styleButton(generateButton, title: "Generate", kind: .green)
    }

    func sendTTS(text: String, voiceKey: String, exaggeration: Double, cfgWeight: Double, snippet: String) {
        let payload: [String: Any] = [
            "text": text,
            "voice": voiceKey,
            "exaggeration": exaggeration,
            "cfg_weight": cfgWeight
        ]
        guard let body = try? JSONSerialization.data(withJSONObject: payload),
              let url = URL(string: engineBase + "/tts") else {
            finishGenerate()
            setStatus(ttsStatus, "Could not build the request.", error: true)
            return
        }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = 900
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = body

        URLSession.shared.dataTask(with: req) { data, response, error in
            DispatchQueue.main.async {
                self.finishGenerate()
                if let error = error {
                    self.setStatus(self.ttsStatus, "Engine error: \(error.localizedDescription)", error: true)
                    return
                }
                let status = (response as? HTTPURLResponse)?.statusCode ?? 0
                guard status == 200, let data = data, !data.isEmpty else {
                    var msg = "Engine error (HTTP \(status))"
                    if let d = data, let s = String(data: d, encoding: .utf8), !s.isEmpty {
                        msg += ": " + String(s.prefix(300))
                    }
                    self.setStatus(self.ttsStatus, msg, error: true)
                    return
                }
                self.lastAudio = data
                self.playerTitle.stringValue = snippet
                self.setStatus(self.ttsStatus, "Done.")
                self.playAudio(data)
            }
        }.resume()
    }

    // MARK: Playback and download

    func playAudio(_ data: Data) {
        player?.stop()
        do {
            let p = try AVAudioPlayer(data: data)
            p.prepareToPlay()
            p.play()
            player = p
            playShowsPause = true
            styleButton(playButton, title: "Pause", kind: .green)
        } catch {
            setStatus(ttsStatus, "Could not play audio: \(error.localizedDescription)", error: true)
        }
    }

    @objc func playPauseTapped() {
        guard let p = player else {
            setStatus(ttsStatus, "Nothing to play yet. Click Generate first.", error: true)
            return
        }
        if p.isPlaying {
            p.pause()
        } else {
            p.play()
        }
    }

    @objc func saveTapped() {
        guard let data = lastAudio else {
            setStatus(ttsStatus, "Nothing to download yet. Click Generate first.", error: true)
            return
        }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "speech.wav"
        panel.begin { [weak self] response in
            guard let self = self else { return }
            guard response == .OK, let url = panel.url else { return }
            do {
                try data.write(to: url)
                self.setStatus(self.ttsStatus, "Saved: \(url.path)")
            } catch {
                self.setStatus(self.ttsStatus, "Could not save: \(error.localizedDescription)", error: true)
            }
        }
    }

    func updateUI() {
        if let p = player, p.duration > 0 {
            progress.doubleValue = min(1.0, p.currentTime / p.duration)
            let playing = p.isPlaying
            if playing != playShowsPause {
                playShowsPause = playing
                styleButton(playButton, title: playing ? "Pause" : "Play", kind: .green)
            }
            playerSub.stringValue = "\(lastVoiceName) - \(fmtTime(p.currentTime)) / \(fmtTime(p.duration))"
        }
    }
}

// MARK: - Start

let application = NSApplication.shared
let appController = AppController()
application.delegate = appController
application.setActivationPolicy(.regular)
application.run()
