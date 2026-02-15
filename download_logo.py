import urllib.request
import os

url = "https://upload.wikimedia.org/wikipedia/commons/e/e8/All_India_Institute_of_Medical_Sciences%2C_Jodhpur_Logo.png"
paths = [
    "assets/aiims_logo.png",
    "find_n_claim_admin/public/aiims_logo.png"
]

req = urllib.request.Request(
    url, 
    data=None, 
    headers={
        'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36'
    }
)

try:
    with urllib.request.urlopen(req) as response:
        data = response.read()
        for path in paths:
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with open(path, "wb") as f:
                f.write(data)
            print(f"Downloaded to {path}")
except Exception as e:
    print(f"Failed to download: {e}")
