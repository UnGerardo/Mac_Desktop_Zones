
```mermaid
%% Two data values we will be using:
%% selectedWindow - Window object which is a live handle
%% windowPosition - CGPoint, window position on mouseDown
%% Mouse position 
%% These can be found as associated values to UserInput

flowchart TD
    A[NoAction]
    B["
        WindowSelected
        - selectedWindow = window
        - windowPosition = window.pos
    "]
    C[ReadyForWindow]
    D["
        MonitoringWindow
        - selectedWindow = window
        - windowPosition = window.pos
    "]
    E["
        WindowDraggable
        - selectedWindow = window
    "]
    G["
        OverlayActive
        - selectedWindow = window
    "]

    %% Any event not shown is ignored

    %% Transition states are formatted as
    %% UserInput + Action? + Data passed to next state?
    A --> |MouseDown: Window selected + _ + Window object| B
    A --> |MouseDown: Window not selected| A
    A --> |ShiftActive| C

    B --> |MouseUp| A
    B --> |ShiftActive + _ + Window Object| D
    B --> |MouseDrag: Moves + _ + Window Object| E

    C --> |MouseDown: Window selected + _ + Window Object| D
    C --> |MouseDown: Window not selected| C
    C --> |ShiftInactive| A

    D --> |MouseDrag: Window Moves + Show overlay + Window Object| G
    D --> |MouseUp| C
    D --> |ShiftInactive + _ + Window Object (Position is not updated)| B

    E --> |MouseUp| A
    E --> |ShiftActive + Show overlay + Window Object| G

    G --> |MouseUp + Resize to zone & Hide overlay + Mouse position|  C
    G --> |ShiftInactive + Hide overlay + Window Object| E
    G --> |MouseDrag + Update highlighted zone + Mouse position| G
```

