#!/usr/bin/env python3
"""
Build the ITPMS seed files 02 to 05 from real City of Calgary open data.

Written for ENSF 608 Group 12. Uses only the Python standard library.

Inputs
  --gtfs DIR       the unzipped Calgary Transit GTFS feed (routes.txt, stops.txt, trips.txt,
                   stop_times.txt, calendar.txt, calendar_dates.txt)
                   download: https://data.calgary.ca/download/npk7-z3bj/application%2Fzip
  --open-data DIR  data/calgary_open_data (community_boundaries.json from dataset surr-xmvs,
                   census_2019_age_gender.json from dataset vsk6-ghca)
  --out DIR        where the .sql files are written (src/database/seed)

What is real and what is not
  real      : community names, boundaries (area, centre point), 2019 population by age and sex,
              routes, stops (code, name, position), the order of stops on a route, timetables,
              every scheduled departure and arrival time
  estimated : the with/without disability split (City of Calgary 2022 disability rates applied
              to the real counts)
  made up   : actual times, delays, cancellations, passenger counts, vehicles, stop features

Run it again on a newer GTFS feed to refresh the data. The output is the same every time
for the same input (no random numbers, only formulas).
"""

import argparse
import collections
import csv
import datetime as dt
import hashlib
import json
import math
import os

# ---------------------------------------------------------------------------
# Settings
# ---------------------------------------------------------------------------

# Our 12 communities: id in our database, City of Calgary community code, name
COMMUNITIES = [
    (1, "DNC", "Downtown Commercial Core"),
    (2, "BLN", "Beltline"),
    (3, "SSD", "Sunnyside"),
    (4, "BRD", "Bridgeland/Riverside"),
    (5, "VAR", "Varsity"),
    (6, "FLN", "Forest Lawn"),
    (7, "BOW", "Bowness"),
    (8, "TUS", "Tuscany"),
    (9, "SAD", "Saddle Ridge"),
    (10, "EVN", "Evanston"),
    (11, "MAH", "Mahogany"),
    (12, "CNS", "Cornerstone"),
]

# Routes: the 2 busiest routes of each community (weekday stop visits) plus these
ALWAYS_INCLUDE = ["201", "202", "MO", "MP"]  # both CTrain lines, MAX Orange, MAX Purple
ROUTES_PER_COMMUNITY = 2

# Trips: one full week (with Remembrance Day) plus a few upcoming trips
SERVICE_WEEK = [dt.date(2026, 11, 9) + dt.timedelta(days=i) for i in range(7)]
HOLIDAY = dt.date(2026, 11, 11)
UPCOMING_DATE = dt.date(2026, 11, 30)
UPCOMING_ROUTES = ["201", "1", "MO"]

# Disability rates, City of Calgary Disability Population Profile 2022 (Statistics Canada,
# Canadian Survey on Disability 2022), people aged 15+ in Calgary:
#   15 to 64: 21%   65+: 42%   women: 27%   men: 21%   total: 24%
# The survey does not cover children. CHILD_RATE is OUR ASSUMPTION, not survey data.
RATE_BY_AGE = {"0-14": None, "15-24": 0.21, "25-44": 0.21, "45-64": 0.21, "65+": 0.42}
CHILD_RATE = 0.05
SEX_FACTOR = {"Female": 0.27 / 0.24, "Male": 0.21 / 0.24, "Other": 1.0}

AGE_GROUPS = {
    "0-4": "0-14",
    "5-14": "0-14",
    "15-19": "15-24",
    "20-24": "15-24",
    "25-34": "25-44",
    "35-44": "25-44",
    "45-54": "45-64",
    "55-64": "45-64",
    "65-74": "65+",
    "75+": "65+",
}

# Stops used in the incident and inspection stories of 06 get these feature conditions, so
# the features match the story: (stop_code, feature_type_id) -> (quantity, condition, last_updated)
STORY_FEATURES = {
    ("6827", 2): (
        1,
        "Critical",
        "2026-11-06 10:30",
    ),  # 8 Street SW Station elevator, broken
    ("6827", 13): (1, "Fair", "2026-11-06 10:30"),  # its emergency call box, not tested
    ("9816", 14): (
        6,
        "Fair",
        "2026-11-13 14:00",
    ),  # 44th Street SE Station lighting, repaired
    ("9808", 9): (
        1,
        "Good",
        "2026-11-10 13:00",
    ),  # 36th Street SE Station shelter, glass replaced
    ("6815", 15): (2, "Good", "2026-11-14 10:00"),  # Brentwood display, replaced
    ("5027", 1): (
        1,
        "Good",
        "2026-09-25 12:00",
    ),  # Bowness Terminal curb ramp, drain cleared
}

MODE_LOCAL, MODE_BRT, MODE_LRT = 1, 2, 3
CAPACITY = {
    MODE_LRT: (60, 140),
    MODE_BRT: (57, 58),
    MODE_LOCAL: (37, 38),
}  # seats, standing


# ---------------------------------------------------------------------------
# Small helpers
# ---------------------------------------------------------------------------


def q(value):
    """SQL literal: NULL, number, or text in single quotes (quotes doubled)."""
    if value is None:
        return "NULL"
    if isinstance(value, (int, float)):
        return str(value)
    return "'" + str(value).replace("'", "''") + "'"


def h(text, modulo):
    """Stable 'random' number from a text (same text, same number, on every computer)."""
    return int(hashlib.md5(text.encode()).hexdigest()[:8], 16) % modulo


def gtfs_seconds(hhmmss):
    hh, mm, ss = (int(x) for x in hhmmss.split(":"))
    return hh * 3600 + mm * 60 + ss


def read_csv(path):
    with open(path, newline="", encoding="utf-8-sig") as f:
        return list(csv.DictReader(f))


def point_in_ring(x, y, ring):
    inside = False
    for i in range(len(ring)):
        x1, y1 = ring[i]
        x2, y2 = ring[i - 1]
        if (y1 > y) != (y2 > y) and x < (x2 - x1) * (y - y1) / (y2 - y1) + x1:
            inside = not inside
    return inside


def point_in_multipolygon(x, y, multipolygon):
    for polygon in multipolygon:
        if point_in_ring(x, y, polygon[0]) and not any(
            point_in_ring(x, y, hole) for hole in polygon[1:]
        ):
            return True
    return False


def ring_area_and_centroid(ring):
    """Area in m2 and centroid (lon, lat), using a flat projection around the ring.
    Good to well under 1% for areas the size of a community."""
    lat0 = sum(p[1] for p in ring) / len(ring)
    kx = 111320.0 * math.cos(math.radians(lat0))
    ky = 110540.0
    pts = [(p[0] * kx, p[1] * ky) for p in ring]
    a = cx = cy = 0.0
    for i in range(len(pts)):
        x1, y1 = pts[i - 1]
        x2, y2 = pts[i]
        cross = x1 * y2 - x2 * y1
        a += cross
        cx += (x1 + x2) * cross
        cy += (y1 + y2) * cross
    a /= 2.0
    if a == 0:
        return 0.0, ring[0]
    return abs(a), (cx / (6 * a) / kx, cy / (6 * a) / ky)


def header(number, title, tables, needs, notes):
    lines = [
        f"-- Seed file {number}: {title}",
        f"-- Tables : {tables}",
        f"-- Needs  : {needs}",
        "-- Made by: src/scripts/build_calgary_seed.py from City of Calgary open data.",
        "--          Do not edit this file by hand; change the script and run it again.",
        "-- Licence: Contains information licensed under the Open Government Licence - City of Calgary.",
    ]
    lines += ["--" + ("  " + n if n else "") for n in notes]
    return "\n".join(lines) + "\nBEGIN;\n\n"


def guard(file_label, needs_table, own_tables):
    checks = " OR ".join(f"EXISTS (SELECT 1 FROM public.{t})" for t in own_tables)
    return f"""DO $$
BEGIN
    IF to_regclass('public.community_stop') IS NULL THEN
        RAISE EXCEPTION 'The seed files are written for schema version 4 (table community_stop). Run V002, V003 and V004 first.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.{needs_table}) THEN
        RAISE EXCEPTION '{file_label}: run the seed file before it first ({needs_table} is empty).';
    END IF;
    IF {checks} THEN
        RAISE EXCEPTION '{file_label}: its tables already have rows. The seed files only load into empty tables.';
    END IF;
END $$;

"""


def insert(table, columns, rows, overriding=False, per_statement=1000):
    """INSERT ... VALUES in chunks, one row per line."""
    out = []
    for start in range(0, len(rows), per_statement):
        chunk = rows[start : start + per_statement]
        out.append(
            f'INSERT INTO public.{table} ({", ".join(columns)})\n'
            + ("OVERRIDING SYSTEM VALUE\n" if overriding else "")
            + "VALUES "
            + ",\n       ".join("(" + ", ".join(q(v) for v in r) + ")" for r in chunk)
            + ";\n\n"
        )
    return "".join(out)


def setval(table, column):
    return (
        f"SELECT setval(pg_get_serial_sequence('public.{table}', '{column}'), "
        f"(SELECT max({column}) FROM public.{table}));\n"
    )


# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------


def main():
    ap = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    ap.add_argument("--gtfs", required=True)
    ap.add_argument("--open-data", required=True)
    ap.add_argument("--out", required=True)
    args = ap.parse_args()
    g = lambda name: os.path.join(args.gtfs, name)

    # ----- open data: communities and census -----
    boundaries = {
        b["comm_code"]: b
        for b in json.load(
            open(os.path.join(args.open_data, "community_boundaries.json"))
        )
    }
    census = json.load(
        open(os.path.join(args.open_data, "census_2019_age_gender.json"))
    )

    # ----- GTFS -----
    routes_all = {r["route_id"]: r for r in read_csv(g("routes.txt"))}
    stops_all = {s["stop_id"]: s for s in read_csv(g("stops.txt"))}
    trips_all = {t["trip_id"]: t for t in read_csv(g("trips.txt"))}
    calendar = {c["service_id"]: c for c in read_csv(g("calendar.txt"))}
    exceptions = collections.defaultdict(dict)
    for e in read_csv(g("calendar_dates.txt")):
        exceptions[e["date"]][e["service_id"]] = e["exception_type"]

    # which community each GTFS stop is in
    stop_comm = {}
    for cid, code, _ in COMMUNITIES:
        mp = boundaries[code]["multipolygon"]["coordinates"]
        for sid, s in stops_all.items():
            if point_in_multipolygon(float(s["stop_lon"]), float(s["stop_lat"]), mp):
                stop_comm[sid] = cid

    # stop times of every trip (only what we need: first/last time and the stop list)
    stop_times = collections.defaultdict(list)
    for st in read_csv(g("stop_times.txt")):
        stop_times[st["trip_id"]].append(
            (
                int(st["stop_sequence"]),
                st["stop_id"],
                st["arrival_time"],
                st["departure_time"],
            )
        )
    for v in stop_times.values():
        v.sort()

    def is_weekday_service(service_id):
        return "Weekday" in service_id

    # route choice: busiest routes per community
    visits = collections.defaultdict(collections.Counter)
    for tid, sts in stop_times.items():
        t = trips_all[tid]
        if not is_weekday_service(t["service_id"]):
            continue
        for _, sid, _, _ in sts:
            if sid in stop_comm:
                visits[stop_comm[sid]][t["route_id"]] += 1
    by_short = {r["route_short_name"]: rid for rid, r in routes_all.items()}
    chosen = {by_short[s] for s in ALWAYS_INCLUDE}
    for cid, _, _ in COMMUNITIES:
        chosen |= {rid for rid, _ in visits[cid].most_common(ROUTES_PER_COMMUNITY)}

    def mode_of(r):
        if r["route_type"] == "0":
            return MODE_LRT
        if r["route_long_name"].upper().startswith("MAX"):
            return MODE_BRT
        return MODE_LOCAL

    def sort_key(rid):
        r = routes_all[rid]
        s = r["route_short_name"]
        return (-mode_of(r), int(s) if s.isdigit() else 0, s)

    route_ids = sorted(chosen, key=sort_key)
    route_db = {rid: i + 1 for i, rid in enumerate(route_ids)}

    # stop pattern per route: most common stop list in each direction, out and back
    patterns = {}
    for rid in route_ids:
        per_dir = collections.defaultdict(collections.Counter)
        for tid, t in trips_all.items():
            if (
                t["route_id"] == rid
                and is_weekday_service(t["service_id"])
                and tid in stop_times
            ):
                per_dir[t["direction_id"]][tuple(s[1] for s in stop_times[tid])] += 1
        seq = []
        for d in sorted(per_dir):
            seq += list(max(per_dir[d].items(), key=lambda kv: (kv[1], len(kv[0])))[0])
        patterns[rid] = seq

    used_stop_ids = sorted(
        {s for p in patterns.values() for s in p},
        key=lambda sid: (
            (
                int(stops_all[sid]["stop_code"])
                if stops_all[sid]["stop_code"].isdigit()
                else 10**9
            ),
            stops_all[sid]["stop_code"],
        ),
    )
    stop_db = {sid: i + 1 for i, sid in enumerate(used_stop_ids)}
    stop_modes = collections.defaultdict(set)
    for rid, p in patterns.items():
        for sid in p:
            stop_modes[sid].add(mode_of(routes_all[rid]))

    def stop_type(sid):
        name = stops_all[sid]["stop_name"]
        if MODE_LRT in stop_modes[sid]:
            return "LRT Station"
        if "Terminal" in name:
            return "Transit Terminal"
        if MODE_BRT in stop_modes[sid] and ("MAX" in name or "Station" in name):
            return "BRT Station"
        return "Bus Stop"

    os.makedirs(args.out, exist_ok=True)
    summary = {}

    # =====================================================================
    # 02 communities and demographic
    # =====================================================================
    comm_rows = []
    for cid, code, name in COMMUNITIES:
        b = boundaries[code]
        best_area, best_c, total = 0, None, 0
        for polygon in b["multipolygon"]["coordinates"]:
            area, c = ring_area_and_centroid(polygon[0])
            for hole in polygon[1:]:
                area -= ring_area_and_centroid(hole)[0]
            total += area
            if area > best_area:
                best_area, best_c = area, c
        desc = f"{b['sector'].title()} sector, {b['srg'].lower()} community ({b['comm_structure'].lower()})"
        comm_rows.append(
            (cid, name, desc, round(total, 2), round(best_c[1], 7), round(best_c[0], 7))
        )

    code_to_id = {code: cid for cid, code, _ in COMMUNITIES}
    counts = collections.defaultdict(int)  # (cid, age, sex) -> people
    for r in census:
        cid = code_to_id[r["code"]]
        age = AGE_GROUPS[r["age_range"]]
        counts[(cid, age, "Female")] += int(r.get("females") or 0)
        counts[(cid, age, "Male")] += int(r.get("males") or 0)
        counts[(cid, age, "Other")] += int(r.get("other") or 0)
    demo_rows = []
    for (cid, age, sex), n in sorted(counts.items()):
        base = RATE_BY_AGE[age] if RATE_BY_AGE[age] is not None else CHILD_RATE
        rate = min(base * SEX_FACTOR[sex], 0.95)
        with_d = round(n * rate)
        demo_rows.append((cid, age, sex, "With Disability", with_d))
        demo_rows.append((cid, age, sex, "Without Disability", n - with_d))

    sql = header(
        "02",
        "communities and their population (real City of Calgary data)",
        "community, demographic",
        "01_users.sql",
        [
            "",
            "community  : names, sector and boundaries from the City of Calgary dataset",
            '             "Community District Boundaries" (surr-xmvs). area_m2 and the centre',
            "             point (latitude, longitude) are calculated from the boundary.",
            "demographic: real 2019 Civic Census counts by community, age and gender",
            "             (dataset vsk6-ghca), grouped into our five age groups. The census",
            '             "other" gender column goes into sex = Other.',
            "             The split into With / Without Disability is an ESTIMATE: the real",
            "             count times the Calgary disability rate for that age and sex",
            "             (City of Calgary Disability Population Profile 2022: 21% aged",
            "             15-64, 42% aged 65+, women 27%, men 21%). For ages 0-14 there is no",
            f"             survey data; we assumed {int(CHILD_RATE * 100)}%. Totals per age and sex stay exact.",
        ],
    )
    sql += guard("02_communities", "app_user", ["community"])
    sql += insert(
        "community",
        [
            "community_id",
            "community_name",
            "description",
            "area_m2",
            "latitude",
            "longitude",
        ],
        comm_rows,
        overriding=True,
    )
    sql += insert(
        "demographic",
        ["community_id", "age_group", "sex", "disability_status", "population_count"],
        demo_rows,
    )
    sql += setval("community", "community_id") + "\nCOMMIT;\n"
    open(os.path.join(args.out, "02_communities.sql"), "w").write(sql)
    summary["community"] = len(comm_rows)
    summary["demographic"] = len(demo_rows)

    # =====================================================================
    # 03 network
    # =====================================================================
    route_rows = []
    for rid in route_ids:
        r = routes_all[rid]
        route_rows.append(
            (
                route_db[rid],
                r["route_short_name"],
                r["route_long_name"].strip(),
                "Active",
                mode_of(r),
                1,
            )
        )
    green_line_id = len(route_rows) + 1
    route_rows.append(
        (green_line_id, "GL", "Green Line (planned CTrain)", "Planned", MODE_LRT, 1)
    )

    stop_rows = [
        (
            stop_db[sid],
            stops_all[sid]["stop_code"],
            stops_all[sid]["stop_name"].strip(),
            stop_type(sid),
            round(float(stops_all[sid]["stop_lat"]), 7),
            round(float(stops_all[sid]["stop_lon"]), 7),
        )
        for sid in used_stop_ids
    ]
    rss_rows = [
        (route_db[rid], i + 1, stop_db[sid])
        for rid in route_ids
        for i, sid in enumerate(patterns[rid])
    ]
    cs_rows = sorted(
        (stop_comm[sid], stop_db[sid]) for sid in used_stop_ids if sid in stop_comm
    )

    sql = header(
        "03",
        "the transit network (real Calgary Transit routes and stops)",
        "transport_mode, postal_area, provider, route, stop, route_serves_stop, community_stop",
        "02_communities.sql",
        [
            "",
            f"route            : {len(route_ids)} real routes from the Calgary Transit GTFS feed: the two busiest",
            "                   routes of each of our communities, both CTrain lines, MAX Orange and",
            "                   MAX Purple. Plus the Green Line, a real CTrain project that is only",
            "                   planned, so it has status Planned and no stops.",
            "                   Mode: CTrain = LRT, MAX = BRT, everything else = Local Bus.",
            "                   All real routes are Active (the feed only has running routes).",
            "                   route_number = route_short_name, route_name = route_long_name.",
            "                   For BRT the feed uses letters, for example MO = MAX Orange.",
            "stop             : every stop on those routes, with its real stop code, name and position.",
            '                   stop_type: served by CTrain = LRT Station; name with "Terminal" =',
            "                   Transit Terminal; MAX stop named MAX or Station = BRT Station; else Bus Stop.",
            "route_serves_stop: the usual stop order of the route, first one direction, then the",
            "                   way back (the most common weekday pattern in each direction).",
            "community_stop   : a stop belongs to a community when it lies inside the City's",
            "                   boundary of that community. Stops outside our 12 communities have none.",
            "provider         : Calgary Transit, the only operator in the feed. Name and phone come",
            "                   from the feed; e-mail from calgarytransit.com; street (mailing address",
            "                   PO Box 2100 Station M) and postal code from ab.211.ca.",
            "postal_area      : the postal code of that address.",
        ],
    )
    sql += guard("03_network", "community", ["transport_mode", "route", "stop"])
    sql += insert(
        "transport_mode",
        ["mode_id", "mode_name", "capacity_class"],
        [
            (1, "Local Bus", "Low"),
            (2, "Bus Rapid Transit (BRT)", "Low"),
            (3, "Light Rail Transit (LRT)", "High"),
            (4, "Metro/Subway", "High"),
            (5, "Commuter Rail", "High"),
            (6, "Ferry", "High"),
        ],
        overriding=True,
    )
    sql += insert(
        "postal_area",
        ["postal_code", "city", "province"],
        [("T2P 2M5", "Calgary", "AB")],
    )
    sql += insert(
        "provider",
        [
            "provider_id",
            "provider_name",
            "contact_email",
            "contact_phone",
            "street",
            "postal_code",
        ],
        [
            (
                1,
                "Calgary Transit",
                "TransitContact@calgary.ca",
                "403-262-1000",
                "PO Box 2100 Station M",
                "T2P 2M5",
            )
        ],
        overriding=True,
    )
    sql += insert(
        "route",
        [
            "route_id",
            "route_number",
            "route_name",
            "route_status",
            "mode_id",
            "provider_id",
        ],
        route_rows,
        overriding=True,
    )
    sql += insert(
        "stop",
        ["stop_id", "stop_code", "stop_name", "stop_type", "latitude", "longitude"],
        stop_rows,
        overriding=True,
    )
    sql += insert(
        "route_serves_stop", ["route_id", "stop_sequence", "stop_id"], rss_rows
    )
    sql += insert("community_stop", ["community_id", "stop_id"], cs_rows)
    for t, c in [
        ("transport_mode", "mode_id"),
        ("provider", "provider_id"),
        ("route", "route_id"),
        ("stop", "stop_id"),
    ]:
        sql += setval(t, c)
    sql += "\nCOMMIT;\n"
    open(os.path.join(args.out, "03_network.sql"), "w").write(sql)
    summary.update(
        route=len(route_rows),
        stop=len(stop_rows),
        route_serves_stop=len(rss_rows),
        community_stop=len(cs_rows),
    )

    # =====================================================================
    # 04 schedules, vehicles, trips
    # =====================================================================
    def day_type_of(date):
        if date == HOLIDAY:
            return "Holiday"
        return {5: "Saturday", 6: "Sunday"}.get(date.weekday(), "Weekday")

    def gtfs_day_type(service_id):
        for name in ("Weekday", "Saturday", "Sunday"):
            if name in service_id:
                return name

    def active_services(date):
        ymd = date.strftime("%Y%m%d")
        wd = [
            "monday",
            "tuesday",
            "wednesday",
            "thursday",
            "friday",
            "saturday",
            "sunday",
        ][date.weekday()]
        act = {
            s
            for s, c in calendar.items()
            if c[wd] == "1" and c["start_date"] <= ymd <= c["end_date"]
        }
        for s, kind in exceptions.get(ymd, {}).items():
            if kind == "1":
                act.add(s)
            elif kind == "2":
                act.discard(s)
        return act

    # schedules: route x day type; Holiday uses the Saturday timetable (as on 11 Nov in the feed)
    sched_rows, sched_db = [], {}
    for rid in route_ids:
        for dtype in ("Weekday", "Saturday", "Sunday", "Holiday"):
            src = "Saturday" if dtype == "Holiday" else dtype
            ts = [
                t
                for t in trips_all.values()
                if t["route_id"] == rid
                and t["service_id"] in calendar
                and gtfs_day_type(t["service_id"]) == src
                and not t["service_id"].startswith("2026SE-p")
                and t["trip_id"] in stop_times
            ]
            if not ts:
                continue
            firsts = sorted(gtfs_seconds(stop_times[t["trip_id"]][0][3]) for t in ts)
            lasts = [gtfs_seconds(stop_times[t["trip_id"]][-1][2]) for t in ts]
            d0 = (
                sorted(
                    gtfs_seconds(stop_times[t["trip_id"]][0][3])
                    for t in ts
                    if t["direction_id"] == "0"
                )
                or firsts
            )
            freq = max(1, round((d0[-1] - d0[0]) / 60 / max(len(d0) - 1, 1)))
            start = dt.time(firsts[0] // 3600 % 24, firsts[0] // 60 % 60)
            last = max(lasts)
            end = (
                dt.time(23, 59)
                if last >= 24 * 3600
                else dt.time(last // 3600, last // 60 % 60)
            )
            if dtype == "Holiday":
                eff_start = eff_end = HOLIDAY.isoformat()
            else:
                cals = [calendar[t["service_id"]] for t in ts]
                eff_start = min(c["start_date"] for c in cals)
                eff_end = max(c["end_date"] for c in cals)
                eff_start = f"{eff_start[:4]}-{eff_start[4:6]}-{eff_start[6:]}"
                eff_end = f"{eff_end[:4]}-{eff_end[4:6]}-{eff_end[6:]}"
            sid = len(sched_rows) + 1
            sched_db[(rid, dtype)] = sid
            sched_rows.append(
                (
                    sid,
                    dtype,
                    freq,
                    start.strftime("%H:%M"),
                    end.strftime("%H:%M"),
                    eff_start,
                    eff_end,
                    route_db[rid],
                )
            )

    # vehicles: enough for every block (one vehicle's day of work) of each mode
    blocks = collections.defaultdict(set)  # (day type, mode) -> blocks
    planned = []
    dates = [(d, None) for d in SERVICE_WEEK] + [
        (UPCOMING_DATE, set(by_short[s] for s in UPCOMING_ROUTES))
    ]
    for date, only in dates:
        act = active_services(date)
        for tid, t in trips_all.items():
            if (
                t["route_id"] not in route_db
                or t["service_id"] not in act
                or tid not in stop_times
            ):
                continue
            if only is not None and t["route_id"] not in only:
                continue
            m = mode_of(routes_all[t["route_id"]])
            blocks[(day_type_of(date), m)].add(t["block_id"])
            planned.append((date, tid, m))
    need = collections.Counter()
    for (dtype, m), bs in blocks.items():
        need[m] = max(need[m], len(bs))

    vehicles, pool = [], collections.defaultdict(list)
    fuels_bus = ["Diesel", "Diesel", "CNG", "Hybrid", "Electric"]

    def add_vehicle(
        prefix, number, mode, vtype, fuel, year, status, provider=1, seats=None
    ):
        vid = len(vehicles) + 1
        s, st = seats or CAPACITY[mode]
        vehicles.append(
            (vid, str(number), year, fuel, status, vtype, s, st, provider, mode)
        )
        if status == "In Service" and provider == 1:
            pool[mode].append(vid)

    for i in range(need[MODE_LRT]):
        add_vehicle(
            "LRV",
            2201 + i,
            MODE_LRT,
            "Light Rail Vehicle",
            "Electric",
            2007 + i % 14,
            "In Service",
        )
    for i in range(need[MODE_BRT]):
        add_vehicle(
            "ART",
            9001 + i,
            MODE_BRT,
            "Articulated Bus",
            ["Hybrid", "Diesel", "Diesel"][i % 3],
            2015 + i % 9,
            "In Service",
        )
    for i in range(need[MODE_LOCAL]):
        add_vehicle(
            "BUS",
            8001 + i,
            MODE_LOCAL,
            "Standard Bus",
            fuels_bus[i % 5],
            2012 + i % 13,
            "In Service",
        )
    # spares that are not in service right now
    add_vehicle(
        "LRV", 2190, MODE_LRT, "Light Rail Vehicle", "Electric", 2001, "Retired"
    )
    add_vehicle(
        "LRV",
        2191,
        MODE_LRT,
        "Light Rail Vehicle",
        "Electric",
        2017,
        "Under Maintenance",
    )
    add_vehicle(
        "ART", 8990, MODE_BRT, "Articulated Bus", "Diesel", 2014, "Out of Service"
    )
    add_vehicle("BUS", 7001, MODE_LOCAL, "Standard Bus", "Diesel", 2009, "Retired")
    add_vehicle(
        "BUS", 7990, MODE_LOCAL, "Standard Bus", "Electric", 2023, "Under Maintenance"
    )
    add_vehicle("BUS", 7991, MODE_LOCAL, "Standard Bus", "CNG", 2021, "Out of Service")

    block_vehicle = {}
    for (dtype, m), bs in blocks.items():
        for i, b in enumerate(sorted(bs)):
            block_vehicle[(dtype, m, b)] = pool[m][i]

    planned.sort(
        key=lambda p: (
            p[0],
            gtfs_seconds(stop_times[p[1]][0][3]),
            route_db[trips_all[p[1]]["route_id"]],
            p[1],
        )
    )
    last_sunday = SERVICE_WEEK[-1]
    in_progress = max(
        (
            p
            for p in planned
            if p[0] == last_sunday and trips_all[p[1]]["route_id"] == by_short["201"]
        ),
        key=lambda p: gtfs_seconds(stop_times[p[1]][0][3]),
    )
    trip_rows = []
    for n, (date, tid, m) in enumerate(planned, start=1):
        t = trips_all[tid]
        dtype = day_type_of(date)
        sts = stop_times[tid]
        dep_s, arr_s = gtfs_seconds(sts[0][3]), gtfs_seconds(sts[-1][2])
        midnight = dt.datetime.combine(date, dt.time())
        sched_dep = midnight + dt.timedelta(seconds=dep_s)
        sched_arr = midnight + dt.timedelta(seconds=arr_s)
        if sched_arr <= sched_dep:
            sched_arr = sched_dep + dt.timedelta(minutes=1)
        duration_min = (sched_arr - sched_dep).seconds // 60
        if date == UPCOMING_DATE:
            status = "Scheduled"
        elif (date, tid) == in_progress[:2]:
            status = "In Progress"
        elif n % 61 == 0:
            status = "Cancelled"
        else:
            status = "Completed"
        hour = dep_s / 3600
        peak = 7 <= hour < 9 or 15.5 <= hour < 18
        dep_delay = (n * 7) % 5 - 1
        run_delay = (
            (n * 13) % 11
            - 3
            + (4 if peak and dtype == "Weekday" else 0)
            + (15 if n % 37 == 0 else 0)
        )
        if m == MODE_LRT:
            run_delay //= 2
        run_delay = max(run_delay, -(duration_min - 1))
        vehicle = block_vehicle[(dtype, m, t["block_id"])]
        act_dep = act_arr = pax = None
        veh = None
        if status in ("Completed", "In Progress"):
            act_dep = sched_dep + dt.timedelta(minutes=dep_delay)
            veh = vehicle
        if status == "Completed":
            act_arr = sched_arr + dt.timedelta(minutes=dep_delay + run_delay)
            seats, standing = CAPACITY[m]

            #  cap at vehicle capacity: the load factor can reach 1.0115 at weekday peak (0.85 × 1.0 × 1.19)
            cap = seats + standing
            load = (
                0.85
                if peak
                else 0.45 if 9 <= hour < 15.5 else 0.3 if 18 <= hour < 22 else 0.12
            )
            load *= {"Weekday": 1.0, "Saturday": 0.6, "Sunday": 0.45, "Holiday": 0.4}[
                dtype
            ]
            load *= 0.8 + (n * 31 % 40) / 100.0
            pax = (
                None
                if n % 53 == 0
                else 0 if n % 71 == 0 else min(round(cap * load), cap)
            )
        if status == "Cancelled" and n % 2 == 0:
            act_dep = sched_dep + dt.timedelta(minutes=dep_delay)
            veh = vehicle
        if status == "Scheduled" and n % 2 == 1:
            veh = vehicle
        fmt = lambda x: None if x is None else x.strftime("%Y-%m-%d %H:%M:%S")
        trip_rows.append(
            (
                n,
                date.isoformat(),
                status,
                fmt(sched_dep),
                fmt(sched_arr),
                fmt(act_dep),
                fmt(act_arr),
                pax,
                sched_db[(t["route_id"], dtype)],
                veh,
            )
        )

    sql = header(
        "04",
        "schedules, vehicles and trips (real timetable, made-up operations)",
        "schedule, vehicle, trip",
        "03_network.sql",
        [
            "",
            "schedule: one per route and day type, from the real feed. Holiday (Remembrance Day,",
            "          11 Nov 2026) uses the Saturday timetable, as the feed does. frequency = the",
            "          average minutes between departures in one direction. A last trip after",
            "          midnight is shown as end_time 23:59.",
            f"trip    : every real scheduled trip of our routes from {SERVICE_WEEK[0]} to {SERVICE_WEEK[-1]},",
            f'          plus the trips of routes {", ".join(UPCOMING_ROUTES)} on {UPCOMING_DATE} (still Scheduled).',
            "          scheduled_departure / scheduled_arrival are REAL (first and last stop).",
            "          Actual times, delays, cancellations (every 61st trip) and passenger",
            "          counts are MADE UP with formulas, because Calgary Transit does not publish them.",
            'vehicle : MADE UP. One vehicle per "block" (a vehicle\'s day of work in the feed),',
            "          so no vehicle is ever on two trips at the same time. Fleet numbers are not real.",
        ],
    )
    sql += guard("04_service", "route", ["schedule", "vehicle", "trip"])
    sql += insert(
        "schedule",
        [
            "schedule_id",
            "day_type",
            "frequency",
            "start_time",
            "end_time",
            "effective_start",
            "effective_end",
            "route_id",
        ],
        sched_rows,
        overriding=True,
    )
    sql += insert(
        "vehicle",
        [
            "vehicle_id",
            "fleet_number",
            "model_year",
            "fuel_type",
            "vehicle_status",
            "vehicle_type",
            "seating_capacity",
            "standing_capacity",
            "provider_id",
            "mode_id",
        ],
        vehicles,
        overriding=True,
    )
    sql += insert(
        "trip",
        [
            "trip_id",
            "service_date",
            "trip_status",
            "scheduled_departure",
            "scheduled_arrival",
            "actual_departure",
            "actual_arrival",
            "passenger_count",
            "schedule_id",
            "vehicle_id",
        ],
        trip_rows,
        overriding=True,
    )
    for t, c in [
        ("schedule", "schedule_id"),
        ("vehicle", "vehicle_id"),
        ("trip", "trip_id"),
    ]:
        sql += setval(t, c)
    sql += "\nCOMMIT;\n"
    open(os.path.join(args.out, "04_service.sql"), "w").write(sql)
    summary.update(schedule=len(sched_rows), vehicle=len(vehicles), trip=len(trip_rows))

    # =====================================================================
    # 05 features (made up, rule based)
    # =====================================================================
    feature_types = [
        (1, "Wheelchair Ramp", "Accessibility", "BOTH"),
        (2, "Elevator", "Accessibility", "STOP"),
        (3, "Tactile Paving", "Accessibility", "STOP"),
        (4, "Audio Announcements", "Accessibility", "BOTH"),
        (5, "Low-Floor Boarding", "Accessibility", "VEHICLE"),
        (6, "Priority Seating", "Accessibility", "VEHICLE"),
        (7, "Kneeling Suspension", "Accessibility", "VEHICLE"),
        (8, "Braille Signage", "Accessibility", "STOP"),
        (9, "Heated Shelter", "Comfort", "STOP"),
        (10, "Bench", "Comfort", "STOP"),
        (11, "Air Conditioning", "Comfort", "VEHICLE"),
        (12, "Security Camera", "Safety", "BOTH"),
        (13, "Emergency Call Box", "Safety", "STOP"),
        (14, "Platform Lighting", "Safety", "STOP"),
        (15, "Real-Time Arrival Display", "Information", "STOP"),
        (16, "Onboard Wi-Fi", "Information", "VEHICLE"),
    ]

    vf_rows = []
    for v in vehicles:
        vid, _, year, fuel, status, vtype, *_ = v
        if vtype == "Light Rail Vehicle":
            f = [1, 4, 5, 6, 12] + ([11] if year >= 2016 else [])
        elif vtype == "Minibus":
            f = [1, 6]
        elif year < 2010:
            f = [6]
        else:
            f = (
                [1, 5, 6, 7]
                + ([12] if year >= 2016 else [])
                + ([4, 11, 16] if fuel == "Electric" else [])
            )
        vf_rows += [(vid, x) for x in f]

    def condition(key):
        r = h(key, 100)
        return (
            "Good"
            if r < 60
            else (
                "Fair"
                if r < 85
                else "Poor" if r < 95 else "Critical" if r < 97 else None
            )
        )

    def updated(key):
        d = dt.date(2026, 3, 1) + dt.timedelta(days=h(key + "date", 250))
        return f"{d.isoformat()} {8 + h(key, 9):02d}:00"

    sf_rows = []
    for sid in used_stop_ids:
        code = stops_all[sid]["stop_code"]
        st = stop_type(sid)
        r = h(code, 100)
        if st == "LRT Station":
            feats = [
                (1, 1),
                (3, 1),
                (14, 4 + r % 5),
                (12, 2 + r % 4),
                (15, 1 + r % 2),
                (13, 1),
                (8, 1),
                (4, 1),
            ]
            if r < 35:
                feats.append((2, 1 + r % 2))
        elif st == "Transit Terminal":
            feats = [(9, 2), (10, 3), (15, 2), (14, 4), (12, 2), (13, 1), (1, 1)]
        elif st == "BRT Station":
            feats = [(9, 1), (10, 1), (15, 1), (14, 2), (12, 1), (1, 1)]
        else:
            feats = []
            if r < 10:
                feats.append((9, 1))
            if 10 <= r < 40:
                feats.append((10, 1))
            if r < 8 or 60 <= r < 65:
                feats.append((15, 1))
            if 40 <= r < 50:
                feats.append((3, 1))
        feats = dict(feats)
        for (story_code, fid), (qty, _, _) in STORY_FEATURES.items():
            if story_code == code:
                feats[fid] = qty
        for fid, qty in sorted(feats.items()):
            key = f"{code}-{fid}"
            if (code, fid) in STORY_FEATURES:
                _, cond, when = STORY_FEATURES[(code, fid)]
            else:
                cond, when = condition(key), updated(key)
            sf_rows.append((stop_db[sid], fid, qty, cond, when))

    sql = header(
        "05",
        "features of stops and vehicles (made up, rule based)",
        "feature_type, vehicle_feature, stop_feature",
        "04_service.sql",
        [
            "",
            "The City does not publish which features each stop has, so these are MADE UP",
            "with fixed rules: CTrain platforms get ramps, tactile paving, lighting, cameras,",
            "displays and call boxes (about a third also an elevator), terminals and MAX",
            "stations get shelters and displays, and ordinary bus stops get a bench, a shelter,",
            "a display or nothing. The condition and date come from a hash of the stop code,",
            "so they look random but are the same on every run.",
        ],
    )
    sql += guard("05_features", "vehicle", ["feature_type"])
    sql += insert(
        "feature_type",
        ["feature_type_id", "feature_name", "category", "applies_to"],
        feature_types,
        overriding=True,
    )
    sql += insert("vehicle_feature", ["vehicle_id", "feature_type_id"], vf_rows)
    sql += insert(
        "stop_feature",
        ["stop_id", "feature_type_id", "quantity", "feature_condition", "last_updated"],
        sf_rows,
    )
    sql += setval("feature_type", "feature_type_id") + "\nCOMMIT;\n"
    open(os.path.join(args.out, "05_features.sql"), "w").write(sql)
    summary.update(
        feature_type=len(feature_types),
        vehicle_feature=len(vf_rows),
        stop_feature=len(sf_rows),
    )

    for k, v in summary.items():
        print(f"{k:20s} {v:6d}")
    print(
        "routes:", ", ".join(routes_all[rid]["route_short_name"] for rid in route_ids)
    )


if __name__ == "__main__":
    main()
