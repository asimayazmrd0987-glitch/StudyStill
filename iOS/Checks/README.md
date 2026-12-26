From the iOS folder run the following for a Foundation-only test of the time calculations.

    swiftc Shared/Timing.swift Checks/main.swift -o /tmp/StillTiming
    /tmp/StillTiming

In Xcode choose Product → Test for the XCTest and UI targets. Run the UI flow on a fresh test installation. Keep developer accounts and identifiers out of version control.
