#!/usr/bin/env python3
"""Climate of every club's town and of every country's national ground.

Reads ten years of daily values (2014 to 2023) from NASA POWER, which are free to use, and
writes frequencies for each month to data/climate.json. No daily value is kept.
Usage: import_climate.py CACHE_FOLDER. What is in the cache is not fetched again.

For each place and month, as whole numbers:
 0 mean temperature in tenths of a degree, 1 its spread from day to day in tenths
 2 days with rain in percent, 3 how many of them are heavy (10 mm and more)
 4 wind in tenths of m/s, 5 days with strong wind in percent
 6 days with fog in percent, 7 cloud in percent
 8 days with snowfall in percent, 9 days with snow on the ground in percent
"""
import json, pathlib, statistics, sys, time, urllib.request
from concurrent.futures import ThreadPoolExecutor

ROOT = pathlib.Path(__file__).resolve().parent.parent
URL = ("https://power.larc.nasa.gov/api/temporal/daily/point?parameters=T2M,PRECTOTCORR,WS10M,T2MDEW,CLOUD_AMT,SNODP"
       "&community=AG&longitude=%s&latitude=%s&start=20140101&end=20231231&format=JSON")

# league: town latitude longitude clubs ; ...
CLUBS = {
"en": """London 51.5 -0.1 arsenal-fc brentford-fc chelsea-fc crystal-palace-fc fulham-fc tottenham-hotspur-fc charlton-athletic-fc millwall-fc queens-park-rangers-fc west-ham-united-fc barnet-fc bromley-fc watford-fc;
Bournemouth 50.7 -1.9 afc-bournemouth; Birmingham 52.5 -1.9 aston-villa-fc birmingham-city-fc west-bromwich-albion-fc wolverhampton-wanderers-fc walsall-fc;
Brighton 50.8 -0.1 brighton-hove-albion-fc crawley-town; Coventry 52.4 -1.5 coventry-city-fc; Liverpool 53.4 -3.0 everton-fc liverpool-fc tranmere-rovers;
Hull 53.7 -0.4 hull-city-afc grimsby-town; Ipswich 52.1 1.2 ipswich-town-fc colchester-united; Leeds 53.8 -1.5 leeds-united-fc harrogate-town;
Manchester 53.5 -2.3 manchester-city-fc manchester-united-fc bolton-wanderers-fc oldham-athletic salford-city; Newcastle 55.0 -1.6 newcastle-united-fc sunderland-afc;
Nottingham 53.0 -1.2 nottingham-forest-fc derby-county-fc notts-county; Blackburn 53.7 -2.5 blackburn-rovers-fc burnley-fc preston-north-end-fc accrington-stanley;
Bristol 51.5 -2.6 bristol-city-fc bristol-rovers; Cardiff 51.5 -3.2 cardiff-city-fc newport-county; Lincoln 53.2 -0.5 lincoln-city-fc; Middlesbrough 54.6 -1.2 middlesbrough-fc;
Norwich 52.6 1.3 norwich-city-fc; Portsmouth 50.8 -1.1 portsmouth-fc southampton-fc; Sheffield 53.4 -1.5 sheffield-united-fc chesterfield-fc; Stoke 53.0 -2.2 stoke-city-fc crewe-alexandra;
Swansea 51.6 -3.9 swansea-city-afc; Wrexham 53.0 -3.0 wrexham-afc shrewsbury-town; Barrow 54.1 -3.2 barrow-afc; Fleetwood 53.9 -3.0 fleetwood-town; Cambridge 52.2 0.1 cambridge-united;
Cheltenham 51.9 -2.1 cheltenham-town; Gillingham 51.4 0.6 gillingham-fc; Milton-Keynes 52.0 -0.8 milton-keynes-dons; Swindon 51.6 -1.8 swindon-town""",
"de": """Cologne 50.9 7.0 1-fc-koln bayer-04-leverkusen; Berlin 52.5 13.4 1-fc-union-berlin; Mainz 50.0 8.3 1-fsv-mainz-05; Dortmund 51.5 7.4 borussia-dortmund fc-schalke-04;
Gladbach 51.2 6.4 borussia-monchengladbach; Frankfurt 50.1 8.7 eintracht-frankfurt; Augsburg 48.4 10.9 fc-augsburg; Munich 48.1 11.6 fc-bayern-munchen; Hamburg 53.6 10.0 hamburger-sv;
Leipzig 51.3 12.4 rb-leipzig; Freiburg 48.0 7.8 sc-freiburg; Paderborn 51.7 8.8 sc-paderborn-07; Elversberg 49.3 7.1 sv-07-elversberg; Bremen 53.1 8.8 sv-werder-bremen;
Sinsheim 49.3 8.9 tsg-1899-hoffenheim; Stuttgart 48.8 9.2 vfb-stuttgart""",
"es": """Bilbao 43.3 -2.9 athletic-club; Pamplona 42.8 -1.6 ca-osasuna; Madrid 40.4 -3.7 club-atletico-de-madrid getafe-cf rayo-vallecano-de-madrid real-madrid-cf; Vitoria 42.8 -2.7 deportivo-alaves;
Elche 38.3 -0.7 elche-cf; Barcelona 41.4 2.2 fc-barcelona rcd-espanyol-de-barcelona; Valencia 39.5 -0.4 levante-ud valencia-cf villarreal-cf; Malaga 36.7 -4.4 malaga-cf; Vigo 42.2 -8.7 rc-celta-de-vigo;
Coruna 43.4 -8.4 rc-deportivo-la-coruna; Seville 37.4 -6.0 real-betis-balompie sevilla-fc; Santander 43.5 -3.8 real-racing-club-de-santander; San-Sebastian 43.3 -2.0 real-sociedad-de-futbol""",
"fr": """Auxerre 47.8 3.6 aj-auxerre; Angers 47.5 -0.6 angers-sco; Monaco 43.7 7.4 as-monaco-fc ogc-nice; Troyes 48.3 4.1 es-troyes-ac; Lorient 47.7 -3.4 fc-lorient; Le-Havre 49.5 0.1 le-havre-ac;
Le-Mans 48.0 0.2 le-mans-fc; Lille 50.6 3.1 lille-osc racing-club-de-lens; Marseille 43.3 5.4 olympique-de-marseille; Lyon 45.8 4.8 olympique-lyonnais; Paris 48.9 2.3 paris-fc paris-saint-germain-fc;
Strasbourg 48.6 7.8 rc-strasbourg-alsace; Brest 48.4 -4.5 stade-brestois-29; Rennes 48.1 -1.7 stade-rennais-fc-1901; Toulouse 43.6 1.4 toulouse-fc""",
"it": """Milan 45.5 9.2 ac-milan ac-monza atalanta-bc como-1907 fc-internazionale-milano; Florence 43.8 11.3 acf-fiorentina; Rome 41.9 12.5 as-roma ss-lazio; Bologna 44.5 11.3 bologna-fc-1909;
Cagliari 39.2 9.1 cagliari-calcio; Frosinone 41.6 13.3 frosinone-calcio; Genoa 44.4 8.9 genoa-cfc; Turin 45.1 7.7 juventus-fc torino-fc; Parma 44.8 10.3 parma-calcio-1913 us-sassuolo-calcio;
Naples 40.8 14.2 ssc-napoli; Udine 46.1 13.2 udinese-calcio; Lecce 40.4 18.2 us-lecce; Venice 45.4 12.3 venezia-fc""",
"nl": """The-Hague 52.1 4.3 ado-den-haag; Amsterdam 52.3 4.9 afc-ajax az telstar-1963; Groningen 53.2 6.6 fc-groningen; Enschede 52.2 6.9 fc-twente-65; Utrecht 52.1 5.1 fc-utrecht;
Rotterdam 51.9 4.5 feyenoord-rotterdam sbv-excelsior sparta-rotterdam; Sittard 51.0 5.9 fortuna-sittard; Deventer 52.3 6.2 go-ahead-eagles pec-zwolle; Nijmegen 51.8 5.8 nec; Eindhoven 51.4 5.5 psv;
Leeuwarden 53.2 5.8 sc-cambuur-leeuwarden sc-heerenveen; Tilburg 51.6 5.1 willem-ii-tilburg""",
"pt": """Viseu 40.7 -7.9 academico-de-viseu-fc; Lisbon 38.7 -9.1 casa-pia-ac cf-estrela-da-amadora fc-alverca gd-estoril-praia sport-lisboa-e-benfica sporting-clube-de-portugal;
Funchal 32.7 -16.9 cd-nacional cs-maritimo; Azores 37.7 -25.7 cd-santa-clara; Porto 41.2 -8.6 fc-arouca fc-famalicao fc-porto rio-ave-fc; Braga 41.5 -8.4 gil-vicente-fc moreirense-fc sporting-clube-de-braga vitoria-guimaraes""",
"br": """Rio 22.9S -43.2 botafogo-fr cr-flamengo cr-vasco-da-gama fluminense-fc; Belo-Horizonte 19.9S -43.9 ca-mineiro cruzeiro-ec; Curitiba 25.4S -49.3 ca-paranaense coritiba-fbc; Chapeco 27.1S -52.6 chapecoense-af;
Belem 1.5S -48.5 clube-do-remo; Salvador 13.0S -38.5 ec-bahia ec-vitoria; Porto-Alegre 30.0S -51.2 gremio-fbpa sc-internacional; Mirassol 20.8S -49.5 mirassol-fc; Braganca 23.0S -46.5 rb-bragantino;
Santos 24.0S -46.3 santos-fc; Sao-Paulo 23.6S -46.6 sao-paulo-fc sc-corinthians-paulista se-palmeiras""",
"be": """Bruges 51.2 3.2 cercle-brugge club-brugge-kv sv-zulte-waregem; Brussels 50.9 4.4 fcv-dender-eh rsc-anderlecht union-saint-gilloise kv-mechelen oud-heverlee-leuven; Ghent 51.1 3.7 kaa-gent;
Genk 51.0 5.5 krc-genk sint-truidense-vv; Antwerp 51.2 4.4 royal-antwerp-fc kvc-westerlo; Charleroi 50.4 4.4 raal-la-louviere sporting-charleroi; Liege 50.6 5.6 standard-liege""",
"sco": """Aberdeen 57.1 -2.1 aberdeen-fc; Glasgow 55.9 -4.3 celtic-fc rangers-fc st-mirren-fc motherwell-fc; Dundee 56.5 -3.0 dundee-fc dundee-united; Edinburgh 55.9 -3.2 heart-of-midlothian hibernian-fc livingston-fc falkirk-fc; Kilmarnock 55.6 -4.5 kilmarnock-fc""",
"at": """Vienna 48.2 16.4 austria-wien rapid-wien austria-wien-ii rapid-wien-ii first-vienna-fc floridsdorfer-ac fc-admira-wacker sv-stripfing-weiden; Linz 48.3 14.3 fc-blau-weiss-linz lask fc-hertha-wels sku-amstetten;
Graz 47.1 15.4 grazer-ak sturm-graz sturm-graz-ii tsv-hartberg; Salzburg 47.8 13.0 rb-salzburg fc-liefering austria-salzburg; Altach 47.4 9.7 scr-altach austria-lustenau schwarz-weiss-bregenz; Ried 48.2 13.5 sv-ried;
Wolfsberg 46.8 14.8 wolfsberger-ac sk-austria-klagenfurt; Innsbruck 47.3 11.6 wsg-tirol; Kapfenberg 47.4 15.3 kapfenberger-sv-1919; St-Polten 48.2 15.6 skn-st-polten""",
"gr": """Athens 38.0 23.7 ae-kifisias aek-athen atromitos olympiakos-piraeus panathinaikos; Larissa 39.6 22.4 ae-larissa; Thessaloniki 40.6 22.9 aris-saloniki paok-saloniki; Tripoli-Greece 37.5 22.4 asteras-tripolis;
Livadeia 38.4 22.9 levadiakos; Heraklion 35.3 25.1 ofi-heraklion; Agrinio 38.6 21.4 panetolikos; Serres 41.1 23.5 panserraikos; Volos 39.4 22.9 volos-nfc""",
"tr": """Alanya 36.5 32.0 alanyaspor; Antalya 36.9 30.7 antalyaspor; Istanbul 41.0 29.0 besiktas eyupspor fatih-karagumruk fenerbahce galatasaray istanbul-basaksehir kasmpasa-sk; Rize 41.0 40.5 caykur-rizespor;
Gaziantep 37.1 37.4 gaziantep-fk; Ankara 39.9 32.9 genclerbirligi; Izmir 38.4 27.1 goztepe; Kayseri 38.7 35.5 kayserispor; Izmit 40.8 29.9 kocaelispor; Konya 37.9 32.5 konyaspor; Samsun 41.3 36.3 samsunspor; Trabzon 41.0 39.7 trabzonspor""",
"ar": """Buenos-Aires 34.6S -58.4 argentinos-juniors banfield barracas-central boca-juniors defensa-y-justicia deportivo-riestra huracan independiente lanus platense racing-club river-plate san-lorenzo tigre velez-sarsfield;
Mar-del-Plata 38.0S -57.6 aldosivi; Tucuman 26.8S -65.2 atletico-tucuman; Cordoba 31.4S -64.2 belgrano-de-cordoba instituto-de-cordoba talleres-de-cordoba; Santiago-del-Estero 27.8S -64.3 central-cordoba-sde;
La-Plata 34.9S -57.9 estudiantes gimnasia-de-la-plata; Mendoza 32.9S -68.8 godoy-cruz independiente-rivadavia; Rosario 32.9S -60.7 newell-s-old-boys rosario-central; San-Juan 31.5S -68.5 san-martin-de-san-juan;
Junin 34.6S -60.9 sarmiento-de-junin; Santa-Fe 31.6S -60.7 union-de-santa-fe""",
"jp": """Niigata 37.9 139.1 albirex-niigata; Fukuoka 33.6 130.4 avispa-fukuoka; Osaka 34.7 135.5 cerezo-osaka gamba-osaka vissel-kobe; Okayama 34.7 133.9 fagiano-okayama;
Tokyo 35.7 139.7 fc-machida-zelvia fc-tokyo kawasaki-frontale tokyo-verdy urawa-red-diamonds yokohama-f-marinos yokohama-fc shonan-bellmare; Kashima 36.0 140.6 kashima-antlers kashiwa-reysol; Kyoto 35.0 135.8 kyoto-sanga-fc;
Nagoya 35.2 136.9 nagoya-grampus; Hiroshima 34.4 132.5 sanfrecce-hiroshima; Shizuoka 35.0 138.4 shimizu-s-pulse""",
"co": """Medellin 6.2 -75.6 aguilas-doradas atletico-nacional envigado-fc independiente-medellin; Valledupar 10.5 -73.3 alianza-fc; Cali 3.4 -76.5 america-de-cali deportivo-cali; Bucaramanga 7.1 -73.1 atletico-bucaramanga;
Barranquilla 11.0 -74.8 atletico-junior; Tunja 5.5 -73.4 boyaca-chico; Ibague 4.4 -75.2 deportes-tolima; Pasto 1.2 -77.3 deportivo-pasto; Pereira 4.8 -75.7 deportivo-pereira; Bogota 4.6 -74.1 fortaleza-fc la-equidad millonarios santa-fe;
Villavicencio 4.1 -73.6 llaneros-fc; Manizales 5.1 -75.5 once-caldas; Santa-Marta 11.2 -74.2 union-magdalena""",
"cn": """Beijing 39.9 116.4 beijing-guoan; Changchun 43.9 125.3 changchun-yatai; Chengdu 30.6 104.1 chengdu-rongcheng; Dalian 38.9 121.6 dalian-yingbo; Zhengzhou 34.7 113.6 henan-fc; Meizhou 24.3 116.1 meizhou-hakka;
Qingdao 36.1 120.4 qingdao-hainiu qingdao-west-coast; Jinan 36.7 117.0 shandong-taishan; Shanghai 31.2 121.5 shanghai-port-fc shanghai-shenhua; Shenzhen 22.5 114.1 shenzhen-peng-city; Tianjin 39.1 117.2 tianjin-jinmen-tiger;
Wuhan 30.6 114.3 wuhan-three-towns; Yuxi 24.4 102.5 yunnan-yukun; Hangzhou 30.3 120.2 zhejiang-professional""",
"mx": """Guadalajara 20.7 -103.3 atlas-guadalajara deportivo-guadalajara; San-Luis 22.2 -101.0 atletico-san-luis; Mexico-City 19.4 -99.1 cf-america cruz-azul pumas-unam; Monterrey 25.7 -100.3 cf-monterrey uanl-tigres;
Pachuca 20.1 -98.8 cf-pachuca; Leon 21.1 -101.7 club-leon; Aguascalientes 21.9 -102.3 club-necaxa; Tijuana 32.5 -117.0 club-tijuana; Toluca 19.3 -99.7 deportivo-toluca; Juarez 31.7 -106.5 fc-juarez;
Queretaro 20.6 -100.4 gallos-blancos; Mazatlan 23.2 -106.4 mazatlan-fc; Puebla 19.0 -98.2 puebla-fc; Torreon 25.5 -103.4 santos-laguna""",
"ma": """Casablanca 33.6 -7.6 chabab-mohammedia js-soualem raja-casablanca wydad-ac; Fes 34.0 -5.0 maghrib-de-fes cod-meknes; El-Jadida 32.9 -8.4 cr-khemis-zemamra difaa-d-el-jadida; Rabat 34.0 -6.8 far-de-rabat fus-de-rabat union-de-touarga;
Agadir 30.4 -9.6 hassania-us-agadir; Tangier 35.8 -5.8 ittihad-tanger moghreb-de-tetouan; Safi 32.3 -9.2 olympique-de-safi; Berkane 34.9 -2.3 rs-berkane""",
"dz": """Chlef 36.2 1.3 aso-chlef; Algiers 36.8 3.1 cr-belouizdad mc-alger paradou-ac usm-alger; Constantine 36.4 6.6 cs-constantine; Oran 35.7 -0.6 es-mostaganem mc-oran; Setif 36.2 5.4 es-setif nc-magra; Tizi-Ouzou 36.7 4.0 js-kabylie olympique-akbou;
Bechar 31.6 -2.2 js-saoura; El-Bayadh 33.7 1.0 mc-el-bayadh; Biskra 34.9 5.7 us-biskra; Khenchela 35.4 7.1 usm-khenchela""",
"eg": """Cairo 30.0 31.2 al-ahly-sc ceramica-cleopatra enppi future-fc national-bank-sc petrojet-fc pyramids-fc tala-ea-el-gaish-sc zamalek zed-fc; Port-Said 31.3 32.3 al-masry-club; El-Gouna 27.4 33.7 el-gouna; Mahalla 31.0 31.2 ghazl-al-mehalla;
Alexandria 31.2 29.9 haras-el-hodood ittihad-el-iskandary pharco-fc smouha-sporting-club; Ismailia 30.6 32.3 ismaily""",
}
FICTION = "London Leeds Liverpool Munich Madrid Milan Paris Amsterdam Glasgow Vienna Lisbon Istanbul".split()

NATIONS = """Albania 41.3 19.8;Algeria 36.8 3.1;Angola 8.8S 13.2;Argentina 34.6S -58.4;Armenia 40.2 44.5;Australia 33.8S 151.1;Austria 48.2 16.4;Azerbaijan 40.4 49.9;Bahrain 26.2 50.5;Belarus 53.9 27.6;Belgium 50.9 4.4;Benin 6.4 2.4;
Bolivia 16.5S -68.1;Bosnia and Herzegovina 43.9 18.4;Brazil 22.9S -43.2;Bulgaria 42.7 23.3;Burkina Faso 12.4 -1.5;Cameroon 3.9 11.5;Canada 43.6 -79.4;Cape Verde 14.9 -23.5;Chile 33.5S -70.6;China 39.9 116.4;Colombia 4.6 -74.1;Comoros 11.7S 43.3;
Congo 4.3S 15.3;Costa Rica 9.9 -84.1;Croatia 45.8 16.0;Curaçao 12.1 -68.9;Cyprus 35.1 33.4;Czech Republic 50.1 14.4;Côte d'Ivoire 5.3 -4.0;DR Congo 4.3S 15.3;Denmark 55.7 12.6;Dominican Republic 18.5 -69.9;Ecuador 0.2S -78.5;Egypt 30.0 31.2;
El Salvador 13.7 -89.2;England 51.5 -0.1;Estonia 59.4 24.8;Finland 60.2 24.9;France 48.9 2.3;Gabon 0.4 9.5;Gambia 13.5 -16.6;Georgia 41.7 44.8;Germany 52.5 13.4;Ghana 5.6 -0.2;Greece 38.0 23.7;Guatemala 14.6 -90.5;Guinea 9.6 -13.6;
Guinea-Bissau 11.9 -15.6;Haiti 18.5 -72.3;Honduras 14.1 -87.2;Hungary 47.5 19.0;Iceland 64.1 -21.9;India 28.6 77.2;Indonesia 6.2S 106.8;Iran 35.7 51.4;Iraq 33.3 44.4;Ireland 53.3 -6.3;Israel 31.8 35.2;Italy 41.9 12.5;Jamaica 18.0 -76.8;
Japan 35.7 139.7;Jordan 31.9 35.9;Kenya 1.3S 36.8;Kosovo 42.7 21.2;Kuwait 29.4 48.0;Latvia 56.9 24.1;Libya 32.9 13.2;Lithuania 54.7 25.3;Luxembourg 49.6 6.1;Mali 12.6 -8.0;Malta 35.9 14.5;Mauritania 18.1 -15.9;Mexico 19.4 -99.1;
Montenegro 42.4 19.3;Morocco 33.6 -7.6;Mozambique 25.9S 32.6;Netherlands 52.3 4.9;New Zealand 41.3S 174.8;Nigeria 9.1 7.4;North Macedonia 42.0 21.4;Northern Ireland 54.6 -5.9;Norway 59.9 10.8;Oman 23.6 58.4;Panama 9.0 -79.5;Paraguay 25.3S -57.6;
Peru 12.0S -77.0;Poland 52.2 21.0;Portugal 38.7 -9.1;Qatar 25.4 51.5;Romania 44.4 26.1;Russia 55.8 37.6;Saudi Arabia 24.7 46.7;Scotland 55.9 -4.3;Senegal 14.7 -17.2;Serbia 44.8 20.5;Sierra Leone 8.5 -13.2;Slovakia 48.1 17.1;Slovenia 46.1 14.5;
South Africa 26.2S 28.0;South Korea 37.6 126.9;Spain 40.4 -3.7;Suriname 5.9 -55.2;Sweden 59.4 18.0;Switzerland 47.0 7.5;Syria 33.5 36.3;Thailand 13.8 100.5;Togo 6.1 1.2;Trinidad and Tobago 10.7 -61.5;Tunisia 36.8 10.2;Turkey 41.0 29.0;USA 40.8 -74.1;
Uganda 0.3 32.6;Ukraine 50.4 30.5;United Arab Emirates 24.5 54.4;Uruguay 34.9S -56.2;Uzbekistan 41.3 69.2;Venezuela 10.5 -66.9;Vietnam 21.0 105.8;Wales 51.5 -3.2;Zambia 15.4S 28.3;Zimbabwe 17.8S 31.0"""


# The values are means over cells of about 50 kilometres. Towns much higher or lower than
# their cell are corrected by 6.5 degrees for every kilometre. Metres above the sea.
HEIGHT = {"Bogota": 2600, "Tunja": 2800, "Pasto": 2530, "Manizales": 2150, "Medellin": 1500, "Pereira": 1410, "Bucaramanga": 960, "Ibague": 1285, "Cali": 1000, "Mexico-City": 2240,
          "Toluca": 2660, "Pachuca": 2400, "Puebla": 2140, "Queretaro": 1820, "Guadalajara": 1570, "Leon": 1810, "Innsbruck": 575, "Altach": 410, "Salzburg": 425, "Graz": 350, "Wolfsberg": 460,
          "Kapfenberg": 500, "Kayseri": 1050, "Rize": 10, "Trabzon": 10, "Alanya": 10, "Antalya": 40, "Santander": 15, "Bilbao": 20, "San-Sebastian": 10, "Turin": 240, "Udine": 110, "Monaco": 20,
          "Mendoza": 760, "Tucuman": 430, "San-Juan": 640, "Munich": 520, "Augsburg": 490, "Funchal": 50, "Yuxi": 1640, "*Colombia": 2600, "*Mexico": 2240, "*Ecuador": 2800, "*Bolivia": 3600,
          "*Norway": 90, "*Switzerland": 550, "*Bosnia and Herzegovina": 540, "*Bulgaria": 570, "*Kosovo": 650, "*Armenia": 1000, "*Iran": 1250, "*Georgia": 450, "*Peru": 150, "*Chile": 570,
          "*Kenya": 1700, "*Guatemala": 1500, "*Costa Rica": 1150, "*Honduras": 1000, "*Slovenia": 300, "*Montenegro": 50, "*Lebanon": 50}


def number(text):
    return -float(text[:-1]) if text.endswith("S") else float(text)


def read_places():
    towns, clubs = {}, {}
    for league, text in CLUBS.items():
        for row in text.replace("\n", " ").split(";"):
            name, lat, lon, *who = row.split()
            towns.setdefault(name, (number(lat), number(lon)))
            for slug in who:
                clubs[league+"."+slug] = name
    for i in range(36):
        clubs["fiction.%d.%d" % (i//12, i % 12)] = FICTION[i % 12]
    for row in NATIONS.replace("\n", " ").split(";"):
        parts = row.strip().rsplit(" ", 2)
        towns["*"+parts[0]] = (number(parts[1]), number(parts[2]))
    return towns, clubs


def fetch(where, cache):
    file = cache/("%.1f_%.1f.json" % where)
    if not file.exists():
        for attempt in range(5):
            try:
                with urllib.request.urlopen(URL % (where[1], where[0]), timeout=60) as answer:
                    data = answer.read()
                json.loads(data)["properties"]["parameter"]["SNODP"]
                file.write_bytes(data)
                break
            except Exception as problem:
                print("again", where, problem)
                time.sleep(3*(attempt+1))
    data = json.loads(file.read_text())
    return data["properties"]["parameter"], data["geometry"]["coordinates"][2]


def months(answer, height=None):
    data, cell = answer
    shift = 0 if height is None else (cell-height)*.0065
    rows = []
    for month in range(1, 13):
        days = [d for d in data["T2M"] if int(d[4:6]) == month and all(data[k][d] > -900 for k in ("T2M", "PRECTOTCORR", "WS10M", "T2MDEW"))]
        heat = [data["T2M"][d]+shift for d in days]
        rain = [data["PRECTOTCORR"][d] for d in days]
        wind = [data["WS10M"][d] for d in days]
        share = lambda test: round(100*sum(1 for n, d in enumerate(days) if test(n, d))/len(days))
        wet = [r for r in rain if r >= 1]
        cloud = [data["CLOUD_AMT"][d] for d in days if data["CLOUD_AMT"][d] > -900]
        rows.append([round(10*statistics.mean(heat)), round(10*statistics.pstdev(heat)), share(lambda n, d: rain[n] >= 1),
                     round(100*sum(r >= 10 for r in wet)/max(1, len(wet))), round(10*statistics.mean(wind)), share(lambda n, d: wind[n] >= 7),
                     share(lambda n, d: data["T2M"][d]-data["T2MDEW"][d] < 1.2 and heat[n] > -3 and wind[n] < 2.6 and rain[n] < 2), round(statistics.mean(cloud)) if cloud else 50,
                     share(lambda n, d: heat[n] <= .8 and rain[n] >= 1), share(lambda n, d: data["SNODP"][d] >= 2 and heat[n] < 2.5)])
    return rows


def main():
    cache = pathlib.Path(sys.argv[1])
    cache.mkdir(parents=True, exist_ok=True)
    towns, clubs = read_places()
    known = json.loads((ROOT/"data/world.json").read_text())["clubs"]
    wrong = [k for k in clubs if not k.startswith("fiction") and k not in known]
    assert not wrong, wrong
    with ThreadPoolExecutor(6) as pool:
        climates = dict(zip(towns, pool.map(lambda n: months(fetch(towns[n], cache), HEIGHT.get(n)), towns)))
    places = {n: {"at": list(towns[n]), "m": climates[n]} for n in towns}
    # Clubs are kept by town, so that a town is written once.
    for club, town in clubs.items():
        places[town].setdefault("clubs", []).append(club)
    out = {"source": "NASA POWER, daily 2014 to 2023", "places": places}
    (ROOT/"data/climate.json").write_text(json.dumps(out, ensure_ascii=False, separators=(",", ":"))+"\n")
    print(len(towns), "places,", len(clubs), "clubs,", (ROOT/"data/climate.json").stat().st_size, "bytes")


if __name__ == "__main__":
    main()
