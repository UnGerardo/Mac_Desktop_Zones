## Window snap code still runs if pid retrieval fails:
Prevents the app from not working at all. Gives some feedback and the code itself is part of a workaround that is not documented.
## Why set size twice? With position in the middle?
It is a standard way of moving and resizing a window to a new position to ensure the size is correct. I have not personally seen the issue that the first `size()` call would prevent, but it is a minor addition which could prevent headaches in the future especially when multiple monitors are used. Others have thought it worthy to explicitly note down.
## How to get around a windows movement and resize animation:
The animation is a result of the attribute `AXEnhancedUserInterface` being enabled on an entire app. The current workaround is to access the application element, temporarily set the attribute to false, and then revert it after the position and size change.
Rejected workaround:
- Waiting for the animation to finish. Have to guess the animation length and app speed
Tradeoffs:
- Undocumented workaround: Can be changed or removed without notice

## Who snaps the selected window?
InputMonitor asks OverlayPanel for the information of the highlighted zone and uses that info to set the windows new size and position. This keeps all the accessibility code in one place and keeps OverlayPanel to its single task of drawing, as opposed to if OverlayPanel took in the window and set it. Another class could be built to handle all window actions, but it is overkill right now.
## Where are accessibility permissions checked?
In the menu itself, so it can determine whether to render a button requesting the permissions or not.
And in the detection of a mouse down event. Originally, the check would fire for any event, but with the drag event added, it would fire multiple times a second. Mouse down is the best place to put it since that prevents the state from going any further from .noAction or .readyForWindow. Which means it will never run code which accesses any window information. When shift is pressed (at .noAction), only the state changes.

## How are draggable windows determined?
They are determined by storing a selected windows position on MouseDown and then checking whether the windows position changes at any point on the event MouseDrag.
They are NOT determined by trying to figure out if the window element selected is draggable since there is no standard and it can range from a AXToolBar element to juse a Group element.
If the window moves:
- Before Shift: The window is already known to be moveable so Shift activates the overlay
- After Shift: The overlay activates as soon as position change is confirmed by the MouseDrag event

## Why not use a variable to track if a window is draggable and set it to 'false' if it can't be moved?
On macOS, when in the early stages of moving a window, the windows position itself can lag behind the actual mouse position. So if the mouse moves and the window doesn't (even if the window is correctly selected), it will be incorrectly marked as undraggable.

## Where does the check for "Did the window move?" happen?
It occurs in the event handler instead of updateState(). It makes more sense for updateState to actually updateState when it is called, which wouldn't be guaranteed if it was handled in the func itself. This also allows testing updateState() by just feeding inputs and not mocking other funcs.

## Current Limitations:
- Dragging out tabs that create new windows won't activate the overlay, since the tracked window object is the original unmoving window
- Frozen windows not handled yet through timeouts
- Functionality does not work for full screen apps (intended)
