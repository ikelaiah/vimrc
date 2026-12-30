# Navigate dependencies

Open a source file and press `Space PM` or run `:CorporateSafeMap`.
The title shows the last three stops. An outgoing arrow `->` leads to a
dependency. An incoming arrow `<-` leads to a file importing the current
one. Each row names the file and line containing the import.

![The controller and its neighbours in the customer demo](../assets/map.png)

## Trace a request

1. Open main.py in the [bundled demo](learning-a-codebase.md). Press
   `Space PM`, then Enter on the controller. Find the incoming main.py
   link and the outgoing customer service link.
2. Press p to read the import statement, then p to hide it. Follow the
   outgoing link with Enter. Use b to go back. Selecting a visited file
   returns to its earlier position and keeps the trail finite.
3. Press a for all imports, f to filter, o to open the source statement
   or r to rebuild the map and reset the route. Press q to close.

The map uses the same saved-file analysis as `Space Px`. A file with no
known neighbours opens the full import list. Possible links are guesses.
Ambiguous and unresolved imports stay available for inspection without
choosing a destination. Dynamic imports can be missed. A visited marker
describes your route, not proof of a dependency cycle.

[Review the analysis limits](investigation.md#dependencies-and-scope)
