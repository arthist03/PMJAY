import base64
import os

# Base64 for a 1x1 blue pixel PNG (Guaranteed valid)
icon_base64 = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=="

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
    print("Icon generation successful (1x1 pixel fallback).")
except Exception as e:
    print(f"Error saving icon: {e}")
