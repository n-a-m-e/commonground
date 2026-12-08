# COM-60: native Kotlin conformance

Experimental only; no production or release approval. The active reference is the standard core/server/client Gradle project in split-project. The repository's single root flake provides `.#split` and `.#update-split-deps`. The pinned Nixpkgs Gradle builder, native dependency recorder and independent sandbox verifier are the only build machinery.

Historical Gradle Purifier and cumulative JVM/Ktor/Compose recipes remain in Git history at bf2e856d1c9921c1cfa4e2ecbe5489092660c2c3 and their original revisions. See MAINTENANCE.md and CONTRACT.md for exact hashes and run evidence. The downloaded historical receipt is retained in evidence/schema-verification.json.

The ordinary branch-only workflow uses the committed dependency manifest directly from each runner's checkout. It has no capture, relock or lock-artifact transfer steps. Missing or empty manifests fail rather than trigger recording. The consolidated `verification.yml` runs Wasm and JVM checks without recording. The same `native-independent-build.yml` verifies `split`, `web` (actual CommonGround catalogue) and `wasm-reference`, with package-specific evidence artifacts and a single Python output verifier. The existing manual `dependency-maintenance.yml` with target `split` records candidate manifests on two independent runners, compares them, and passes the matching candidate artifact to the same verification workflows. Target `all` means both Wasm builds; `require_unchanged` checks relock parity against committed inputs. Both paths build twice on each of two independent runners, compare artifacts and run offline and dependency-negative gates against the same run's verification receipt. Maintenance is read-only with respect to Git and never adopts a candidate automatically. A new workflow_dispatch file must exist on the default branch before GitHub exposes manual dispatch; until separately authorised, use the existing native local updater for experimental recording. A missing or mismatching receipt is a failure.

Routine production verification must consume committed reviewed locks, never regenerate them. The owner explicitly authorized adoption of the experimental deps.json from artifact 16145776176, successful run 48010943919 (SHA256 0cbafad52b2d2513c20ecdaec4f292e61bf246d37ec53f9c23e20ae1f0a503b6). Its exact bytes are committed at nix/reproducibility-reference/deps.json. The temporary sentinel fallback is removed. Future candidate changes require explicit review and adoption. Neither committed experimental inputs nor CI receipts constitute release authorization. The committed root flake.lock is the sole flake lock; CI never overwrites it with experimental candidates. The split package is not yet a production flake check. Native SQLDelight schema verification, runtime tests and negative schema control remain mandatory. No application/backend implementation or publication is authorised by this experiment.

## Developer environments

Use native `nix develop .#split` for the experimental JVM package or `nix develop .#web` for the catalogue package. The root default maintenance shell inherits the web package's build inputs using Nixpkgs `inputsFrom` and adds only Git, certificates and the existing template-source environment variable. Use `nix run .#update-locks -- web`, `-- reference`, or `-- split` for explicit maintenance. `all` retains its existing meaning of both Wasm targets. The low-level native updater outputs remain available but are not separate normal maintenance procedures. Direct `nix develop --command` exposes the toolchain; it does not automatically execute all build hooks or enforce network isolation. The existing offline check uses `nix print-dev-env` and explicitly activates the native Nixpkgs hooks inside a network namespace. Direct-shell parity passed in run 48026212526; all five tool paths matched and direct #split environment checks succeeded.

Shared native lock validation and verification live in `nix/check-locks.py`, `nix/verify-outputs.py` and `nix/verify-receipt.py`, outside the synthetic fixture. The Wasm package definitions directly call one `nix/wasm-build.nix` with a target lock directory. Manual Wasm maintenance now independently records on two runners and compares candidate bytes; `require_unchanged` additionally demands equality with the committed inputs. No candidate is adopted automatically.

## Local verification

From the repository root, use the same commands as the CI jobs, for example:

```sh
nix run .#verify-build -- prepare web /tmp/cg-prepare
nix run .#verify-build -- build web /tmp/cg-builder-a
nix run .#verify-build -- compare web /tmp/cg-pair RUN_ID COMMIT /tmp/cg-receipt
```

For comparison, put the evidence from two separately executed builders in `/tmp/cg-pair/builder-a` and `builder-b`. Use a fresh evidence directory. The run/commit identify the experiment, not signed attestations. Two local executions on one machine do not establish independent-builder conformance. Keep the native sandbox enabled. `split` and `wasm-reference` use the same commands. GitHub Actions only schedules, configures cache policy and transports evidence; its jobs call the same scripts. README-only pushes need not repeat all builds. Full independent and negative gates remain on relevant experimental pushes.
