import os
from PIL import Image

ASSETS_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "assets", "images"))
MAX_DIM = 1280
QUALITY = 82

def compress_images():
    total_before = 0
    total_after = 0
    
    files = [f for f in os.listdir(ASSETS_DIR) if f.lower().endswith(('.jpg', '.jpeg', '.png'))]
    print(f"Found {len(files)} images to optimize.")
    
    for f in files:
        path = os.path.join(ASSETS_DIR, f)
        size_before = os.path.getsize(path)
        total_before += size_before
        
        try:
            with Image.open(path) as img:
                img = img.convert('RGB')
                w, h = img.size
                
                # Resize if larger than MAX_DIM
                if max(w, h) > MAX_DIM:
                    if w > h:
                        new_w = MAX_DIM
                        new_h = int(h * (MAX_DIM / w))
                    else:
                        new_h = MAX_DIM
                        new_w = int(w * (MAX_DIM / h))
                    img = img.resize((new_w, new_h), Image.Resampling.LANCZOS)
                
                # Save optimized
                img.save(path, format='JPEG', quality=QUALITY, optimize=True)
                
            size_after = os.path.getsize(path)
            total_after += size_after
            reduction = (1 - (size_after / size_before)) * 100
            print(f"Compressed {f}: {size_before // 1024} KB -> {size_after // 1024} KB ({reduction:.1f}% reduction)")
        except Exception as e:
            print(f"Error processing {f}: {e}")
            total_after += size_before

    print("-" * 50)
    print(f"Total Before: {total_before / (1024*1024):.2f} MB")
    print(f"Total After : {total_after / (1024*1024):.2f} MB")
    print(f"Total Saved : {(total_before - total_after) / (1024*1024):.2f} MB ({(1 - (total_after / total_before))*100:.1f}%)")

if __name__ == "__main__":
    compress_images()
