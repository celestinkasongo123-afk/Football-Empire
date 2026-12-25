"""Builds data/awards.json: real football awards, how they are decided and who won them.

usage: import_awards.py <folder with saved RSSSF pages, tags removed> 

The long lists come from the RSSSF archive (rsssf.org, free to copy with
acknowledgement of the authors). LATER holds winners of newer awards and of the
last seasons, looked up in reports in December 2026. See DATA_SOURCES.md.
"""
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "data", "awards.json")

# ---- reading the archive ----


def page(folder, name):
    raw = open(os.path.join(folder, name + ".txt"), "rb").read()
    html = os.path.join(folder, "miscellaneous_" + name + ".html")
    if os.path.exists(html):
        import html as h
        data = open(html, "rb").read()
        for code in (("utf-16",) if data[:2] in (b"\xff\xfe", b"\xfe\xff") else ("utf-8", "cp1252", "latin1")):
            try:
                text = data.decode(code)
                break
            except UnicodeDecodeError:
                continue
        return h.unescape(re.sub(r"<[^>]+>", "", text)).replace("\u0133", "ij").replace("\r", "").split("\n")
    return raw.decode("utf-8", "replace").split("\n")


def nice(name):
    """RSSSF writes the name somebody is known by in capitals."""
    name = re.sub(r"\[[^\]]*\]|\([^)]*\)|\"", "", name).strip(" ,´")
    words = []
    for w in name.split():
        if w.isupper() and len(w) > 1:
            w = "-".join(p[:1] + p[1:].lower() for p in w.split("-"))
            w = re.sub(r"^(Mc|D'|O'|N'|L')(\w)", lambda m: m.group(1) + m.group(2).upper(), w)
        words.append(w)
    return " ".join(words)


SHORT = {"VAN": "van", "DE": "de", "DER": "der", "TER": "ter", "DOS": "dos", "DEL": "del"}
KNOWN = {"Eduardo Gonçalvez de Andrade Tostão": "Tostão", "Edson Arantes do Nascimento Pelé": "Pelé", "Arthur Antunes Coimbra Zico": "Zico", "Artur Antunes Coimbra Zico": "Zico", "I. Santos Leite Ricardo Kaka": "Kaká",
    "Ronaldo Luis Nazario de Lima": "Ronaldo", "Rúben Dias dos Santos": "Rúben Dias", "Gabriel Barbosa Almeida": "Gabriel Barbosa", "Marinho Sérgio Santos Costa": "Marinho", "Pedro Guilherme Abreu": "Pedro", "Luiz Henrique André Rosa da Silva": "Luiz Henrique",
    "Son Heung-Min": "Son Heung-min", "Antonio Carlos Cerezo Toninho Cerezo": "Toninho Cerezo", "Paul Okon Engstler": "Paul Okon", "Jorginho": "Jorginho", "Dunga": "Dunga", "Alex": "Alex", "Emerson": "Emerson", "Araujo": "Araújo", "Matias Ezequiel Suárez": "Matías Suárez",
    "Gonzalo Nicolás Martínez": "Gonzalo Martínez", "Lionel Andrés Messi": "Lionel Messi", "Diego Armando Maradona": "Diego Maradona", "Carlos Alberto Tévez": "Carlos Tévez",
    "Abedi Ayew Pelé": "Abedi Pelé", "Lautaro Martinez": "Lautaro Martínez", "Simao Sabrosa": "Simão Sabrosa", "Luis Suarez": "Luis Suárez", "N'Golo Kante": "N'Golo Kanté", "Christopher Alan Nkunku": "Christopher Nkunku", "Franz Anton Beckenbauer": "Franz Beckenbauer",
    "Josef Dieter Maier": "Sepp Maier", "Lothar Herbert Matthäus": "Lothar Matthäus", "Gerhard Müller": "Gerd Müller", "Günter Theodor Netzer": "Günter Netzer", "Harald Anton Schumacher": "Harald Schumacher", "Hans-Hubert Vogts": "Berti Vogts", "Oliver Rolf Kahn": "Oliver Kahn",
    "José Gama Oliveira Bebeto": "Bebeto", "Orkun Kokcu": "Orkun Kökçü", "Dusan Tadic": "Dušan Tadić", "Mateja Kezman": "Mateja Kežman", "Pavel Nedved": "Pavel Nedvěd", "Zlatan Ibrahimovic": "Zlatan Ibrahimović", "Luka Modric": "Luka Modrić", "Kylian Mbappe": "Kylian Mbappé",
    "Thiago Neves Augusto": "Thiago Neves", "Lucas Pezzini Leiva": "Lucas Leiva", "Ciro Immobile": "Ciro Immobile", "Carlos Tevez": "Carlos Tévez", "Kim Joo-Sung": "Kim Joo-sung", "Abdelkarim Hassan": "Abdelkarim Hassan", "Akram Hassan Afif": "Akram Afif", "Maximilian Morlock": "Max Morlock",
    "Tulio Marcus Tanaka": "Marcus Tulio Tanaka", "Aílton Gonçalves da Silva": "Aílton", "Grafite Edinaldo Batista Libânio": "Grafite", "Mario Gómez García": "Mario Gómez", "Raphael van der Vaart": "Rafael van der Vaart", "Paulo Manuel Carvalho Sousa": "Paulo Sousa", "Carlos Roberto Gallo": "Gallo", "Joao Paulo Dias": "Paulinho", "Alfredo Di STÉFANO": "Alfredo Di Stéfano", "Flórián Albert": "Flórián Albert"}
ALIAS = {"DI STÉFANO": "Alfredo Di Stéfano", "Di Stéfano": "Alfredo Di Stéfano", "McDERMOTT": "Terry McDermott", "McLINTOCK": "Frank McLintock", "Luan Guilherme": "Luan", "Ronaldinho de Assis": "Ronaldinho", "Neymar da Silva": "Neymar", "Leite Kaká": "Kaká", "Alex Mineiro": "Alex Mineiro", "Surcin Marcelinho": "Marcelinho Carioca", "Edílson da Silva": "Edílson", "Edmundo Alves": "Edmundo",
    "Djalminha": "Djalminha", "Giovanni Silva": "Giovanni", "dos Santos Amoroso": "Amoroso", "César Sampaio": "César Sampaio", "Gama Júnior": "Júnior", "Barreto da Rocha": "Ricardo Rocha", "Taffarel": "Cláudio Taffarel", "Renato Gaúcho": "Renato Gaúcho", "Oliveira Filho Careca": "Careca", "Souza Robinho": "Robinho",
    "Alexsandro de Souza": "Alex", "Romário de Souza": "Romário", "Paulo Isidoro": "Paulo Isidoro", "Roberto Falcão": "Falcão", "Waldir Peres": "Waldir Peres", "Morais Cafú": "Cafu", "Raí Souza": "Raí", "Marcelo Salas": "Marcelo Salas", "Félix Chilavert": "José Luis Chilavert", "Enzo Francescoli": "Enzo Francescoli",
    "Navarro Montoya": "Carlos Navarro Montoya", "Medina Bello": "Ramón Medina Bello", "Alfaro Moreno": "Carlos Alfaro Moreno", "Walter Paz": "Rubén Paz", "Passarella": "Daniel Passarella", "Scotta": "Héctor Scotta", "Alejandro Milito": "Gabriel Milito", "Pedro Saviola": "Javier Saviola", "Omar Batistuta": "Gabriel Batistuta",
    "Alberto Islas": "Luis Islas", "Alfredo Ruggeri": "Oscar Ruggeri", "Javier Goycochea": "Sergio Goycochea", "Ariel Fabbri": "Néstor Fabbri", "José Márcico": "Alberto Márcico", "Enrique Bochini": "Ricardo Bochini", "Orlando Gatti": "Hugo Gatti", "Alberto Kempes": "Mario Kempes", "Matildo Fillol": "Ubaldo Fillol",
    "Ángel Brindisi": "Miguel Ángel Brindisi", "Hugo Bargas": "Ángel Bargas", "Omar Pastoriza": "José Pastoriza", "Casimiro Yazalde": "Héctor Yazalde", "Saturnino Cardozo": "José Cardozo"}
CLUBS = {"VfL 1900 Borussia Mönchengladbach": "Borussia Mönchengladbach", "C Brugge KV": "Club Brugge", "R Antwerp FC": "Royal Antwerp", "BV 09 Borussia Dortmund": "Borussia Dortmund", "RasenBallsport Leipzig": "RB Leipzig", "TSV Bayer 04 Leverkusen": "Bayer Leverkusen", "SL Benfica": "Benfica", "São Paulo F.C.": "São Paulo", "Grêmio RS": "Grêmio",
    "Standard Club Liège": "Standard Liège", "Standard de Liège": "Standard Liège", "RSC Anderlecht": "Anderlecht", "KAA Gent": "Gent", "RC Genk": "Genk", "Internazionale": "Inter", "Internacional RS": "Internacional"}


def tidy(name):
    for a, b in SHORT.items():
        name = re.sub(r"(?<= )" + a + r"(?= )", b, name)
    name = nice(name)
    for part, short in ALIAS.items():
        if part in name:
            return short
    return KNOWN.get(name, name)


def grab(lines, start, stop, pattern):
    """Rows between two headings. The pattern names year, player and club."""
    out, on = [], start is None
    for line in lines:
        if not on:
            on = re.search(start, line) is not None
            continue
        if stop and re.search(stop, line):
            break
        m = re.match(pattern, line.strip())
        if m and "not awarded" not in line and "No award" not in line:
            g = m.groupdict()
            row = [g["y"].replace("/", "–").strip(), tidy(g["p"])]
            if not row[1]:
                continue
            club = re.sub(r"\s*[\[(].*$", "", (g.get("c") or "").strip()).split("/")[0].strip(" ´")
            if club:
                row.append(CLUBS.get(club, club))
            if row[1] and row not in out:
                out.append(row)
    return out


Y = r"(?P<y>\d{4}(?:[/-]\d{2,4})?)"


def archive(folder):
    p = lambda name: page(folder, name)
    sheet = {}
    sheet["fwa"] = grab(p("engpoy"), "List of Winners", "Note", Y + r"\s+(?P<p>[^(]+?)\s*\((?P<c>[^)]+)\)")
    sheet["be_shoe"] = grab(p("belgpoy"), "Golden boot", "Number of Wins", Y + r":\s+(?P<p>[^(]+?)\s*\((?P<c>[^)]+)\)")
    sheet["sfwa"] = [r for r in grab(p("scotpoy"), "List of Winners", "About", Y + r"\s+(?P<p>.+?)\s+\((?P<c>[^)(]+)\)$") if "squad" not in r[1]]
    sheet["aic"] = grab(p("italpoy"), r"^AIC Oscar del Calcio/Gran Gal. del Calcio\s*$|^These awards are given by Italian", "^Notes|About", Y + r"\s+(?P<p>.+?)\s+\((?P<c>[^)(]{4,})\)")
    sheet["pt_player"] = grab(p("portpoy"), "^LPFP", "Number of wins", Y + r"\s+(?P<p>[^(]+?)\s*\((?P<c>[^)]+)\)")
    sheet["golden_foot"] = [[r[0], r[1]] for r in grab(p("gfoot"), None, "About", Y + r"[\s–-]+(?P<p>[^(]+?)\s*\((?P<c>[^)]+)\)")]
    sheet["de_player"] = grab(p("duitpoy"), None, "Number of", Y + r"\s+(?P<p>.+?)\s{2,}(?P<c>\S.*)$")
    sheet["nl_player"] = grab(p("nedpoy"), "List of Winners", "Awards per", Y + r"\s+(?P<p>[^(]+?)\s*\((?P<c>[^)]+)\)")
    sheet["fr_player"] = grab(p("franpoy"), "List of Winners", "Number of|Coach|Trainer", Y + r"\s+(?P<p>.+?)\s{2,}(?P<c>\S.*)$")
    sheet["shoe"] = grab(p("gboot"), "List of Winners", "^Top 3|Number", Y + r"\s+(?P<p>.+?)\s{2,}(?P<c>\S.*?)\s*\([A-Z][\w ]+\)\s+\d+")
    sheet["es_player"] = grab(p("spanpoy"), "LPF Awards|LFP Awards|Liga de F", "Best Goalkeeper|Best Trainer|Best Defender|Best Coach", r"(?P<y>\d{4}-\d{2})\s+(?P<p>[^(]+?)\s*(?:\([^)]*\))?\s{2,}(?P<c>\S.*)$")
    sheet["samerica"] = grab(p("sam-poy"), "^By .El Pa.s", "^Top-3", Y + r"\s+(?P<p>[^(]+?)\s*\([^)]*\)\s+(?P<c>[^(]+)")
    sheet["br_ouro"] = grab(p("braz-poy"), "List of Winners", "About|Number", Y + r"\s+(?P<p>[^(]+?)\s*\((?P<c>[^)]+)\)")
    sheet["africa"] = grab(p("afr-poy"), "^CAF's African Player", "About|Number", Y + r"\s+(?P<p>.+?)\s{2,}\S.*?\s{2,}(?P<c>\S.*)$")
    sheet["asia"] = [[r[0], r[1]] for r in grab(p("as-poy"), "List of winners", "About|Number|Top", Y + r"\s+(?P<p>[^(]+?)\s*\((?P<c>[^)]+)\)") if int(r[0]) < 2020]
    sheet["jp_mvp"] = grab(p("jap-poy"), "^Footballer of the Year", "^Scoring", Y + r"\s+(?P<p>[^,]+?),\s*(?P<c>.+)$")
    sheet["at_player"] = grab(p("oostpoy"), "^The winners", "^[A-Z][a-z]+ (of|Best)|Goalkeeper|Coach", Y + r"\s+(?P<p>[^(]+?)\s*\((?P<c>[^)]+)\)")
    sheet["ballon"] = grab(p("europa-poy"), "^Keeper of the Year", "^Rankings", Y + r"\s+(?P<p>.+?)\s*\([^)]*\)\s+(?P<c>[^(]+)")
    # Mexico had two championships a year for a while: the first and the second half.
    sheet["mx_balon"] = []
    for line in p("mexpoy"):
        m = re.match(r"^(?:(?P<half>[A-Z][a-z]+)\.? )?(?P<y>\d{4})(?P<z>-\d{2})?\t+Best player\t+'?(?P<p>[^\t']+)'?\t+(?P<c>[^\t]+)", line)
        if m:
            half = {"Apertura": " II", "Invierno": " II"}.get(m["half"], " I") if m["half"] else ""
            sheet["mx_balon"].append([m["y"] + (m["z"] or "") + half, tidy(m["p"].strip()), m["c"].strip().split("/")[0]])
    sheet["olimpia"] = [[r[0], r[1]] for r in grab(p("arg-poy"), r"^b\)", r"^c\)", Y + r"\s+(?P<p>\S.*?\s{2,}\S.*?)\s{2,}(?P<c>ARG)")]
    for r in sheet["olimpia"]:
        r[1] = tidy(re.sub(r"\s+", " ", r[1]))
    return sheet


# ---- newer awards and the last seasons ----

LATER = {
    "ballon": "2009 Lionel Messi, 2010 Lionel Messi, 2011 Lionel Messi, 2012 Lionel Messi, 2013 Cristiano Ronaldo, 2014 Cristiano Ronaldo, 2015 Lionel Messi, 2016 Cristiano Ronaldo, 2017 Cristiano Ronaldo, 2018 Luka Modrić, 2019 Lionel Messi, 2021 Lionel Messi, 2022 Karim Benzema, 2023 Lionel Messi, 2024 Rodri, 2025 Ousmane Dembélé, 2026 Harry Kane",
    "kopa": "2018 Kylian Mbappé, 2019 Matthijs de Ligt, 2021 Pedri, 2022 Gavi, 2023 Jude Bellingham, 2024 Lamine Yamal, 2025 Lamine Yamal, 2026 Lamine Yamal",
    "yashin": "2019 Alisson, 2021 Gianluigi Donnarumma, 2022 Thibaut Courtois, 2023 Emiliano Martínez, 2024 Emiliano Martínez, 2025 Gianluigi Donnarumma, 2026 Unai Simón",
    "muller": "2021 Robert Lewandowski, 2022 Robert Lewandowski, 2023 Erling Haaland, 2024 Harry Kane, 2024 Kylian Mbappé, 2025 Viktor Gyökeres",
    "cruyff": "2024 Carlo Ancelotti, 2025 Luis Enrique, 2026 Luis de la Fuente",
    "best": "2016 Cristiano Ronaldo, 2017 Cristiano Ronaldo, 2018 Luka Modrić, 2019 Lionel Messi, 2020 Robert Lewandowski, 2021 Robert Lewandowski, 2022 Lionel Messi, 2023 Lionel Messi, 2024 Vinícius Júnior, 2025 Ousmane Dembélé",
    "best_keeper": "2017 Gianluigi Buffon, 2018 Thibaut Courtois, 2019 Alisson, 2020 Manuel Neuer, 2021 Édouard Mendy, 2022 Emiliano Martínez, 2023 Ederson, 2024 Emiliano Martínez, 2025 Gianluigi Donnarumma",
    "best_coach": "2016 Claudio Ranieri, 2017 Zinedine Zidane, 2018 Didier Deschamps, 2019 Jürgen Klopp, 2020 Jürgen Klopp, 2021 Thomas Tuchel, 2022 Lionel Scaloni, 2023 Pep Guardiola, 2024 Carlo Ancelotti, 2025 Luis Enrique",
    "puskas": "2009 Cristiano Ronaldo, 2010 Hamit Altıntop, 2011 Neymar, 2012 Miroslav Stoch, 2013 Zlatan Ibrahimović, 2014 James Rodríguez, 2015 Wendell Lira, 2016 Mohd Faiz Subri, 2017 Olivier Giroud, 2018 Mohamed Salah, 2019 Dániel Zsóri, 2020 Son Heung-min, 2021 Erik Lamela, 2022 Marcin Oleksy, 2023 Guilherme Madruga, 2024 Alejandro Garnacho, 2025 Santiago Montiel",
    "golden_boy": "2003 Rafael van der Vaart, 2004 Wayne Rooney, 2005 Lionel Messi, 2006 Cesc Fàbregas, 2007 Sergio Agüero, 2008 Anderson, 2009 Alexandre Pato, 2010 Mario Balotelli, 2011 Mario Götze, 2012 Isco, 2013 Paul Pogba, 2014 Raheem Sterling, 2015 Anthony Martial, 2016 Renato Sanches, 2017 Kylian Mbappé, 2018 Matthijs de Ligt, 2019 João Félix, 2020 Erling Haaland, 2021 Pedri, 2022 Gavi, 2023 Jude Bellingham, 2024 Lamine Yamal, 2025 Désiré Doué, 2026 Pau Cubarsí",
    "uefa_player": "2011 Lionel Messi, 2012 Andrés Iniesta, 2013 Franck Ribéry, 2014 Cristiano Ronaldo, 2015 Lionel Messi, 2016 Cristiano Ronaldo, 2017 Cristiano Ronaldo, 2018 Luka Modrić, 2019 Virgil van Dijk, 2020 Robert Lewandowski, 2021 Jorginho, 2022 Karim Benzema, 2023 Erling Haaland",
    "ucl_player": "2021–22 Karim Benzema, 2022–23 Rodri, 2023–24 Vinícius Júnior, 2024–25 Ousmane Dembélé, 2025–26 Khvicha Kvaratskhelia",
    "ucl_young": "2021–22 Vinícius Júnior, 2022–23 Khvicha Kvaratskhelia, 2023–24 Jude Bellingham, 2024–25 Désiré Doué, 2025–26 Arda Güler",
    "samerica": "2025 Giorgian de Arrascaeta",
    "sfwa": "2026 Claudio Braga",
    "pfas": "2025 Daizen Maeda, 2026 Claudio Braga",
    "africa": "2025 Achraf Hakimi",
    "asia": "2022 Salem Al-Dawsari, 2023 Akram Afif, 2025 Salem Al-Dawsari",
    "asia_abroad": "2025 Lee Kang-in",
    "shoe": "2025–26 Harry Kane",
    "en_boot": "2015–16 Harry Kane, 2016–17 Harry Kane, 2017–18 Mohamed Salah, 2018–19 Pierre-Emerick Aubameyang, 2018–19 Sadio Mané, 2018–19 Mohamed Salah, 2019–20 Jamie Vardy, 2020–21 Harry Kane, 2021–22 Mohamed Salah, 2021–22 Son Heung-min, 2022–23 Erling Haaland, 2023–24 Erling Haaland, 2024–25 Mohamed Salah, 2025–26 Erling Haaland",
    "en_glove": "2015–16 Petr Čech, 2016–17 Thibaut Courtois, 2017–18 David de Gea, 2018–19 Alisson, 2019–20 Ederson, 2020–21 Ederson, 2021–22 Alisson, 2021–22 Ederson, 2022–23 David de Gea, 2023–24 David Raya, 2024–25 David Raya, 2024–25 Matz Sels, 2025–26 David Raya",
    "en_maker": "2017–18 Kevin De Bruyne, 2018–19 Eden Hazard, 2019–20 Kevin De Bruyne, 2020–21 Harry Kane, 2021–22 Mohamed Salah, 2022–23 Kevin De Bruyne, 2023–24 Ollie Watkins, 2024–25 Mohamed Salah, 2025–26 Bruno Fernandes",
    "en_player": "2015–16 Jamie Vardy, 2016–17 N'Golo Kanté, 2017–18 Mohamed Salah, 2018–19 Virgil van Dijk, 2019–20 Kevin De Bruyne, 2020–21 Rúben Dias, 2021–22 Kevin De Bruyne, 2022–23 Erling Haaland, 2023–24 Phil Foden, 2024–25 Mohamed Salah, 2025–26 Bruno Fernandes",
    "en_young": "2019–20 Trent Alexander-Arnold, 2020–21 Phil Foden, 2021–22 Phil Foden, 2022–23 Erling Haaland, 2023–24 Cole Palmer, 2024–25 Ryan Gravenberch, 2025–26 Nico O'Reilly",
    "pfa": "2010 Wayne Rooney, 2011 Gareth Bale, 2012 Robin van Persie, 2013 Gareth Bale, 2014 Luis Suárez, 2015 Eden Hazard, 2016 Riyad Mahrez, 2017 N'Golo Kanté, 2018 Mohamed Salah, 2019 Virgil van Dijk, 2020 Kevin De Bruyne, 2021 Kevin De Bruyne, 2022 Mohamed Salah, 2023 Erling Haaland, 2024 Phil Foden, 2025 Mohamed Salah, 2026 Bruno Fernandes",
    "pfa_young": "2010 James Milner, 2011 Jack Wilshere, 2012 Kyle Walker, 2013 Gareth Bale, 2014 Eden Hazard, 2015 Harry Kane, 2016 Dele Alli, 2017 Dele Alli, 2018 Leroy Sané, 2019 Raheem Sterling, 2020 Trent Alexander-Arnold, 2021 Phil Foden, 2022 Phil Foden, 2023 Bukayo Saka, 2024 Cole Palmer, 2025 Morgan Rogers, 2026 Nico O'Reilly",
    "fwa": "2026 Bruno Fernandes",
    "pichichi": "2009–10 Lionel Messi, 2010–11 Cristiano Ronaldo, 2011–12 Lionel Messi, 2012–13 Lionel Messi, 2013–14 Cristiano Ronaldo, 2014–15 Cristiano Ronaldo, 2015–16 Luis Suárez, 2016–17 Lionel Messi, 2017–18 Lionel Messi, 2018–19 Lionel Messi, 2019–20 Lionel Messi, 2020–21 Lionel Messi, 2021–22 Karim Benzema, 2022–23 Robert Lewandowski, 2023–24 Artem Dovbyk, 2024–25 Kylian Mbappé, 2025–26 Kylian Mbappé",
    "zamora": "2015–16 Jan Oblak, 2016–17 Jan Oblak, 2017–18 Jan Oblak, 2018–19 Jan Oblak, 2019–20 Thibaut Courtois, 2020–21 Jan Oblak, 2021–22 Yassine Bounou, 2022–23 Marc-André ter Stegen, 2023–24 Unai Simón, 2025–26 Joan García",
    "zarra": "2015–16 Aritz Aduriz, 2016–17 Iago Aspas, 2017–18 Iago Aspas, 2018–19 Iago Aspas, 2025–26 Ferran Torres, 2025–26 Lamine Yamal",
    "kanone": "2015–16 Robert Lewandowski, 2016–17 Pierre-Emerick Aubameyang, 2017–18 Robert Lewandowski, 2018–19 Robert Lewandowski, 2019–20 Robert Lewandowski, 2020–21 Robert Lewandowski, 2021–22 Robert Lewandowski, 2022–23 Niclas Füllkrug, 2022–23 Christopher Nkunku, 2023–24 Harry Kane, 2024–25 Harry Kane, 2025–26 Harry Kane",
    "de_season": "2024–25 Harry Kane, 2025–26 Michael Olise",
    "de_player": "2026 Harry Kane",
    "capo": "2015–16 Gonzalo Higuaín, 2016–17 Edin Džeko, 2017–18 Mauro Icardi, 2017–18 Ciro Immobile, 2018–19 Fabio Quagliarella, 2019–20 Ciro Immobile, 2020–21 Cristiano Ronaldo, 2021–22 Ciro Immobile, 2022–23 Victor Osimhen, 2023–24 Lautaro Martínez, 2024–25 Mateo Retegui, 2025–26 Lautaro Martínez",
    "it_mvp": "2018–19 Cristiano Ronaldo, 2019–20 Paulo Dybala, 2020–21 Romelu Lukaku, 2021–22 Rafael Leão, 2022–23 Khvicha Kvaratskhelia, 2023–24 Lautaro Martínez, 2024–25 Scott McTominay, 2025–26 Federico Dimarco",
    "aic": "2025–26 Federico Dimarco",
    "unfp": "2012–13 Zlatan Ibrahimović, 2013–14 Zlatan Ibrahimović, 2014–15 Alexandre Lacazette, 2015–16 Zlatan Ibrahimović, 2016–17 Edinson Cavani, 2017–18 Neymar, 2018–19 Kylian Mbappé, 2020–21 Kylian Mbappé, 2021–22 Kylian Mbappé, 2022–23 Kylian Mbappé, 2023–24 Kylian Mbappé, 2024–25 Ousmane Dembélé, 2025–26 Ousmane Dembélé",
    "unfp_young": "2024–25 Désiré Doué, 2025–26 Désiré Doué",
    "unfp_coach": "2025–26 Pierre Sage",
    "foe": "2020 Victor Osimhen, 2021 Gaël Kakuta, 2022 Seko Fofana, 2023 Chancel Mbemba, 2024 Pierre-Emerick Aubameyang, 2025 Achraf Hakimi, 2026 Mamadou Sangaré",
    "nl_player": "2025–26 Ismael Saibari",
    "nl_talent": "2025–26 Mika Godts",
    "jp_mvp": "2007 Robson Ponte, 2008 Marquinhos, 2009 Mitsuo Ogasawara, 2010 Seigo Narazaki, 2011 Leandro Domingues, 2012 Hisato Sato, 2013 Shunsuke Nakamura, 2014 Yasuhito Endo, 2015 Toshihiro Aoyama, 2016 Kengo Nakamura, 2017 Yu Kobayashi, 2018 Akihiro Ienaga, 2019 Teruhito Nakagawa, 2020 Michael Olunga, 2021 Leandro Damião, 2022 Tomoki Iwata, 2023 Yuya Osako, 2024 Yoshinori Muto, 2025 Tomoki Hayakawa",
    "jp_scorer": "2025 Léo Ceará",
    "jp_young": "2025 Ryunosuke Sato",
}

# ---- the catalogue ----
# id, name, given by, where, rule, trophy, sentence. Options follow as keywords.
A = []


def add(key, name, by, where, rule, trophy, text, **more):
    A.append(dict(id=key, name=name, by=by, where=where, rule=rule, trophy=trophy, text=text, **more))


W = "world"
add("ballon", "Ballon d'Or", "France Football and UEFA", W, "best", "ball", "The best player of the season in the eyes of a hundred journalists. Thirty names are read out, one takes the golden ball home.", show="ballon", nominees=30)
add("kopa", "Kopa Trophy", "France Football", W, "young", "young", "The best player under 21, chosen by former winners of the Ballon d'Or.", show="ballon", age=20, nominees=10)
add("yashin", "Yashin Trophy", "France Football", W, "keeper", "glove", "The best goalkeeper of the season, named after Lev Yashin, the only goalkeeper with a Ballon d'Or.", show="ballon", nominees=10)
add("muller", "Gerd Müller Trophy", "France Football", W, "scorer", "striker", "Most goals for club and country in one season.", show="ballon", nominees=5)
add("cruyff", "Johan Cruyff Trophy", "France Football", W, "coach", "coach", "The best coach of the season.", show="ballon", nominees=5)
add("club", "Club of the Year", "France Football", W, "club", "shield", "The club with the best season.", show="ballon", nominees=5)
add("best", "The Best FIFA Men's Player", "FIFA", W, "best", "orb", "National coaches, captains, journalists and supporters each have a quarter of the votes.", show="best", nominees=11, votes="world")
add("best_keeper", "The Best FIFA Men's Goalkeeper", "FIFA", W, "keeper", "orb", "The best goalkeeper in the world, with the same four groups of voters.", show="best", nominees=5, votes="world")
add("best_coach", "The Best FIFA Men's Coach", "FIFA", W, "coach", "orb", "The best coach of a club in the world.", show="best", nominees=5, votes="world")
add("puskas", "FIFA Puskás Award", "FIFA", W, "goal", "goal", "The most beautiful goal of the year, wherever it was scored.", show="best", nominees=3)
add("eleven", "FIFA Men's World 11", "FIFA", W, "eleven", "plate", "Eleven players of the year, one for each position.", show="best")
add("shoe", "European Golden Shoe", "European Sports Media", "Europe", "shoe", "boot", "Goals in a European league, times two in the five strongest, times one and a half in the next.", nominees=5)
add("golden_boy", "Golden Boy", "Tuttosport", "Europe", "young", "boy", "The best player under 21 in Europe. Nobody can win it twice.", age=20, once=True, nominees=5)
add("golden_foot", "Golden Foot", "World Champions Club, Monaco", W, "veteran", "foot", "For a great career, from the age of 28 on and only once. The winner leaves a footprint on the promenade of Monaco.", age=28, once=True, nominees=5)
add("uefa_player", "UEFA Men's Player of the Year", "UEFA", "Europe", "best", "figure", "The best player at a club in Europe. Coaches and journalists vote. In reality it was last given in 2023, here it lives on.", show="uefa", nominees=3, votes="coaches")
add("ucl_player", "Champions League Player of the Season", "UEFA", "Champions League", "cup", "star", "Chosen by the technical observers of UEFA.", show="uefa", nominees=5)
add("ucl_young", "Champions League Revelation of the Season", "UEFA", "Champions League", "cup_young", "star", "The discovery of the competition, not older than 21 when the season began.", show="uefa", age=21, nominees=5)
add("ucl_keeper", "Champions League Goalkeeper of the Season", "UEFA", "Champions League", "cup_keeper", "glove", "The best goalkeeper of the competition.", show="uefa", nominees=3)
add("ucl_scorer", "Champions League Top Scorer", "UEFA", "Champions League", "cup_goals", "boot", "Most goals in the competition.", show="uefa", nominees=5)
add("africa", "African Player of the Year", "CAF", "nations", "best", "africa", "The best player from an African country, wherever he plays.", confederation="Africa", nominees=5, votes="coaches")
add("asia", "AFC Player of the Year", "AFC", "nations", "best", "tower", "The best Asian at a club in Asia.", confederation="Asia", home=True, nominees=5)
add("asia_abroad", "AFC Asian International Player of the Year", "AFC", "nations", "best", "tower", "The best Asian at a club outside of Asia.", confederation="Asia", home=False, nominees=5)
add("samerica", "South American Footballer of the Year", "El País, Montevideo", "nations", "best", "crown", "The king of the Americas: a South American at a South American club.", confederation="South America", home=True, nominees=5, votes="press")
add("concacaf", "CONCACAF Player of the Year", "CONCACAF", "nations", "best", "tower", "The best player from North and Central America and the Caribbean.", confederation="North America", nominees=5)

E = "en.1"
add("en_player", "Premier League Player of the Season", "Premier League", E, "best", "crown", "Supporters, the captains of all clubs and a panel of experts vote.", votes="fans", show="league")
add("en_young", "Premier League Young Player of the Season", "Premier League", E, "young", "young", "For players who were 23 or younger when the season began.", age=23, show="league")
add("en_boot", "Premier League Golden Boot", "Premier League", E, "goals", "boot", "Most goals. Players with the same number share it.", show="league")
add("en_glove", "Premier League Golden Glove", "Premier League", E, "clean", "glove", "Most matches without conceding a goal.", show="league")
add("en_maker", "Premier League Playmaker of the Season", "Premier League", E, "assists", "maker", "Most assists.", show="league")
add("en_manager", "Premier League Manager of the Season", "Premier League", E, "coach", "coach", "Who made the most of a team.", show="league")
add("pfa", "PFA Players' Player of the Year", "Professional Footballers' Association", E, "best", "amphora", "The players of the league choose. For many the greatest honour, because it comes from opponents.", votes="players", show="league")
add("pfa_young", "PFA Young Player of the Year", "Professional Footballers' Association", E, "young", "amphora", "The players choose the best one who was not older than 21 when the season began.", age=21, votes="players", show="league")
add("pfa_team", "PFA Team of the Year", "Professional Footballers' Association", E, "eleven", "shirt", "Eleven of the season, voted by the players. Everyone gets a glass shirt with the number.", votes="players", show="league")
add("fwa", "FWA Footballer of the Year", "Football Writers' Association", E, "best", "statue", "The oldest of the English awards, given by the writers since 1948.", votes="press", since=1948)
add("ch_player", "Championship Player of the Season", "EFL", "en.2", "best", "crown", "The managers of the division vote.", votes="coaches", show="league")
add("ch_young", "Championship Young Player of the Season", "EFL", "en.2", "young", "young", "The best player under 21.", age=20, show="league")
add("ch_boot", "Championship Golden Boot", "EFL", "en.2", "goals", "boot", "Most goals.", show="league")
add("ch_glove", "Championship Golden Glove", "EFL", "en.2", "clean", "glove", "Most matches without conceding a goal.", show="league")
add("ch_team", "EFL Team of the Season", "EFL", "en.2", "eleven", "shirt", "Eleven of the season.", show="league")
add("l2_player", "League Two Player of the Season", "EFL", "en.4", "best", "crown", "The managers of the division vote.", votes="coaches", show="league")
add("l2_boot", "League Two Golden Boot", "EFL", "en.4", "goals", "boot", "Most goals.", show="league")
add("l2_glove", "League Two Golden Glove", "EFL", "en.4", "clean", "glove", "Most matches without conceding a goal.", show="league")

E = "es.1"
add("pichichi", "Pichichi Trophy", "Marca", E, "goals", "loving", "Most goals in La Liga, named after Rafael Moreno, whom everybody called Pichichi.", show="league")
add("zamora", "Zamora Trophy", "Marca", E, "ratio", "loving", "Fewest goals conceded per match, with at least 28 matches in 38 rounds.", share=.73, show="league")
add("zarra", "Zarra Trophy", "Marca", E, "goals", "loving", "Most goals by a Spanish player.", nation="Spain", show="league")
add("es_player", "La Liga Player of the Season", "La Liga", E, "best", "crown", "Supporters, captains and a jury vote.", votes="fans", show="league")
add("es_young", "La Liga U23 Player of the Season", "La Liga", E, "young", "young", "The best player under 23.", age=22, show="league")
add("es_coach", "Miguel Muñoz Trophy", "Marca", E, "coach", "coach", "The best coach of the season.", show="league")
add("es_team", "La Liga Team of the Season", "La Liga", E, "eleven", "shirt", "Eleven of the season.", show="league")

E = "de.1"
add("kanone", "Torjägerkanone", "kicker", E, "goals", "cannon", "A small cannon for the player with the most goals.", show="league")
add("de_season", "Bundesliga Player of the Season", "Bundesliga", E, "best", "crown", "Supporters, clubs and experts vote.", votes="fans", show="league")
add("de_rookie", "Bundesliga Rookie of the Season", "Bundesliga", E, "rookie", "young", "The best newcomer of not more than 23 years.", age=23, show="league")
add("de_player", "Footballer of the Year in Germany", "kicker and the sports journalists", E, "best", "statue", "For Germans everywhere and everybody in the Bundesliga. Journalists have voted since 1960.", votes="press", since=1960, plus="Germany")
add("de_coach", "Coach of the Year in Germany", "kicker and the sports journalists", E, "coach", "coach", "The coach who impressed the journalists most.", show="league")
add("de_team", "Bundesliga Team of the Season", "Bundesliga", E, "eleven", "shirt", "Eleven of the season.", show="league")

E = "it.1"
add("capo", "Capocannoniere (Paolo Rossi Award)", "Lega Serie A", E, "goals", "striker", "Most goals. The trophy is named after Paolo Rossi.", show="league")
add("it_mvp", "Serie A Most Valuable Player", "Lega Serie A", E, "best", "crown", "Worked out from the data of every match.", votes="data", show="league")
add("it_keeper", "Serie A Best Goalkeeper", "Lega Serie A", E, "keeper", "glove", "The best goalkeeper of the season.", show="league")
add("it_defender", "Serie A Best Defender", "Lega Serie A", E, "defender", "shield", "The best defender of the season.", show="league")
add("it_midfielder", "Serie A Best Midfielder", "Lega Serie A", E, "midfielder", "maker", "The best midfielder of the season.", show="league")
add("it_forward", "Serie A Best Striker", "Lega Serie A", E, "forward", "striker", "The best attacker of the season.", show="league")
add("it_young", "Serie A Best Under-23", "Lega Serie A", E, "young", "young", "The best player under 23.", age=22, show="league")
add("aic", "Gran Galà Footballer of the Year", "Italian players' association", E, "best", "amphora", "The players of the league vote.", votes="players")
add("it_coach", "Panchina d'Oro", "Italian Football Federation", E, "coach", "coach", "The golden bench. The coaches choose the best among themselves.", votes="coaches", show="league")

E = "fr.1"
add("unfp", "UNFP Player of the Year", "French players' union", E, "best", "amphora", "The players of Ligue 1 vote.", votes="players", show="league")
add("unfp_young", "UNFP Young Player of the Year", "French players' union", E, "young", "young", "The best player of not more than 21 years.", age=21, votes="players", show="league")
add("unfp_keeper", "UNFP Goalkeeper of the Year", "French players' union", E, "keeper", "glove", "The best goalkeeper of the season.", votes="players", show="league")
add("unfp_coach", "UNFP Manager of the Year", "French players' union", E, "coach", "coach", "The best coach of the season.", show="league")
add("unfp_team", "UNFP Team of the Year", "French players' union", E, "eleven", "shirt", "Eleven of the season.", votes="players", show="league")
add("fr_boot", "Ligue 1 Top Scorer", "Ligue de Football Professionnel", E, "goals", "boot", "Most goals.", show="league")
add("foe", "Prix Marc-Vivien Foé", "RFI and France 24", E, "best", "africa", "The best African in Ligue 1, in memory of Marc-Vivien Foé.", confederation="Africa", votes="press")
add("fr_player", "French Player of the Year", "France Football", E, "best", "statue", "For French players, wherever they play. Its list ends in 2021, here it goes on.", nation="France", anywhere=True, votes="press", since=1963)

E = "nl.1"
add("nl_player", "Eredivisie Player of the Year", "Eredivisie", E, "best", "crown", "Chosen by the captains of the clubs.", votes="players", show="league")
add("nl_talent", "Johan Cruyff Talent of the Year", "Eredivisie", E, "young", "young", "The best talent of the league.", age=21, show="league")
add("nl_boot", "Willy van der Kuijlen Trophy", "Eredivisie", E, "goals", "boot", "For the top scorer, named after the player with the most goals in the history of the league.", show="league")
add("nl_coach", "Rinus Michels Award", "Dutch coaches' association", E, "coach", "coach", "The best coach of the season, chosen by other coaches.", show="league")
add("nl_team", "Eredivisie Team of the Year", "Eredivisie", E, "eleven", "shirt", "Eleven of the season.", show="league")

E = "pt.1"
add("pt_boot", "Bola de Prata", "A Bola", E, "goals", "silver_ball", "A silver ball for the top scorer.", show="league")
add("pt_player", "Primeira Liga Player of the Year", "Liga Portugal", E, "best", "crown", "The coaches and captains of the league vote.", votes="coaches", show="league")
add("pt_young", "Primeira Liga Best Young Player", "Liga Portugal", E, "young", "young", "The best player under 23.", age=22, show="league")
add("pt_keeper", "Primeira Liga Best Goalkeeper", "Liga Portugal", E, "keeper", "glove", "The best goalkeeper of the season.", show="league")
add("pt_coach", "Primeira Liga Manager of the Year", "Liga Portugal", E, "coach", "coach", "The best coach of the season.", show="league")

E = "br.1"
add("br_ouro", "Bola de Ouro", "Placar", E, "best", "ball", "Marks for every match, added up over the championship. The best average wins the golden ball.", votes="data", since=1973, show="league")
add("br_prata", "Bola de Prata", "Placar", E, "eleven", "silver_ball", "Eleven silver balls, one for each position.", votes="data", show="league")
add("br_craque", "Craque do Brasileirão", "CBF", E, "best", "crown", "The star of the championship, chosen by players, coaches and journalists.", votes="press", show="league")
add("br_young", "Revelação do Brasileirão", "CBF", E, "young", "young", "The discovery of the championship.", age=21, show="league")
add("br_boot", "Artilheiro do Brasileirão", "CBF", E, "goals", "cannon", "Most goals of the championship.", show="league")

E = "be.1"
add("be_shoe", "Belgian Golden Shoe", "Het Laatste Nieuws", E, "best", "boot", "The oldest and biggest award in Belgium. Journalists, former players and coaches vote.", votes="press", since=1954, show="league")
add("be_player", "Belgian Professional Footballer of the Year", "Belgian Pro League", E, "best", "crown", "The players of the league vote.", votes="players", show="league")
add("be_ebony", "Ebony Shoe", "African Culture Promotion", E, "best", "africa", "The best player of African origin in Belgium.", confederation="Africa", votes="coaches")
add("be_boot", "Golden Bull", "Het Laatste Nieuws", E, "goals", "striker", "A golden bull for the top scorer.", show="league")
add("be_keeper", "Belgian Goalkeeper of the Year", "Belgian Pro League", E, "keeper", "glove", "The best goalkeeper of the season.", show="league")

E = "sco.1"
add("pfas", "PFA Scotland Players' Player of the Year", "PFA Scotland", E, "best", "amphora", "The players of the league vote.", votes="players", show="league")
add("pfas_young", "PFA Scotland Young Player of the Year", "PFA Scotland", E, "young", "young", "The best player under 21, chosen by the players.", age=20, votes="players", show="league")
add("sfwa", "SFWA Footballer of the Year", "Scottish Football Writers' Association", E, "best", "statue", "The writers have voted since 1965.", votes="press", since=1965)
add("sco_boot", "Scottish Premiership Golden Boot", "SPFL", E, "goals", "boot", "Most goals.", show="league")

E = "at.1"
add("at_player", "Austrian Footballer of the Year", "APA", E, "best", "statue", "The coaches of the Bundesliga vote, for Austrians everywhere and everybody in the league.", votes="coaches", since=1984, plus="Austria")
add("at_boot", "Austrian Top Scorer", "Austrian Bundesliga", E, "goals", "cannon", "Most goals.", show="league")
add("at_season", "Austrian Bundesliga Player of the Season", "Austrian players' union", E, "best", "amphora", "The players of the league vote.", votes="players", show="league")

E = "gr.1"
add("gr_player", "Super League Greece Player of the Season", "Greek players' union", E, "best", "amphora", "The players of the league vote.", votes="players", show="league")
add("gr_boot", "Super League Greece Top Scorer", "Greek players' union", E, "goals", "boot", "Most goals.", show="league")
add("gr_young", "Super League Greece Young Player of the Season", "Greek players' union", E, "young", "young", "The best player under 21.", age=20, show="league")

E = "tr.1"
add("tr_boot", "Gol Kralı", "Süper Lig", E, "goals", "crown", "The king of goals: most goals of the season.", show="league")
add("tr_player", "Süper Lig Player of the Season", "Süper Lig", E, "best", "statue", "The best player of the season.", votes="press", show="league")

E = "ar.1"
add("olimpia", "Olimpia de Plata", "Círculo de Periodistas Deportivos", E, "best", "statue", "A silver statue for the best footballer. The best of all sports receives the golden one.", votes="press", plus="Argentina")
add("ar_player", "Liga Profesional Player of the Season", "Liga Profesional", E, "best", "crown", "The best player of the season.", votes="press", show="league")
add("ar_keeper", "Liga Profesional Goalkeeper of the Season", "Liga Profesional", E, "keeper", "glove", "The best goalkeeper of the season.", show="league")
add("ar_boot", "Goleador del Torneo", "Liga Profesional", E, "goals", "boot", "Most goals.", show="league")

E = "jp.1"
add("jp_mvp", "J.League Player of the Year", "J.League", E, "best", "crown", "The managers and players of the league vote.", votes="players", since=1993, show="league")
add("jp_scorer", "J.League Top Scorer", "J.League", E, "goals", "boot", "Most goals.", show="league")
add("jp_young", "J.League Best Young Player", "J.League", E, "young", "young", "For players under 21 who took part in more than half of the matches.", age=20, show="league")
add("jp_eleven", "J.League Best Eleven", "J.League", E, "eleven", "shirt", "Eleven of the season.", votes="players", show="league")
add("jp_coach", "J.League Manager of the Year", "J.League", E, "coach", "coach", "The best manager of the season.", show="league")

E = "cn.1"
add("cn_player", "Chinese Super League Player of the Year", "Chinese Super League", E, "best", "crown", "The best player of the season.", votes="press", show="league")
add("cn_boot", "Chinese Super League Golden Boot", "Chinese Super League", E, "goals", "boot", "Most goals.", show="league")
add("cn_keeper", "Chinese Super League Goalkeeper of the Year", "Chinese Super League", E, "keeper", "glove", "The best goalkeeper of the season.", show="league")

E = "mx.1"
add("mx_balon", "Balón de Oro del Fútbol Mexicano", "Liga MX", E, "best", "ball", "The golden ball of the Mexican league.", votes="coaches", show="league")
add("mx_boot", "Campeón de Goleo", "Liga MX", E, "goals", "boot", "Most goals.", show="league")
add("mx_keeper", "Balón de Oro: Best Goalkeeper", "Liga MX", E, "keeper", "glove", "The best goalkeeper of the season.", show="league")
add("mx_young", "Balón de Oro: Best Rookie", "Liga MX", E, "young", "young", "The best young player of the season.", age=21, show="league")

for E, land, name in (("co.1", "co", "Categoría Primera A"), ("ma.1", "ma", "Botola Pro"), ("dz.1", "dz", "Algerian Ligue 1"), ("eg.1", "eg", "Egyptian Premier League"), ("at.2", "a2", "Austrian 2. Liga")):
    add(land + "_player", name + " Player of the Season", "The league", E, "best", "statue", "The best player of the season.", votes="press", show="league")
    add(land + "_boot", name + " Top Scorer", "The league", E, "goals", "boot", "Most goals.", show="league")
    add(land + "_keeper", name + " Goalkeeper of the Season", "The league", E, "keeper", "glove", "The best goalkeeper of the season.", show="league")
add("dz_ballon", "Algerian Ballon d'Or", "Le Buteur and El Heddaf", "dz.1", "best", "ball", "For Algerian players, wherever they play.", nation="Algeria", anywhere=True, votes="press")

# Leagues without a list of their own, the three invented ones among them.
E = "*"
add("x_player", "Player of the Season", "The league", E, "best", "crown", "The best player of the season.", votes="fans", show="league")
add("x_young", "Young Player of the Season", "The league", E, "young", "young", "The best player under 22.", age=21, show="league")
add("x_boot", "Golden Boot", "The league", E, "goals", "boot", "Most goals.", show="league")
add("x_maker", "Playmaker of the Season", "The league", E, "assists", "maker", "Most assists.", show="league")
add("x_glove", "Golden Glove", "The league", E, "clean", "glove", "Most matches without conceding a goal.", show="league")
add("x_manager", "Manager of the Season", "The league", E, "coach", "coach", "Who made the most of a team.", show="league")


def main():
    old = archive(sys.argv[1])
    keys = [a["id"] for a in A]
    assert len(set(keys)) == len(keys)
    for key in list(old) + list(LATER):
        assert key in keys, key
    for a in A:
        past = [r for r in old.get(a["id"], [])]
        for item in LATER.get(a["id"], "").split(", ") if a["id"] in LATER else []:
            year, name = item.split(" ", 1)
            if "–" not in year and not any(r[0] == year and r[1] == name for r in past) or "–" in year and not any(re.sub(r"^(\d{4})[-–](?:\d{2})?(\d{2})$", r"\1–\2", r[0]) == year and r[1] == name for r in past):
                past.append([year, name])
        for r in past:
            r[0] = re.sub(r"^(\d{4})[-–](?:\d{2})?(\d{2})$", r"\1–\2", r[0])
        past.sort(key=lambda r: r[0], reverse=True)
        if past:
            a["past"] = past
    data = {"note": "Real awards, their rules in short and real winners. Written by tools/import_awards.py, sources in DATA_SOURCES.md.", "as_of": "2026-12-25", "awards": A}
    text = json.dumps(data, ensure_ascii=False, separators=(",", ":")).replace('{"id"', '\n{"id"')
    open(OUT, "w", encoding="utf8").write(text + "\n")
    print(len(A), "awards", sum(len(a.get("past", [])) for a in A), "winners", len(text) // 1024, "KB")
    for a in A:
        if a["id"] in old:
            p = a["past"]
            print(a["id"], len(p), p[0], p[-1])


main()
