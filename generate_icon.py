from PIL import Image, ImageDraw, ImageFont
import os

# Create directory if it doesn't exist
os.makedirs('assets/icon', exist_ok=True)

# Define size and colors
size = (1024, 1024)
teal_color = "#0D9488"
white_color = "#FFFFFF"

# Create image with solid teal background
img = Image.new('RGB', size, color=teal_color)
draw = ImageDraw.Draw(img)

# Load font - try to load a system font or fallback to default
try:
    font_path = "arialbd.ttf" # Bold arial
    font = ImageFont.truetype(font_path, 400)
except IOError:
    # If custom font fails, try default (size might be small but it will work as placeholder)
    try:
         font = ImageFont.truetype("arial.ttf", 400)
    except:
         font = ImageFont.load_default()

# Draw text "MY" in center
text = "MY"
# Get text bounding box
left, top, right, bottom = draw.textbbox((0, 0), text, font=font)
text_width = right - left
text_height = bottom - top

# Calculate position
x = (size[0] - text_width) / 2
y = (size[1] - text_height) / 2 - (top * 0.2) # Adjustment for visual centering

draw.text((x, y), text, fill=white_color, font=font)

# Draw a simplified magnifying glass hint (optional, keeping it simple as requested: "simple white MY text icon")
# Just the text is fine for a clean look as requested in "Simplest approach".

# Save the image
img.save('assets/icon/icon.png')
print("Icon generated at assets/icon/icon.png")
