
```mermaid
%% Two data values we will be using:
%% selectedWindow - Window object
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
    A --> |MouseDown: Window selected + _ + Window object & pos| B
    A --> |MouseDown: Window not selected| A
    A --> |ShiftActive| C

    B --> |MouseUp| A
    B --> |ShiftActive + _ + Window Object & pos| D
    B --> |MouseDrag: Moves + _ + Window Object & Mouse Position| E

    C --> |MouseDown: Window selected + _ + Window Object & pos| D
    C --> |MouseDown: Window not selected| C
    C --> |ShiftInactive| A

    D --> |MouseDrag: Window Moves + Show overlay + Window Object & Mouse Position| G
    D --> |MouseUp| C
    D --> |ShiftInactive + _ + Window Object & pos| B

    E --> |MouseUp| A
    E --> |ShiftActive + Show overlay + Window Object| G
    E --> |MouseDrag + _ + Window Object & Mouse Position| E

    G --> |MouseUp + Resize to zone & Hide overlay + Mouse position|  C
    G --> |ShiftInactive + Hide overlay + Window Object| E
    G --> |MouseDrag + Update highlighted zone + Mouse position| G
```

