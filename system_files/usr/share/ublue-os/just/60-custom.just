# Show what the Acer Atlas image adds and whether it is active
[group("acer-atlas")]
acer-atlas-status:
    /usr/bin/acer-atlas status

# Turn the measured speaker correction for the Atlas 8 on or off (ACTION: on | off)
[group("acer-atlas")]
acer-atlas-speakers ACTION:
    sudo /usr/bin/acer-atlas speakers {{ ACTION }}
