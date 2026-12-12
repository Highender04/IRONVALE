"""Balance table for IRONVALE land and sea units.

Reads units_before.json (assembled ReplicatedStorage.RTS.Constants on main 01c1557), applies CHANGES
(this pass's edits) and prints markdown. Damage model mirrors RTSCombatRules: (AttackDamage + best counter
bonus) x target's taken multiplier. Research, veterancy, Kings perks, pets and formations are left out.

  python docs/balance/balance_table.py > docs/balance/table.md
"""
import json, math, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
BEFORE = json.load(open(os.path.join(HERE, "units_before.json")))

# This pass's changes: unit -> {field: new value}. Keep in step with Constants.luau "Balance pass 2026-12".
CHANGES = {
    "Swordsman": {"GoldCost": 20},
    "Knight": {"GoldCost": 45},
    "Crossbowman": {"GoldCost": 30},
    "Longbowman": {"GoldCost": 25},
    "Gryphon": {"AttackDamage": 4},
    "Catapult": {"BuildingDamageMultiplier": 0.65},
    "Ballista": {"BuildingDamageMultiplier": 0.35},
}

LAND = ["Swordsman", "Spearman", "Shieldman", "Bowman", "Crossbowman", "Longbowman", "Knight", "LightCavalry",
        "MountedArcher", "Halberdier", "Commander", "Wizard", "Bandit", "Marine", "MarineGunner", "Catapult",
        "Ballista", "Trebuchet", "Gryphon", "Wyvern"]


def merged(changes):
    units = json.loads(json.dumps(BEFORE))
    for uid, fields in changes.items():
        units[uid].update(fields)
    return units


def bonus(a, t):
    if a.get("NeutralDirectAgainstShields") and t["CombatClass"] == "ShieldInfantry":
        return 0
    b = a.get("BonusDamage") or {}
    best = b.get(t["CombatClass"], 0)
    for tag in t.get("Tags") or {}:
        best = max(best, b.get(tag, 0))
    return best


def taken(a, t):
    if a.get("DamageCategory") == "Splash":
        return t.get("SplashDamageTakenMultiplier", 1)
    if a.get("NeutralDirectAgainstShields") and t["CombatClass"] == "ShieldInfantry":
        return 1  # primary bolt ignores the shield
    if "DirectDamageTakenMultiplier" in t:
        return t["DirectDamageTakenMultiplier"]
    if not a.get("Ranged") or (a["CombatClass"] == "Siege" and not a.get("WagonCapacity")):
        return 1
    res = 1 - t.get("RangedDamageTakenMultiplier", 1)
    pen = a.get("ShieldPenetration", 0) if t["CombatClass"] == "ShieldInfantry" else 0
    return 1 - res * (1 - min(max(pen, 0), 1))


def hit(a, t):
    return max(0, a["AttackDamage"] + bonus(a, t)) * taken(a, t)


def dps(a, t=None):
    return (hit(a, t) if t else a["AttackDamage"]) / a["AttackCooldown"]


def ttk(a, t):
    h = hit(a, t)
    return math.inf if h <= 0 else math.ceil(t["MaxHealth"] / h - 1e-9) * a["AttackCooldown"]


def edge(a, b):
    """Equal-gold fight, Lanchester square law: >1 means a's army wins. Range and splash ignored."""
    sa = dps(a, b) * a["MaxHealth"] / a["GoldCost"] ** 2
    sb = dps(b, a) * b["MaxHealth"] / b["GoldCost"] ** 2
    return math.inf if sb == 0 else sa / sb


def fmt(x, d=2):
    if x == math.inf:
        return "∞"
    if not isinstance(x, float):
        return str(x)
    t = f"{x:.{d}f}"
    return t.rstrip("0").rstrip(".") if "." in t else t


def stat_table(units, ids):
    print("| Unit | Class | Cost | Housing | HP | Dmg/hit | Cooldown s | DPS | Range | DPS/100g | HP/10g | Counters and resistances |")
    print("|---|---|---|---|---|---|---|---|---|---|---|---|")
    for uid in ids:
        u = units[uid]
        cost = u["GoldCost"]
        d = dps(u) if u["AttackDamage"] > 0 else 0
        notes = [f"vs {k} +{fmt(v)}" for k, v in (u.get("BonusDamage") or {}).items() if v > 0]
        if "DirectDamageTakenMultiplier" in u: notes.append(f"takes {fmt(u['DirectDamageTakenMultiplier'])}× direct")
        if u.get("SplashDamageTakenMultiplier", 1) != 1: notes.append(f"takes {fmt(u['SplashDamageTakenMultiplier'])}× splash")
        if u.get("RangedDamageTakenMultiplier", 1) != 1: notes.append(f"takes {fmt(u['RangedDamageTakenMultiplier'])}× arrows")
        if u.get("DamageCategory") == "Splash": notes.append(f"splash r{fmt(u.get('SplashRadius', 0))}")
        print(f"| {uid} | {u['CombatClass']} | {cost} | {u.get('Housing', '')} | {fmt(u['MaxHealth'])} | {fmt(u['AttackDamage'])} | "
              f"{fmt(u['AttackCooldown'])} | {fmt(d)} | {fmt(u['AttackRange'])} | {fmt(100 * d / cost) if cost else '-'} | "
              f"{fmt(10 * u['MaxHealth'] / cost) if cost else '-'} | {', '.join(notes) or '-'} |")


def matrix(units, ids, fn, title, d=1):
    print(f"\n{title}\n")
    print("| attacker \\ target | " + " | ".join(ids) + " |")
    print("|---" * (len(ids) + 1) + "|")
    for a in ids:
        print(f"| **{a}** | " + " | ".join(fmt(fn(units[a], units[t]), d) for t in ids) + " |")


# (should win, should lose)
TRIANGLE = [("Spearman", "Knight"), ("Halberdier", "Knight"), ("Spearman", "LightCavalry"), ("Bowman", "Spearman"),
            ("Bowman", "Swordsman"), ("Knight", "Bowman"), ("Knight", "Crossbowman"), ("Knight", "Longbowman"),
            ("Crossbowman", "Knight"), ("Swordsman", "Spearman"), ("Swordsman", "Halberdier"),
            ("Crossbowman", "Swordsman"), ("Longbowman", "Spearman"), ("LightCavalry", "Catapult"),
            ("Wizard", "Shieldman"), ("Gryphon", "Wyvern")]

# Final building HP from the assembled Constants (after pass 196).
BUILDINGS = {"Castle": 175, "Keep": 168, "Outpost": 140, "LinkedWall": 70, "Barracks": 29.8}
SIEGE = ["Catapult", "Ballista", "Trebuchet", "BatteringRam", "Swordsman", "Knight"]


def building_hit(u):
    return (u["AttackDamage"] + (u.get("BonusDamage") or {}).get("Building", 0)) * u.get("BuildingDamageMultiplier", 1)


def building_table(units):
    print("| Unit | Cost | Dmg/hit vs building | DPS vs building | per 100g | " + " | ".join(f"s to kill {b} ({h})" for b, h in BUILDINGS.items()) + " |")
    print("|---" * (5 + len(BUILDINGS)) + "|")
    for uid in SIEGE:
        u = units[uid]; h = building_hit(u); d = h / u["AttackCooldown"]
        kills = " | ".join(fmt(math.ceil(hp / h - 1e-9) * u["AttackCooldown"], 0) for hp in BUILDINGS.values())
        print(f"| {uid} | {u['GoldCost']} | {fmt(h)} | {fmt(d)} | {fmt(100 * d / u['GoldCost'])} | {kills} |")


def main():
    before, after = merged({}), merged(CHANGES)
    for name, units in (("Before (main 01c1557)", before), ("After this pass", after)):
        print(f"\n## {name}\n")
        stat_table(units, [u for u in units if not units[u].get("Naval")])
    print("\n### Ships (unchanged)\n")
    stat_table(after, [u for u in after if after[u].get("Naval")])
    print("\n## Counter checks: equal-gold fight edge (>1 = first unit wins)\n")
    print("| Matchup | Before | After | Should win |")
    print("|---|---|---|---|")
    for a, b in TRIANGLE:
        print(f"| {a} vs {b} | {fmt(edge(before[a], before[b]))} | {fmt(edge(after[a], after[b]))} | {a} |")
    for name, units in (("before", before), ("after", after)):
        print(f"\n## Siege and melee against buildings, {name} (research and SiegeEngineering left out)\n")
        building_table(units)
    matrix(after, LAND, ttk, "## Time to kill one target, seconds, after this pass (one attacker)")
    matrix(after, LAND, edge, "## Equal-gold edge matrix, after this pass (>1 = row wins; range and splash ignored)")


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    main()
