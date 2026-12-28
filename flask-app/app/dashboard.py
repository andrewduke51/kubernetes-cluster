"""Private, read-only observability entrypoint; never mounted in the public Flask app."""
from collections import Counter
from datetime import datetime, timedelta, timezone
import ipaddress
import json
import os
from urllib.request import urlopen

from flask import Flask, render_template
from pymongo import MongoClient
from pymongo.errors import PyMongoError

app = Flask(__name__, template_folder="views")
MAX_RECORDS = 5000
FIELDS = {"_id": 0, "time_stamp": 1, "ip_addresses": 1, "request_data.method": 1, "request_data.path": 1}


def aggregate(records, today):
    days = [(today - timedelta(days=offset)).strftime("%m/%d/%y") for offset in range(6, -1, -1)]
    daily = Counter({day: 0 for day in days})
    sources, endpoints, methods = Counter(), Counter(), Counter()
    for record in records:
        raw = record.get("time_stamp")
        if not isinstance(raw, str) or raw[:8] not in daily:
            continue
        daily[raw[:8]] += 1
        source = record.get("ip_addresses", "")
        if isinstance(source, str) and len(source) < 512:
            try:
                sources[str(ipaddress.ip_address(source.split(",")[0].strip()))] += 1
            except ValueError:
                pass
        data = record.get("request_data")
        if not isinstance(data, dict):
            continue
        endpoint = data.get("path")
        method = data.get("method")
        endpoints[endpoint if endpoint in ("/admin", "/config") else "Other"] += 1
        methods[method if method in ("GET", "POST") else "Other"] += 1
    peak = max(daily.values(), default=0) or 1
    return {"days": [(day[:5], count, round(100 * count / peak)) for day, count in daily.items()],
            "week": sum(daily.values()), "unique": len(sources), "sources": sources.most_common(8),
            "endpoints": endpoints.most_common(), "methods": methods.most_common()}


def nelson():
    today = datetime.now(timezone.utc).date()
    with MongoClient(os.environ.get("MONGO_URI", "mongodb://mongo-service.mongo:27017/"),
                     serverSelectionTimeoutMS=2000, connectTimeoutMS=2000, socketTimeoutMS=3000) as client:
        collection = client["ips"]["attacks"]
        total = collection.count_documents({}, maxTimeMS=2000)
        records = list(collection.find({}, FIELDS).sort("_id", -1).limit(MAX_RECORDS).max_time_ms(2500))
    return {**aggregate(records, today), "total": total, "sampled": total > MAX_RECORDS}


def betweenus():
    url = os.environ.get("BETWEENUS_METRICS_URL")
    if not url:
        return None
    try:
        with urlopen(url, timeout=2) as response:
            data = json.loads(response.read(4096))
        names = ("created", "revealed", "unavailable", "backend_errors", "started_at")
        if not isinstance(data, dict) or not all(type(data.get(name)) is int and data[name] >= 0 for name in names):
            return None
        return {name: data[name] for name in names}
    except (OSError, ValueError, TypeError):
        return None


@app.after_request
def security(response):
    response.headers.update({"Cache-Control": "no-store", "Referrer-Policy": "no-referrer",
                             "X-Content-Type-Options": "nosniff", "X-Frame-Options": "DENY",
                             "Content-Security-Policy": "default-src 'none'; style-src 'unsafe-inline'; frame-ancestors 'none'; base-uri 'none'"})
    return response


@app.get("/healthz")
def health():
    return "", 204


@app.get("/dashboard")
@app.get("/dashboard/")
def dashboard():
    try:
        stats = nelson()
    except (PyMongoError, ValueError):
        stats = None
    return render_template("dashboard.html", nelson=stats, betweenus=betweenus(),
                           now=datetime.now(timezone.utc).strftime("%d %b %Y · %H:%M UTC"))
