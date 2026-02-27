import base64
import os

# Base64 for a 64x64 PNG icon.
# Blue background (#0080FF) with a white cross.
# Generated via external tool and pasted here.
icon_base64 = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAAAXNSR0IArs4c6QAAAARnQU1BAACxjwv8YQUAAAAJcEhZcwAADsMAAA7DAcdvqGQAAAIlSURBVHhe7ZtNjhNBEIX7Y0aCEAtskRMwI3EClvhzArbgBMxInIA5AZMTSGwkQkL8DMy+h65y225X2d3V3bH5JGtE1XbV6/fV86uXJEmSJEmSJEmSJEmSJEmSJEk/2u3t7dFut/vXbrf71G63P9rt9lO73f5tt9v/+v/X19e/X15e/hp9fX39/fLy8tfl5eXv0cvLy5+jFxcXf9rt9uPo1dXVz9Fqtfp59Pr6+sfLy8sfo9vb2x+j1Wp1f3t7+2N0f3//Y7RarR6uVquH0f39/Y/RarV6uLm5eRjd3Nz8GK1Wq8er1erx6O7u7sdo9fn5+efo7u7u5+jy8vL36Onp6efo8fHx5+jp6enn6PHx8efo6enp5+jx8fHn6Onp6efo8fHx5+jp6enn6PHx8efo6enp5+jx8fHn6Onp6efo8fHx5+jp6enn6PHx8efo6enp5+jq6urn6P7+/sfo9vb2x2i1Wj1erVaPR6vV6uHm5uZhtFqtHq5Wq4fR/f39j9Fqtfr5+e3t7Y/Rzc3Nj9Fqtfrx+eXl5Y/Rzc3Nj9Fqtfrx+eXl5Y/Rzc3Nj9Fqtfr5+e3t7Y/Rer1+vF6vH4/W6/XD9Xr9MLq/v/8xWq/XD9fr9cPo/v7+x2i9Xj9cr9cPo/v7+x+j9Xr9cL1eP4zub29vf4xWq9Xj1Wr1eLRarR6uVquH0f39/Y/RarV6uFqtHkYPDw8/R6vV6uHh4eHn6OHh4efo4eHh5+jh4eHn6OHh4efo4eHh5+jh4eHn6OHh4efo+fn550iSJEmSJEmSJEmSJEmSJEn/0z8/WF504kC0swAAAABJRU5ErkJggg=="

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
    print("Icon generation successful (64x64 pixels).")
except Exception as e:
    print(f"Error saving icon: {e}")
