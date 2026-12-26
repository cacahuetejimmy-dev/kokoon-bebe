import json,urllib.request,urllib.parse
C=dict(LFRS=(47.15,-1.61),LFPO=(48.72,2.38),LFML=(43.44,5.22),LFST=(48.54,7.63),LFRB=(48.45,-4.42),LFLL=(45.73,5.08),LFQQ=(50.57,3.10),LFBD=(44.83,-0.70),LFBO=(43.63,1.37),LFMN=(43.66,7.21),LFLB=(45.64,5.88),LFRN=(48.07,-1.73))
V='temperature_2m,weather_code,visibility,precipitation,precipitation_probability,cloud_cover,cloud_cover_low,relative_humidity_2m'
def get(**k):
    q=dict(latitude=','.join(str(a) for a,_ in C.values()),longitude=','.join(str(b) for _,b in C.values()),timezone='UTC',forecast_days=1,**k)
    return json.load(urllib.request.urlopen('https://api.open-meteo.com/v1/forecast?'+urllib.parse.urlencode(q),timeout=30))
def show(tag,l,cur):
    out={}
    for n,d in zip(C,l):
        h=d['hourly'];i=[t[11:13] for t in h['time']].index('10')
        out[n]={'cur':d.get('current'),**{k:v[i:i+4] for k,v in h.items() if k!='time'}}
    s=json.dumps(out,separators=(',',':'))
    for j in range(0,len(s),3500): print(f'::notice::{tag}@@{j:06d}@@'+s[j:j+3500])
show('best',get(hourly=V,current='temperature_2m,weather_code,visibility,precipitation,cloud_cover'),1)
show('mod',get(hourly='weather_code,visibility,precipitation',models='meteofrance_seamless,icon_seamless'),0)
