import json
import os
import urllib.request
import urllib.parse

HEADERS = {'User-Agent': 'SeaWardConservation/1.0 (muhammad.educational.project@umrah.ac.id)'}
ASSETS_IMAGES_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', 'assets', 'images'))

def dl(title, out):
    api = f'https://commons.wikimedia.org/w/api.php?action=query&titles={urllib.parse.quote(title)}&prop=imageinfo&iiprop=url&format=json'
    req = urllib.request.Request(api, headers=HEADERS)
    with urllib.request.urlopen(req) as r:
        d = json.loads(r.read().decode('utf-8'))
        url = list(d['query']['pages'].values())[0]['imageinfo'][0]['url']
    req2 = urllib.request.Request(url, headers=HEADERS)
    with urllib.request.urlopen(req2) as r2:
        with open(out, 'wb') as f:
            f.write(r2.read())
    print(f'Done {out} from {title}')

dl('File:Scuba diver and turtle in the Red Sea.jpg', os.path.join(ASSETS_IMAGES_DIR, 'article_003.jpg'))
dl("File:Aerial of SE Misool's Balbulol Islands.jpg", os.path.join(ASSETS_IMAGES_DIR, 'article_010.jpg'))
