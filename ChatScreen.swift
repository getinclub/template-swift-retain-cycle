// ChatScreen.swift — Fix retain cycles in ChatViewModel_Fixed and ChatViewController_Fixed.

import Foundation

// ── Memory tracker (DO NOT MODIFY) ────────────────────────────────────────────

final class MemoryTracker {
    static let shared = MemoryTracker()

    private var aliveViewControllers: [String: Int] = [:]
    private var aliveViewModels: [String: Int] = [:]
    private let lock = NSLock()

    private init() {}

    func registerViewController(_ name: String) {
        lock.lock()
        aliveViewControllers[name] = (aliveViewControllers[name] ?? 0) + 1
        lock.unlock()
    }

    func deregisterViewController(_ name: String) {
        lock.lock()
        aliveViewControllers[name] = max(0, (aliveViewControllers[name] ?? 1) - 1)
        lock.unlock()
    }

    func registerViewModel(_ name: String) {
        lock.lock()
        aliveViewModels[name] = (aliveViewModels[name] ?? 0) + 1
        lock.unlock()
    }

    func deregisterViewModel(_ name: String) {
        lock.lock()
        aliveViewModels[name] = max(0, (aliveViewModels[name] ?? 1) - 1)
        lock.unlock()
    }

    var totalAlive: Int {
        lock.lock()
        defer { lock.unlock() }
        let vcCount = aliveViewControllers.values.reduce(0, +)
        let vmCount = aliveViewModels.values.reduce(0, +)
        return vcCount + vmCount
    }

    var estimatedMemoryKB: Int {
        lock.lock()
        defer { lock.unlock() }
        let pairCount = max(
            aliveViewControllers.values.reduce(0, +),
            aliveViewModels.values.reduce(0, +)
        )
        return pairCount * 45 * 1024
    }

    func reset() {
        lock.lock()
        aliveViewControllers.removeAll()
        aliveViewModels.removeAll()
        lock.unlock()
    }
}

// ── Models ────────────────────────────────────────────────────────────────────

struct ChatMessage {
    let id: String
    let sender: String
    let text: String
    let timestamp: Date
}

protocol ChatViewModelDelegate: AnyObject {
    func didReceiveNewMessage(_ message: ChatMessage)
    func didChangeConnectionStatus(_ connected: Bool)
}

// ── Broken reference implementation (DO NOT MODIFY) ───────────────────────────

final class ChatViewModel_Broken {
    let chatId: String
    let otherUserName: String

    var delegate: ChatViewModelDelegate?
    var onMessageReceived: ((ChatMessage) -> Void)?
    var onConnectionChanged: ((Bool) -> Void)?

    private var messages: [ChatMessage] = []
    private var timer: Timer?

    init(chatId: String, otherUserName: String) {
        self.chatId = chatId
        self.otherUserName = otherUserName
        MemoryTracker.shared.registerViewModel("ChatViewModel(\(otherUserName))")
        startReceivingMessages()
    }

    deinit {
        stopReceivingMessages()
        MemoryTracker.shared.deregisterViewModel("ChatViewModel(\(otherUserName))")
    }

    private func startReceivingMessages() {
        timer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [self] _ in
            let randomMessage = ChatMessage(
                id: UUID().uuidString,
                sender: otherUserName,
                text: ["Hey!", "How are you?", "See you later!", "👍"].randomElement()!,
                timestamp: Date()
            )
            messages.append(randomMessage)
            delegate?.didReceiveNewMessage(randomMessage)
            onMessageReceived?(randomMessage)
        }
    }

    private func stopReceivingMessages() {
        timer?.invalidate()
        timer = nil
    }
}

final class ChatViewController_Broken: ChatViewModelDelegate {
    let chatId: String
    let otherUserName: String
    var viewModel: ChatViewModel_Broken?

    init(chatId: String, otherUserName: String) {
        self.chatId = chatId
        self.otherUserName = otherUserName
        MemoryTracker.shared.registerViewController("ChatVC(\(otherUserName))")
    }

    deinit {
        MemoryTracker.shared.deregisterViewController("ChatVC(\(otherUserName))")
    }

    func viewDidLoad() {
        let vm = ChatViewModel_Broken(chatId: chatId, otherUserName: otherUserName)
        vm.delegate = self
        vm.onMessageReceived = { message in
            _ = self.updateUI(with: message)
        }
        viewModel = vm
    }

    func viewDidDisappear() {}

    func didReceiveNewMessage(_ message: ChatMessage) {
        _ = updateUI(with: message)
    }

    func didChangeConnectionStatus(_ connected: Bool) {}

    @discardableResult
    func updateUI(with message: ChatMessage) -> String {
        message.sender
    }
}

// ── YOUR FIX ──────────────────────────────────────────────────────────────────

final class ChatViewModel_Fixed {
    let chatId: String
    let otherUserName: String

    // TODO: Fix #1 — delegate must be weak to break VC ↔ VM cycle
    var delegate: ChatViewModelDelegate?

    var onMessageReceived: ((ChatMessage) -> Void)?
    var onConnectionChanged: ((Bool) -> Void)?

    private var messages: [ChatMessage] = []
    private var timer: Timer?

    init(chatId: String, otherUserName: String) {
        self.chatId = chatId
        self.otherUserName = otherUserName
        MemoryTracker.shared.registerViewModel("ChatViewModel(\(otherUserName))")
        startReceivingMessages()
    }

    deinit {
        stopReceivingMessages()
        MemoryTracker.shared.deregisterViewModel("ChatViewModel(\(otherUserName))")
    }

    private func startReceivingMessages() {
        // TODO: Fix #2 — Timer must use [weak self] so it does not retain the ViewModel forever
        timer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [self] _ in
            let randomMessage = ChatMessage(
                id: UUID().uuidString,
                sender: otherUserName,
                text: ["Hey!", "How are you?", "See you later!", "👍"].randomElement()!,
                timestamp: Date()
            )
            messages.append(randomMessage)
            delegate?.didReceiveNewMessage(randomMessage)
            onMessageReceived?(randomMessage)
        }
    }

    private func stopReceivingMessages() {
        timer?.invalidate()
        timer = nil
    }
}

final class ChatViewController_Fixed: ChatViewModelDelegate {
    let chatId: String
    let otherUserName: String
    var viewModel: ChatViewModel_Fixed?

    init(chatId: String, otherUserName: String) {
        self.chatId = chatId
        self.otherUserName = otherUserName
        MemoryTracker.shared.registerViewController("ChatVC(\(otherUserName))")
    }

    deinit {
        MemoryTracker.shared.deregisterViewController("ChatVC(\(otherUserName))")
    }

    func viewDidLoad() {
        let vm = ChatViewModel_Fixed(chatId: chatId, otherUserName: otherUserName)
        vm.delegate = self

        // TODO: Fix #3 — use [weak self] in stored closures
        vm.onMessageReceived = { message in
            _ = self.updateUI(with: message)
        }

        vm.onConnectionChanged = { connected in
            _ = self.updateConnectionStatus(connected)
        }

        viewModel = vm
    }

    func viewDidDisappear() {}

    func didReceiveNewMessage(_ message: ChatMessage) {
        _ = updateUI(with: message)
    }

    func didChangeConnectionStatus(_ connected: Bool) {
        _ = updateConnectionStatus(connected)
    }

    @discardableResult
    func updateUI(with message: ChatMessage) -> String {
        message.sender
    }

    @discardableResult
    func updateConnectionStatus(_ connected: Bool) -> Bool {
        connected
    }
}

// ── Simulation helpers ────────────────────────────────────────────────────────

struct ChatFlowResult {
    let aliveAfterDismiss: Int
    let estimatedMemoryMB: Int
}

enum ChatAppSimulator {
    static func simulateChatFlow(useFixedVersion: Bool, chatCount: Int = 5) -> ChatFlowResult {
        MemoryTracker.shared.reset()

        let contacts = ["Sarah", "Bob", "Priya", "Alex", "Jordan"].prefix(chatCount)
        var openedChats: [AnyObject] = []

        for (index, contact) in contacts.enumerated() {
            if useFixedVersion {
                let chatVC = ChatViewController_Fixed(chatId: "chat_\(index)", otherUserName: contact)
                chatVC.viewDidLoad()
                openedChats.append(chatVC)
            } else {
                let chatVC = ChatViewController_Broken(chatId: "chat_\(index)", otherUserName: contact)
                chatVC.viewDidLoad()
                openedChats.append(chatVC)
            }
        }

        for chat in openedChats {
            if let fixed = chat as? ChatViewController_Fixed {
                fixed.viewDidDisappear()
            } else if let broken = chat as? ChatViewController_Broken {
                broken.viewDidDisappear()
            }
        }

        openedChats.removeAll()

        return ChatFlowResult(
            aliveAfterDismiss: MemoryTracker.shared.totalAlive,
            estimatedMemoryMB: MemoryTracker.shared.estimatedMemoryKB / 1024
        )
    }
}

public func runRetainCycleMonitor() -> String {
    var lines: [String] = [
        "🔍 Retain Cycle Monitor",
        "",
        "🔴 BROKEN (strong delegate + strong closure captures):",
    ]

    let broken = ChatAppSimulator.simulateChatFlow(useFixedVersion: false)
    lines.append("   Objects alive after dismiss: \(broken.aliveAfterDismiss)")
    lines.append("   Estimated leaked memory: ~\(broken.estimatedMemoryMB)MB")

    if broken.aliveAfterDismiss > 0 {
        lines.append("   ❌ RETAIN CYCLE — VCs and VMs never deallocated")
    }

    lines.append("")
    lines.append("🟢 FIXED (weak delegate + [weak self]):")

    let fixed = ChatAppSimulator.simulateChatFlow(useFixedVersion: true)

    lines.append("   Objects alive after dismiss: \(fixed.aliveAfterDismiss)")
    lines.append("   Estimated memory: ~\(fixed.estimatedMemoryMB)MB")

    if fixed.aliveAfterDismiss == 0 {
        lines.append("")
        lines.append("✅ RETAIN CYCLE BROKEN:")
        lines.append("   All chat screens deallocated on dismiss")
        lines.append("   Memory returns to baseline — no jetsam risk")
    } else {
        lines.append("")
        lines.append("❌ Fix ChatViewModel_Fixed and ChatViewController_Fixed in ChatScreen.swift")
    }

    return lines.joined(separator: "\n")
}

public func loadChatScreenSource() -> String {
    let cwd = FileManager.default.currentDirectoryPath
    let candidates = [
        (cwd as NSString).appendingPathComponent("ChatScreen.swift"),
        (cwd as NSString).appendingPathComponent("Sources/RetainCycle/ChatScreen.swift"),
    ]

    for path in candidates {
        if let content = try? String(contentsOfFile: path, encoding: .utf8) {
            return content
        }
    }

    return ""
}

// ── CI grader (DO NOT MODIFY) ─────────────────────────────────────────────────

public enum RetainCycleTestRunner {
    public static func runAll() -> Bool {
        var allPassed = true

        MemoryTracker.shared.reset()
        var brokenVC: ChatViewController_Broken? = ChatViewController_Broken(
            chatId: "test1",
            otherUserName: "TestUser"
        )
        brokenVC?.viewDidLoad()
        brokenVC?.viewDidDisappear()
        brokenVC = nil
        if MemoryTracker.shared.totalAlive == 0 {
            print("❌ broken version should leak objects")
            allPassed = false
        } else {
            print("✅ broken version leaks as expected")
        }

        MemoryTracker.shared.reset()
        var fixedVC: ChatViewController_Fixed? = ChatViewController_Fixed(
            chatId: "test2",
            otherUserName: "TestUser"
        )
        fixedVC?.viewDidLoad()
        fixedVC?.viewDidDisappear()
        fixedVC = nil
        if MemoryTracker.shared.totalAlive != 0 {
            print("❌ fixed version should deallocate all objects")
            allPassed = false
        } else {
            print("✅ fixed version deallocates on dismiss")
        }

        let source = loadChatScreenSource()
        let vmSource = extractTypeSource(named: "ChatViewModel_Fixed", from: source)
        let vcSource = extractTypeSource(named: "ChatViewController_Fixed", from: source)

        if !vmSource.contains("weak var delegate") {
            print("❌ ChatViewModel_Fixed.delegate must be declared weak")
            allPassed = false
        } else {
            print("✅ weak delegate declared")
        }

        if !vmSource.contains("Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self]") {
            print("❌ timer block must use [weak self]")
            allPassed = false
        } else {
            print("✅ timer uses [weak self]")
        }

        if !vcSource.contains("vm.onMessageReceived = { [weak self]") {
            print("❌ onMessageReceived closure must use [weak self]")
            allPassed = false
        } else {
            print("✅ onMessageReceived uses [weak self]")
        }

        MemoryTracker.shared.reset()
        var vm: ChatViewModel_Fixed? = ChatViewModel_Fixed(chatId: "test5", otherUserName: "TestUser")
        vm = nil
        _ = vm
        if MemoryTracker.shared.totalAlive != 0 {
            print("❌ timer should not prevent ViewModel deallocation")
            allPassed = false
        } else {
            print("✅ ViewModel deallocates despite timer")
        }

        let monitor = runRetainCycleMonitor()
        print("")
        print(monitor)
        if !monitor.contains("✅ RETAIN CYCLE BROKEN") {
            allPassed = false
        }

        return allPassed
    }

    private static func extractTypeSource(named typeName: String, from source: String) -> String {
        guard let start = source.range(of: "final class \(typeName)") else {
            return ""
        }

        let tail = String(source[start.lowerBound...])
        let terminators = [
            "\nfinal class ",
            "\nstruct ",
            "\nenum ",
            "\npublic func ",
            "\n// ──",
        ]

        var endIndex = tail.endIndex
        for term in terminators {
            if let range = tail.range(of: term, range: tail.index(after: tail.startIndex)..<tail.endIndex) {
                if range.lowerBound < endIndex {
                    endIndex = range.lowerBound
                }
            }
        }

        return String(tail[..<endIndex])
    }
}
