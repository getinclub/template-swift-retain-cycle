# Challenge: The Chat Screen That Never Closed

Welcome to your GetIn Club Sandbox!

## P0 INCIDENT — App killed by jetsam after opening chats

**Crashlytics:** 847 users terminated by memory pressure. Each chat adds ~45MB. After 10 chats = 450MB leaked → iOS jetsam kill.

**Root cause:** Retain cycle between `ChatViewController` and `ChatViewModel` — strong delegate + closures capturing `self` strongly.

---

## The trap

```
ChatViewController ──strong──▶ ChatViewModel
        ▲                           │
        │                           │ strong (delegate)
        └────strong (closure)───────┘
```

Authentication isn't the issue — **ARC can't deallocate either object**.

---

## Your task

Fix **`ChatScreen.swift`** in three places:

1. **`ChatViewModel_Fixed`**: `weak var delegate: ChatViewModelDelegate?`
2. **`ChatViewModel_Fixed.startReceivingMessages()`**: `[weak self]` in Timer closure
3. **`ChatViewController_Fixed.viewDidLoad()`**: `[weak self]` in both stored closures

Do **not** modify `MemoryTracker`, `ChatViewModel_Broken`, or `ChatViewController_Broken`.

**Hint:**

```swift
weak var delegate: ChatViewModelDelegate?

timer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
    guard let self = self else { return }
    // ...
}

vm.onMessageReceived = { [weak self] message in
    guard let self = self else { return }
    _ = self.updateUI(with: message)
}
```

---

## Expected result (after fix)

```text
🟢 FIXED:
   Objects alive after dismiss: 0
   Estimated memory: ~0MB

✅ RETAIN CYCLE BROKEN:
   All chat screens deallocated on dismiss
```

---

## Local setup

Requires **Swift 5.9+** and **macOS** (or Linux with Swift — iOS APIs simulated without UIKit).

```bash
swift run RetainCycleGrader
```

---

## Workflow

1. Fix weak references in `ChatScreen.swift`.
2. Run `swift test`.
3. Commit, push, open a PR against `main`.

## Push as GitHub template

Repo name: **`template-swift-retain-cycle`**

Enable **Settings → Template repository** after pushing to your org.

---

## Book vs Prod

| Book | Prod |
|------|------|
| ARC "just works" | Every chat leaks 45MB forever |
| Closures are convenient | Stored closures need `[weak self]` |
| Delegates are simple | Delegates must be `weak` to VCs |

---

## Interview Tip

When asked about ARC or memory management, say: *"The most common retain cycle in iOS is between a ViewController and a closure. The VC owns the ViewModel. The ViewModel holds a closure. The closure captures self (the VC) strongly. Now neither can deallocate. The fix is two-fold: make delegates weak, and use [weak self] in every closure that outlives the call. I once fixed a chat app where every chat screen leaked 45MB — after 10 chats, iOS would kill the app for memory pressure. Adding weak in 3 places eliminated the leak entirely. My rule: if a closure is stored, always use [weak self]."*

---

## Key concepts

1. **Retain cycle** — mutual strong references prevent deallocation.
2. **weak delegate** — break VC ↔ delegate back-reference.
3. **[weak self]** — closures must not keep VCs alive.
4. **Timer blocks** — repeating timers retain their closure strongly.
5. **deinit** — your proof that objects actually released.
