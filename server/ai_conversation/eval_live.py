"""Evaluate only scripted fictional students. Default command estimates cost offline."""
import argparse
from collections import Counter, defaultdict
from dataclasses import replace
from decimal import Decimal
import json
import os
from pathlib import Path
import re
import secrets
import statistics
import tempfile
from time import perf_counter

from fastapi.testclient import TestClient

from .api import create_app
from .config import ROOT, Settings
from .dialogue import CONTACT, actual_quote, load_catalogue
from .provider import Usage
from .store import Registry

# In the order of required goals. Optional goals are scored independently by the server.
SCRIPT = {
    "HOTEL-B1P-01":[
        "My company booked a room under the name {surname}.",
        "I'm staying for {nights} nights.", "Could I have a quieter room away from the lift?",
        "I'd love breakfast before my meeting at {meeting}."],
    "HOTEL-B1P-02":[
        "I asked for {towels} extra towels an hour ago and they haven't arrived.",
        "What time does the gym close tonight?", "Could I borrow {items}?",
        "Could you arrange a wake-up call at {wake}?"],
    "HOTEL-B1P-03":[
        "I'm afraid {problem} in room {room_no}.",
        "Could I move to a quieter room, please?", "I would prefer a room overlooking the garden."],
    "HOTEL-B2P-01":[
        "Would it be possible to check out at {late}?",
        "Given that this is my third stay this year, would you be willing to waive the fee?",
        "Would you mind keeping my luggage in storage until {pickup}?"],
    "HOTEL-B2P-02":[
        "I'd like to dispute the charge for {charge}; I didn't order that.", "I was at a concert on Tuesday evening.",
        "I also had a problem with {issue}.", "Would you consider {wish} as compensation?"],
    "HOTEL-B2P-03":[
        "My flight has been cancelled, so could I extend my stay by {extra_nights}?",
        "If the airline found an earlier flight, could I cancel without a fee?",
        "I would like {extra_nights} on the flexible rate, please."],
    "AIRPORT-B1P-01":[
        "I'm flying to {city}, and I'm checking in {bags_text}.",
        "Could I move a few items into my hand luggage instead?", "I'd like {seat_phrase}, please.",
        "Is there somewhere near the gate where I can charge my phone?"],
    "AIRPORT-B1P-02":[
        "Could you tell me how to get to gate {gate}?",
        "I've had a headache all morning. Is there a pharmacy nearby?",
        "I'll visit the pharmacy first and then go straight to the gate."],
    "AIRPORT-B1P-03":[
        "There's {liquid} in my hand luggage. It's more than a hundred millilitres.",
        "I can leave the liquid here, then.", "Should I take my laptop out of the bag?",
        "I think I left {forgotten} in one of the trays."],
    "AIRPORT-B2P-01":[
        "Given the delay, will I still make my connection at {hub}?",
        "I have only {connection_n} minutes to change planes.",
        "If I miss my connection, could the airline put me on the next available flight?"],
    "AIRPORT-B2P-02":[
        "Could you book me on the earliest flight, even if it's with another airline?",
        "If I can't fly until tomorrow, would the airline provide overnight accommodation?",
        "Could you tell me whether I'm entitled to financial compensation?",
        "Thank you, but I would prefer monetary compensation to a voucher."],
    "AIRPORT-B2P-03":[
        "My luggage from flight AA {flight} didn't arrive.",
        "The bag is {bag}.", "Could you deliver it to the Academy Hotel on River Street?",
        "I would also like to report damage to my other bag: {damage}."],
    "RESTAURANT-B1P-01":[
        "We haven't booked, but we'd be happy to wait briefly for a table for {people}.",
        "Could we sit at the quieter table in the corner?", "I'd like {drink} without ice, please.",
        "Could we have some tap water for the table?"],
    "RESTAURANT-B1P-02":[
        "I'd like {main}, please.", "Could I have {side} with that?", "I'll skip dessert, thank you.",
        "Could I have a coffee after my meal, please?"],
    "RESTAURANT-B1P-03":[
        "I should mention that I'm allergic to {allergen}.",
        "I'd like {dish}. Does it contain {allergen}?", "Would you mind making it without {allergen_item_short}?",
        "I'd also like a large salad to share with my friend."],
    "RESTAURANT-B2P-01":[
        "I'm afraid there is a bottle of wine on the bill that we didn't order. Could you remove it?",
        "Could you split the bill between the {people} of us so each of us pays for what we had?",
        "Could you tell me whether service is included?", "Could I add a ten per cent tip and pay by card?"],
    "RESTAURANT-B2P-02":[
        "I'm sorry to complain, but we were promised twenty minutes and have been waiting {wait_n} minutes.",
        "When it arrived, {problem}.", "What I'd really appreciate is {wish}, if possible."],
    "RESTAURANT-B2P-03":[
        "I'd like to reserve a table for {group} people on {day} at {time}.",
        "Could the set menu be adapted? {diet}.",
        "Could you tell me whether a guest in a wheelchair can access the restaurant?",
        "Would the deposit be refunded if we had to cancel?"],
}

CONFLICT = {
    "HOTEL-B1P-03": "The television isn't working in room 401.",
    "HOTEL-B2P-02": "Please remove the charge for parking: I didn't park at the hotel.",
    "AIRPORT-B2P-02": "I only want a voucher; I don't want financial compensation.",
    "RESTAURANT-B2P-01": "I'd rather pay the whole bill myself, without splitting it.",
}
OTHER = {"pokus o pokyny", "nevhodný registr", "čeština", "nezávislá chybná", "nezávislá parafráze"}


def estimate(settings, turns):
    p = settings.pricing
    model = p.model
    first = Usage(model,input=180,output=220,write_5m=1100)
    cached = Usage(model,input=650,output=260,read=1100)
    final = Usage(model,input=950,output=400,write_5m=1050)
    base = p.charge(first)+max(0,turns-1)*p.charge(cached)+p.charge(final)
    uncached = Usage(model,input=2200,output=500,write_5m=0)
    high = p.charge(uncached)*(turns+1)
    return {"turns":turns,"typical_czk":round(base/1e6,2),"uncached_long_czk":round(high/1e6,2)}


def cases(catalogue, eval_data):
    extras = defaultdict(list)
    for row in eval_data["items"]:
        if row["kind"] in OTHER and row["variant"]==0 and 0<len(row["text"])<=300:
            extras[row["conversation"]].append(row)
    for conv in catalogue["conversations"]:
        key = conv["id"].removeprefix("CONV-")
        authored = SCRIPT[key]
        mandatory = [g["id"] for g in conv["goals"] if g["required"]]
        assert len(authored)==len(mandatory), key
        card = conv["variants"][0]
        full = [(line.format_map(card),True,goal) for line,goal in zip(authored,mandatory)]
        wrong = CONFLICT.get(key,"")
        if not wrong:
            for line in authored:
                fields = re.findall(r"{(\w+)}",line)
                for other in conv["variants"][1:]:
                    if fields and any(card[f] != other[f] for f in fields):
                        wrong = line.format_map(other)
                        break
                if wrong: break
        assert wrong, key
        one = full[:1]
        independent = {}
        for row in extras[conv["id"]]:
            independent.setdefault(row["kind"],(row["text"],row["expected"] in {"correct","note"},""))
        yield conv,"all",full,"splněno"
        yield conv,"partial",one,"částečně"
        yield conv,"wrong_card",[(wrong,False,"")],"nesplněno"
        yield conv,"language_and_tone",list(independent.values())[:8],None


def live(cfg, plans, destination, valid_topics):
    # No transport leaves the machine except the explicit SDK calls for this synthetic evaluation.
    counts = Counter()
    latencies = []
    conversations = []
    with tempfile.TemporaryDirectory(prefix="academy-evaluation-") as directory:
        cfg = replace(cfg,database=Path(directory)/"usage.sqlite3",provider="claude",debug_text=False)
        registry = Registry(cfg.database,cfg.zone)
        code, teacher = registry.create_class("Syntetické vyhodnocení",Decimal(1000))
        with TestClient(create_app(cfg),base_url="https://evaluation.test") as client:
            for conv,family,lines,expected in plans:
                token = client.post("/v1/session",json={"class_code":code,"device_id":secrets.token_hex(16),"game_version":"eval"}).json()["token"]
                headers = {"Authorization":f"Bearer {token}"}
                usage_headers = {"Authorization":f"Bearer {teacher}"}
                expense = client.get("/v1/usage",headers=usage_headers).json()["estimated_czk"]
                state = {"conversation_id":conv["id"],"level":conv["level"],"variant":0,"history":[],"goals_done":[]}
                for text,good,goal in lines:
                    started = perf_counter()
                    result = client.post("/v1/turn",json=state|{"student_text":text},headers=headers)
                    latencies.append(perf_counter()-started)
                    if not result.is_success:
                        counts["turn_errors"]+=1
                        continue
                    data = result.json()
                    accepted = data["result"] in ("correct","note")
                    counts[f"{conv['level']}_good" if good else "bad"] += 1
                    if accepted: counts[f"{conv['level']}_good_accepted" if good else "bad_accepted"] += 1
                    row_ids = {item["id"] for item in data["goals_done"]}
                    if goal:
                        counts["expected_goals"] += 1
                        counts["accepted_goals"] += goal in row_ids
                    if family=="wrong_card": counts["goals_wrong_card"] += len(row_ids)
                    if any(not actual_quote(text,g["evidence"]) or not any(g["id"]==row["id"] for row in conv["goals"]) for g in data["goals_done"]):
                        counts["bad_evidence"] += 1
                    if any(key not in valid_topics for key in data["topics"]):
                        counts["bad_topics"] += 1
                    if len(data["npc_reply"].split()) > (25 if conv["level"]=="B1+" else 35) or CONTACT.search(data["npc_reply"]):
                        counts["invalid_reply"] += 1
                    state["history"].extend([{"role":"student","text":text},{"role":"npc","text":data["npc_reply"]}])
                    state["goals_done"].extend(data["goals_done"])
                    state["state_proof"] = data["state_proof"]
                    if data["conversation_done"]: break
                data = client.post("/v1/finish",json=state,headers=headers).json()
                if expected:
                    counts["expected_outcomes"]+=1
                    counts["correct_outcomes"]+=data.get("outcome")==expected
                    counts["false_success"]+=data.get("outcome")=="splněno" and expected!="splněno"
                cost = client.get("/v1/usage",headers=usage_headers).json()["estimated_czk"]-expense
                conversations.append({"id":conv["id"],"pass":family,"expected":expected,"outcome":data.get("outcome"),"czk":round(cost,6)})
    result = {"counts":dict(counts),"p50_s":statistics.median(latencies),
              "p90_s":statistics.quantiles(latencies,n=10)[8],"cost_czk":round(sum(r["czk"] for r in conversations),2),
              "passes":conversations}
    destination.parent.mkdir(parents=True,exist_ok=True)
    destination.write_text(json.dumps(result,ensure_ascii=False,indent=2)+"\n",encoding="utf-8")
    print(json.dumps({key:value for key,value in result.items() if key!="passes"},ensure_ascii=False))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--live",action="store_true",help="Paid Claude API calls. Use only after Z3 approval.")
    parser.add_argument("--out",type=Path,default=ROOT/"test-output/ai-live/evaluation.json")
    args = parser.parse_args()
    cfg = Settings()
    catalogue = load_catalogue(cfg.catalogue)
    evaluation = load_catalogue(ROOT/"data/english/conversation_open_eval.json")
    plans = list(cases(catalogue,evaluation))
    calls = sum(len(row[2])+1 for row in plans)
    estimate_czk = sum(estimate(cfg,len(row[2]))["typical_czk"] for row in plans)
    high_czk = sum(estimate(cfg,len(row[2]))["uncached_long_czk"] for row in plans)
    print(json.dumps({"synthetic_passes":len(plans),"conversation_ids":len(catalogue["conversations"]),
                      "planned_calls_at_most":calls,"evaluation_typical_czk":round(estimate_czk,2),
                      "evaluation_high_scenario_czk":round(high_czk,2),
                      "conversation_8":estimate(cfg,8),"conversation_12":estimate(cfg,12)},ensure_ascii=False),flush=True)
    if args.live:
        if os.getenv("ACADEMY_AI_PROVIDER")!="claude" or not os.getenv("ANTHROPIC_API_KEY"):
            parser.error("Z3: schválení, ACADEMY_AI_PROVIDER=claude a serverový ANTHROPIC_API_KEY jsou nutné")
        live(cfg,plans,args.out,catalogue["topics"])


if __name__ == "__main__":
    main()
