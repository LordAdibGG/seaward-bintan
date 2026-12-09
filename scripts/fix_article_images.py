import json
import urllib.request
import urllib.parse

HEADERS = {'User-Agent': 'SeaWardBot/1.0 (muhammad.educational.project@umrah.ac.id)'}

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

dl('File:Scuba diver and turtle in the Red Sea.jpg', r'C:\Users\muham\.gemini\antigravity\scratch\seaward\assets\images\article_003.jpg')
dl("File:Aerial of SE Misool's Balbulol Islands.jpg", r'C:\Users\muham\.gemini\antigravity\scratch\seaward\assets\images\article_010.jpg')
