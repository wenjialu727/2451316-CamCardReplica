# CamCard replica project rules
Read PROJECT_RULES.md, docs/spec.md and docs/reference-test-suite.md before editing.
Read all artifacts of the active change before modifying specs.
Core logic lives in Sources/CardCore, independent of SwiftUI; Views only render ViewModel state.
Use ADDED for new capabilities and MODIFIED for existing behaviors; keep delta scenarios specific.
Never fabricate fields missing from the card; never skip a reference test scenario.
Record real test/build results. Blocked checks stay unchecked. Do not archive prematurely.
