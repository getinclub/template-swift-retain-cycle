import Foundation
import RetainCycle

let passed = RetainCycleTestRunner.runAll()
print("")
print(String(repeating: "=", count: 70))
print(passed ? "OVERALL: ✅ ALL TESTS PASSED" : "OVERALL: ❌ SOME TESTS FAILED")
print(String(repeating: "=", count: 70))
exit(passed ? 0 : 1)
