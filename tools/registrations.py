"""Build a dated CC0 squad overlay from local Wikidata EntityData JSON files."""
import argparse
import json
from datetime import date
from pathlib import Path

CLUBS = {"Q8682":"es.real-madrid-cf", "Q7156":"es.fc-barcelona",
         "Q41420":"de.borussia-dortmund", "Q187528":"be.rsc-anderlecht"}
COUNTRIES = dict(zip("21 145 29 31 34 36 45 43 77 142 155 183 29999 1028 38 40 39 159 213 214 224 225 55 148 17 30 16 117 1041 1009 1033 974 27 35 20 33 41 96 414 739 1008 1036 1027 657 191 28 884 786 15180 219 403 215 189 258".split(),
    "England|United Kingdom|Spain|Belgium|Sweden|Poland|Portugal|Turkey|Uruguay|France|Brazil|Germany|Netherlands|Morocco|Italy|Austria|Switzerland|Russia|Czechia|Slovakia|Croatia|Bosnia and Herzegovina|Netherlands|China|Japan|USA|Canada|Ghana|Senegal|Cameroon|Nigeria|DR Congo|Ireland|Denmark|Norway|Finland|Greece|Mexico|Argentina|Colombia|Ivory Coast|Uganda|Mauritius|Chad|Estonia|Hungary|South Korea|Dominican Republic|Soviet Union|Bulgaria|Serbia|Slovenia|Iceland|South Africa".split("|")))
CUTOFF = "2025-12-31"
def value(s):
    v = s.get("datavalue",{}).get("value",{})
    return v if isinstance(v,str) else v.get("id",v.get("amount",v.get("time","").lstrip("+")[:10]))

def qual(r,k):
    return value(r.get("qualifiers",{}).get(k,[{}])[0])

def active(r):
    start,end = qual(r,"P580"),qual(r,"P582")
    unknown = any(s["snaktype"]=="somevalue" for s in r.get("qualifiers",{}).get("P582",[]))
    return start and start<=CUTOFF and not unknown and (not end or end>CUTOFF)

def build(root,plan):
    result,seen = {},set()
    for q,slot in plan.items():
        e = json.loads((root/(q+".json")).read_text())["entities"][q]
        def claims(k):
            return [r for r in e["claims"].get(k,[]) if r["rank"]!="deprecated"]
        def values(k):
            return [value(r["mainsnak"]) for r in claims(k) if value(r["mainsnak"])]
        history = []
        for r in claims("P54"):
            team = value(r["mainsnak"])
            if not team or not qual(r,"P580") or qual(r,"P580")>CUTOFF: continue
            history.append(dict(team=team,start=qual(r,"P580"),end=qual(r,"P582"),
                                appearances=qual(r,"P1350"),goals=qual(r,"P1351"),as_of=qual(r,"P585")))
        links = [r for r in claims("P54") if value(r["mainsnak"]) in CLUBS and active(r)]
        if len(links)!=1: raise ValueError((q,"ambiguous or absent membership"))
        team = value(links[0]["mainsnak"])
        club = CLUBS[team]
        if (club,slot) in seen or slot==9 or not 0<=slot<18: raise ValueError((q,slot))
        seen.add((club,slot))
        dob = date.fromisoformat(values("P569")[0])
        nation = COUNTRIES[values("P27")[0][1:]]
        if q=="Q18637429" and any(h["team"]=="Q235411" for h in history): nation="Guinea"
        if q in ("Q27569376","Q110483835"): nation="England"
        name = next(e["labels"][k]["value"] for k in ("en","es","fr","de","nl") if k in e["labels"])
        shirts = [value(r["mainsnak"]) for r in claims("P1618") if qual(r,"P54")==team and
                  not qual(r,"P582") and qual(r,"P580")<=CUTOFF]
        shirt = int(shirts[0]) if len(shirts)==1 and shirts[0].isdigit() else 0
        if q=="Q42728914": shirt=0  # conflicting number, leave unassigned
        result.setdefault(club,[]).append(dict(uid=q,name=name,dob=str(dob),nation=nation,
            citizenship=values("P27"),positions=values("P413"),foot_ids=values("P8006"),
            number=shirt,slot=slot,team=team,history=history,revision=e["lastrevid"],
            updated=e["modified"],claim=links[0]["id"],source="https://www.wikidata.org/wiki/"+q))
    labels = json.loads(Path(__file__).with_name("team_labels.json").read_text())
    return dict(labels={k:v["name"] for k,v in labels.items()},license="CC0-1.0",date=CUTOFF,clubs=result)

if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("directory",type=Path)
    p.add_argument("--plan",type=Path,default=Path("tools/squad_slots.json"))
    p.add_argument("--output",type=Path,default=Path("data/registrations.json"))
    args=p.parse_args()
    data=build(args.directory,json.loads(args.plan.read_text()))
    args.output.write_text(json.dumps(data,ensure_ascii=False,indent=2)+"\n")
    print({k:len(v) for k,v in data["clubs"].items()})
