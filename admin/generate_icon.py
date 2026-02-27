import base64
import os

# Base64 for a simple blue square icon with a white cross (approximate representation or just a blue icon)
# This is a raw valid PNG data for a blue icon with a white plus.
# Generated or taken from a standard placeholder.
icon_base64 = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAABGdBTUEAALGPC/xhBQAAACBjSFJNAAB6JgAAgIQAAPoAAACA6AAAdTAAAOpgAAA6mAAAF3CculE8AAAABmJLR0QA/wD/AP+gvaeTAAAAB3RJTUUH5gIPEBw25yaR6wAAAmZJREFUeNrt2r9rFEEUB/D3NicX/4BwFywEwUQvbQyClY1/gIWFFoK2gtiJ2GgR/wArCxsREbS0sLNS0FbaWIiFhX8glnbCHbnLzM3uzO3u3u4+8Hbh7h7v/bzfm5vbvVk555S2tKUtbWlLW9rSlra0pS3/Q845W1hY2Dk/P39taWnp7uTk5B8iMszMzFyaTqdv5+fn705OTv6IyDAxMXF5Zmbm/szMzO3p6enbjUbj7+j9/f336/X6g/39/Y81xsw/Jicn783Pz9+fmZm53W63/46u1+sP1tfXP1Sr1Q/1ev1jM98453AAgHMOi4uLd+fm5u4tLCzcazabf0eXy+WH6+vrH6rV6od6vf6x2Ww2845Op3Ov3W7faze3t7fvtNvtO+12+8/oarX6eG1t7XG1Wn1cq9U+VqvVj3lHp9O5126377Xb7f/ZajQad9vtdjPfmHMOi4uLd+fm5u4tLCzcazabf0eXy+WH6+vrH6rV6od6vf6x2Ww2841zDgcHCOccFhcX787Nzd1bWFi412w2/44ul8sP19fXP1Sr1Q/1ev1js9ls5h2dTudeu92+127/n9Vqte7u7u7earVad/e6Xq8/Xltbe1ytVh/XarWP1Wr1Y97R6XTuPfvf8H9ZzjlzEokkEokkEokkEokkEokkEokkEokkEokkEokkEokkEokkEokkEokkEokkEokkEokkEokkEokkEokkEokkEokkEokkEokkEokkEokkEokkEokkEokkEokkEokkEokkEokkEokkEokkEokkEokkEokkEokkEon8z/wBq8Yj9/B21yMAAAAASUVORK5CYII="

def save_icon(path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(base64.b64decode(icon_base64))
    print(f"Saved icon to {path}")

# Paths
react_path = r"c:\Users\KADIYA\Desktop\ARTH\Personal\Mission Projects\PMJAY\maa_yojana_tracker\find_n_claim_admin\public\assets\icon\icon.png"
flutter_path = r"c:\Users\KADIYA\Desktop\ARTH\Personal\Mission Projects\PMJAY\maa_yojana_tracker\assets\icon\icon.png"

try:
    save_icon(react_path)
    save_icon(flutter_path)
    print("Icon generation successful.")
except Exception as e:
    print(f"Error saving icon: {e}")
