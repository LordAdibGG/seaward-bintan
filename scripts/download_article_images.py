import json
import os
import sys
import time
import urllib.request
import urllib.parse

ARTICLES_QUERY = [
    {
        "id": "article_001",
        "title": "Ekosistem Padang Lamun di Perairan Bintan",
        "search": "seagrass meadow underwater"
    },
    {
        "id": "article_002",
        "title": "Status Konservasi Penyu Laut",
        "search": "Chelonia mydas juvenile"
    },
    {
        "id": "article_003",
        "title": "Panduan Etika Berjumpa Biota Laut",
        "search": "diver watching sea turtle"
    },
    {
        "id": "article_004",
        "title": "Terumbu Karang Hutan Hujan Laut",
        "search": "Coral reef underwater tropical fish"
    },
    {
        "id": "article_005",
        "title": "Duyung Mamalia Pemakan Lamun",
        "search": "Dugong Marsa Alam"
    },
    {
        "id": "article_006",
        "title": "Hukum Perlindungan Biota Laut",
        "search": "patrol boat maritime coast guard"
    },
    {
        "id": "article_007",
        "title": "Hutan Mangrove Pesisir Bintan",
        "search": "Mangrove roots, Bintan Island, Indonesia"
    },
    {
        "id": "article_008",
        "title": "Estuari dan Muara Sungai Pesisir",
        "search": "estuary coastal river mouth landscape"
    },
    {
        "id": "article_009",
        "title": "Hiu Paus dan Pari Manta",
        "search": "Rhincodon typus underwater"
    },
    {
        "id": "article_010",
        "title": "Kawasan Konservasi Perairan Daerah Bintan",
        "search": "tropical coral reef island lagoon aerial"
    },
    {
        "id": "article_011",
        "title": "Panduan Pertolongan Pertama Satwa Terdampar",
        "search": "marine animal rescue beach"
    },
    {
        "id": "article_012",
        "title": "Panduan Nelayan Bebas Bycatch dan Jaring",
        "search": "Freeing green sea turtle from net"
    },
    {
        "id": "article_013",
        "title": "Panduan Snorkeling Ramah Karang",
        "search": "snorkeling tropical reef"
    }
]

HEADERS = {
    'User-Agent': 'SeaWardConservationApp/1.0 (muhammad.educational.project@umrah.ac.id)'
}

OUTPUT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "assets", "images"))
os.makedirs(OUTPUT_DIR, exist_ok=True)

def get_file_url(filename):
    api = f"https://commons.wikimedia.org/w/api.php?action=query&titles={urllib.parse.quote(filename)}&prop=imageinfo&iiprop=url|size|mime&format=json"
    req = urllib.request.Request(api, headers=HEADERS)
    with urllib.request.urlopen(req) as resp:
        data = json.loads(resp.read().decode('utf-8'))
        pages = data.get('query', {}).get('pages', {})
        for _, page in pages.items():
            imageinfo = page.get('imageinfo', [])
            if imageinfo:
                return imageinfo[0].get('url')
    return None

def search_wikimedia_image(query):
    api = f"https://commons.wikimedia.org/w/api.php?action=query&list=search&srsearch={urllib.parse.quote(query)}&srnamespace=6&format=json&srlimit=5"
    req = urllib.request.Request(api, headers=HEADERS)
    with urllib.request.urlopen(req) as resp:
        data = json.loads(resp.read().decode('utf-8'))
        results = data.get('query', {}).get('search', [])
        for item in results:
            title = item.get('title', '')
            lower = title.lower()
            if any(lower.endswith(ext) for ext in ['.jpg', '.jpeg', '.png']):
                time.sleep(1)
                url = get_file_url(title)
                if url:
                    return title, url
    return None, None

def download_image(url, target_path):
    req = urllib.request.Request(url, headers=HEADERS)
    with urllib.request.urlopen(req) as resp:
        content = resp.read()
        with open(target_path, 'wb') as f:
            f.write(content)
    return len(content)

def main():
    print("Starting download of educational article images...")
    for item in ARTICLES_QUERY:
        article_id = item["id"]
        target_file = os.path.join(OUTPUT_DIR, f"{article_id}.jpg")
        print(f"\nProcessing {article_id}: {item['title']} (Search: {item['search']})")
        
        title, img_url = search_wikimedia_image(item['search'])
        if not img_url:
            print(f"  Fallback search for {article_id}...")
            time.sleep(1)
            title, img_url = search_wikimedia_image(item['title'].split()[0])
            
        if img_url:
            print(f"  Found: {title}")
            print(f"  URL: {img_url}")
            try:
                time.sleep(1)
                sz = download_image(img_url, target_file)
                print(f"  Saved to {target_file} ({sz} bytes)")
            except Exception as e:
                print(f"  Failed to download: {e}")
        else:
            print(f"  No image found for {article_id}")
            
        time.sleep(1.5)

if __name__ == '__main__':
    main()
