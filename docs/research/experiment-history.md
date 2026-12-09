# Experiment consolidation record (COM-60)

Historical source revisions are retained here to support reconciliation, not as active development targets. No new experimental branches should be created.

| Historical branch | Immutable tip | Result and remaining work |
| --- | --- | --- |
| COM-60-shared-layout | [993ca77](https://github.com/n-a-m-e/commonground/tree/993ca77975aa4aced35015103a9b0f93cb02d8aa) | Shared core and tests, browser layout and SQLDelight adopted; remaining fixture and coverage audit required. |
| COM-60-module-layout | [dc37bd8](https://github.com/n-a-m-e/commonground/tree/dc37bd823c05f1e37a937b0119171ad709275602) | Workspace layout largely superseded; reconcile remaining tests. |
| COM-60-reproducibility-conformance | [de32456](https://github.com/n-a-m-e/commonground/tree/de32456633b7b7bd27af2c947329ec660801ff72) | Actual application independent rebuilds and dependency rejection adopted; verify equivalent coverage before retirement. |
| COM-60-matrix-probe | [02af870](https://github.com/n-a-m-e/commonground/tree/02af870d6f928d58a6d26e86a02b015130bf0bbb) | Trixnity 5.10.1 browser startup threw ExceptionInInitializerError. Mock API compatibility sources preserved in `tests/integration/matrix/` on main; activation and reviewed lock evidence outstanding. Not a supported production transport. |
| COM-60-tor-native-probe | [bcf4f13](https://github.com/n-a-m-e/commonground/tree/bcf4f13c0a8362d9436c451dfce735778389708c) | Native SQLite/zstd linking and offline JNI check adopted. Actual Kotlin networking and fail-closed tests remain. |
| COM-63-server-foundation | [84c52aa](https://github.com/n-a-m-e/commonground/tree/84c52aa56d613a841cdbbae735948e48dc5d6abc) | Fully incorporated ancestor; safe candidate for branch retirement. |
| docs/COM-75-feature-catalogue | [1007bf5](https://github.com/n-a-m-e/commonground/tree/1007bf5e1ba4de20aa2b3df44141874ff94a0e12) | Reconcile documentation before retirement. |
| feature/COM-68-artboard-foundation | [aa8403d](https://github.com/n-a-m-e/commonground/tree/aa8403d1da1347b50d4b12ba6c2af99b453cb752) | Artboard superseded by native Compose previews; preserve attribution and verify mockup coverage. |

Evidence: [full independent application conformance at 65916d8](https://github.com/n-a-m-e/commonground/actions/runs/48197240635) passed. A subsequent run encountered Maven HTTP 429, which is an infrastructure failure, not successful dependency rejection. [Relocated server tests](https://github.com/n-a-m-e/commonground/actions/runs/48200040258) and [relocated Tor checks](https://github.com/n-a-m-e/commonground/actions/runs/48200612293) passed. No production approval follows from these tests.

Review at the next COM-60 consolidation pass. Historical commit links alone do not guarantee retention after branch deletion: preserve any unique required source and evidence in main or a durable archive first.
