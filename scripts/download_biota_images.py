import urllib.request
import json
import os

target_dir = os.path.join(os.path.dirname(__file__), '..', 'assets', 'images')
os.makedirs(target_dir, exist_ok=True)

headers = {
    'User-Agent': 'SeaWardConservation/1.0 (muhammadadib@umrah.ac.id)'
}

queries = {
    'biota_001': 'Dugong dugon',
    'biota_002': 'Chelonia mydas',
    'biota_003': 'Eretmochelys imbricata',
    'biota_004': 'Dermochelys coriacea',
    'biota_005': 'Tursiops aduncus',
    'biota_006': 'Rhincodon typus',
    'biota_007': 'Mobula alfredi',
    'biota_008': 'Tridacna gigas',
    'biota_009': 'Heliopora coerulea',
    'biota_010': 'Birgus latro',
    'biota_011': 'Hippocampus kuda',
    'biota_012': 'Tachypleus gigas',
    'biota_013': 'Enhalus acoroides',
    'biota_014': 'Sargassum'
}

results = {}

for biota_id, query in queries.items():
    print(f"Searching for {biota_id}: {query}...")
    # Search Wikipedia page
    search_url = f"https://en.wikipedia.org/w/api.php?action=query&titles={urllib.parse.quote(query)}&prop=pageimages&format=json&pithumbsize=1000"
    req = urllib.request.Request(search_url, headers=headers)
    try:
        with urllib.request.urlopen(req) as resp:
            data = json.loads(resp.read().decode('utf-8'))
            pages = data.get('query', {}).get('pages', {})
            img_url = None
            for p_id, p_info in pages.items():
                if 'thumbnail' in p_info:
                    img_url = p_info['thumbnail']['source']
                    break
            
            if not img_url:
                # Fallback to search query
                search_url2 = f"https://commons.wikimedia.org/w/api.php?action=query&generator=search&gsrsearch={urllib.parse.quote(query)}&gsrnamespace=6&prop=imageinfo&iiprop=url&iiurlwidth=1000&format=json"
                req2 = urllib.request.Request(search_url2, headers=headers)
                with urllib.request.urlopen(req2) as resp2:
                    data2 = json.loads(resp2.read().decode('utf-8'))
                    pages2 = data2.get('query', {}).get('pages', {})
                    for p_id, p_info in pages2.items():
                        infos = p_info.get('imageinfo', [])
                        if infos:
                            img_url = infos[0].get('thumburl') or infos[0].get('url')
                            break

            if img_url:
                print(f"  Found image: {img_url}")
                # Download to assets/images/<biota_id>.jpg
                out_path = os.path.join(target_dir, f"{biota_id}.jpg")
                img_req = urllib.request.Request(img_url, headers=headers)
                with urllib.request.urlopen(img_req) as img_resp:
                    img_bytes = img_resp.read()
                    with open(out_path, 'wb') as f:
                        f.write(img_bytes)
                print(f"  Saved to {out_path} ({len(img_bytes)} bytes)")
                results[biota_id] = {
                    'query': query,
                    'url': img_url,
                    'local_path': f"assets/images/{biota_id}.jpg",
                    'size': len(img_bytes)
                }
            else:
                print(f"  No image found for {query}")
    except Exception as e:
        print(f"  Error for {query}: {e}")

print("\nSummary:")
print(json.dumps(results, indent=2))
