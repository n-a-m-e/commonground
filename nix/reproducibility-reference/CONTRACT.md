# COM-60 reproducible build contract (experimental)

## Objective

Use pinned Nixpkgs, Gradle and Kotlin as the default JVM build foundation. Gradle Purifier is a conformance reference, not a permanent build dependency. The unchanged upstream fixture has passed native sandbox compilation, independent rebuild, deterministic relock, missing/tampered dependency rejection and a controlled dependency-change test. These results apply to the tested x86_64-linux JVM fixture, not every CommonGround release or target.

## Contract

| Gate | Acceptance |
|---|---|
| Inputs | Immutable source revision, reviewed lockfiles, pinned toolchains; hash-verified dependency contents. |
| Offline compilation | Nix sandbox enabled; no developer cache or external downloads during compilation. Local replay of verified dependencies is allowed. Network-enabled recording is explicit and separate. |
| Build and test | Compile, execute appropriate tests, package actual distributable artifacts, and verify functional smoke checks. |
| Relock | With unchanged fixed dependency inputs, independent fresh recordings produce identical lock bytes. Moving upstream metadata must be handled as explicit dependency changes, never silently accepted. |
| Negative inputs | Reject malformed, missing, tampered and stale dependency inputs. Tests must require a relevant diagnostic and include a positive control; arbitrary failure is insufficient. |
| Controlled update | Deliberate version change rejects stale locks, produces a reviewable new lock, relocks identically and builds/rebuilds successfully. |
| Rebuild | Force actual recompilation; compare outputs rather than derivation paths or shared cache hits. |
| Independent build | At least two separate clean builders on the same target architecture compile the same reviewed inputs. Verified dependency substitutions are allowed, substitution of the final application alone is not proof. Compare complete NAR hashes and individual distributable file hashes. |
| Receipt | Retain source/producer revision and run identity, target, lock hashes, toolchain selection, observed artifact hashes and pass/fail. Distinguish claimed metadata from independently checked evidence. |
| Difference report | On output mismatch, retain both artifacts and a Diffoscope report when possible; failure to generate the report must not turn mismatch into success. |
| Release | A release requires reviewed inputs, independent matching outputs and appropriate release tests. Keep signing separate; verify the actual distributed artifact by platform-specific means. No deployment from candidate locks. |

## Evidence

- Gradle Purifier baseline: [47837432752](https://github.com/n-a-m-e/commonground/actions/runs/47837432752).
- Native Nixpkgs independent builds and relock: [47919301825](https://github.com/n-a-m-e/commonground/actions/runs/47919301825).
- Native missing/tampered dependency tests: [47921352878](https://github.com/n-a-m-e/commonground/actions/runs/47921352878).
- Native controlled dependency change: [47922395119](https://github.com/n-a-m-e/commonground/actions/runs/47922395119) (forced same-runner rebuild, not a second independent comparison).

The receipt experiment verifies actual archived output directories against the producer's manifests, then compares the two outputs. Its synthetic mismatch is a diagnostic/gate test, not a real reproducibility failure. It does not sign receipts or establish independent trust domains. The baseline source is an upstream fixture, not the CommonGround production application. Native malformed-lock testing, release signing/verification, and per-platform conformance remain to be implemented. Candidate locks remain experimental and must not be used for publication.

## References

- [Purifier contract](https://github.com/nix-purifiers/purifier/blob/main/CONTRACT.md)
- [Gradle Purifier conformance workflows](https://github.com/nix-purifiers/gradle-purifier/tree/main/.github/workflows)
- [Android Source Transparency](https://git.ins.jku.at/proj/android-device-security/source-transparency/android-clients) (difference reports)
- [Nixpkgs Gradle](https://github.com/NixOS/nixpkgs/tree/300bae71132bafa9129482de1f63f66e7dd22543/pkgs/development/tools/build-managers/gradle)

Next: validate this receipt and failure gate, consolidate future fixture workflows around the same contract, then extend the reference with Ktor, Compose, SQLDelight and Wasm/npm one at a time. Preserve COM-75 and COM-67 boundaries, existing production build and Pages.
