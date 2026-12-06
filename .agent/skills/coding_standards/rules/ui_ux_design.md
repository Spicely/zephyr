# 4. UI/UX & Interaction Design

- **Smooth Transitions:** Use `AnimatedSwitcher`, `AnimatedOpacity`, or `AnimatedSize` rather than abrupt `if (show)` pop-ins.
- **Physical Feedback:** Provide subtle press feedback (`AnimatedScale` with `Curves.easeOutBack`) on interactive cards and primary controls.
- **Overlays:** Prefer `BackdropFilter` blur or clean `SmartDialog` sheets with subtle elevation shadows.
