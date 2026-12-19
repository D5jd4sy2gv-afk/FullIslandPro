# Integration plan

The existing `FullIslandCore` package remains the research/core layer. The new `FullIslandPro` directory is the user-facing iOS app shell.

The app must not call private iOS symbols or write protected system preferences until an exact-build adapter has been independently verified. The current UI intentionally gates the action because no supported system-level write adapter is present.
