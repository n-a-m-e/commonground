# PeopleInSpace shared data management

```{comparison} PeopleInSpace shared data management
:id: CMP_PEOPLE_IN_SPACE
:source_url: https://github.com/joreilly/PeopleInSpace/blob/2db46a039837989b3a9337a56bab832318c05fa4/common/build.gradle.kts
:reviewed_on: 2026-12-08
:review_state: Reviewed

Inspected the pinned shared build and [repository implementation](https://github.com/joreilly/PeopleInSpace/blob/2db46a039837989b3a9337a56bab832318c05fa4/common/src/commonMain/kotlin/dev/johnoreilly/common/repository/PeopleInSpaceRepository.kt): target-specific SQLDelight drivers (including Wasm), reactive query flows, network refresh and transactional local updates. Reference for shared data access and browser conformance, not a claim of equivalent privacy, sync or database durability. Its destructive refresh of public data is not a model for authoritative CommonGround records.
```
