# COM-60: native Kotlin conformance

Experimental only; no production or release approval. The active reference is the standard core/server/client Gradle project in split-project. The repository's single root flake provides `.#split` and `.#update-split-deps`. The pinned Nixpkgs Gradle builder, native dependency recorder and independent sandbox verifier are the only build machinery.

Historical Gradle Purifier and cumulative JVM/Ktor/Compose recipes remain in Git history at bf2e856d1c9921c1cfa4e2ecbe5489092660c2c3 and their original revisions. See MAINTENANCE.md and CONTRACT.md for exact hashes and run evidence. The downloaded historical receipt is retained in evidence/schema-verification.json.

The branch-only workflow records candidate locks (not approved locks), independently records them again, builds twice on each of two independent runners, compares artifacts and then runs the offline and dependency-negative gates using the same run's locks and verification receipt. A missing or mismatching receipt is a failure.

Routine production verification must consume committed reviewed locks, never regenerate them. Experimental deps.json remains a recording sentinel pending explicit review/adoption. The committed root flake.lock is the sole flake lock; CI never overwrites it with experimental candidates. The split package is not yet a production flake check. Native SQLDelight schema verification, runtime tests and negative schema control remain mandatory. No application/backend implementation or publication is authorised by this experiment.
