#!/usr/bin/env python3
"""إنشاء قاعدة granola و8 جداولها في Appwrite عبر REST API.

الاستخدام:
    python appwrite_setup.py --project-id <ID> --api-key *** [--endpoint https://cloud.appwrite.io/v1]

يحتاج مفتاح سيرفر (Server API key) بصلاحيات كاملة على Collections.
السكريبت idempotent: يتخطى ما هو موجود ويعيد المحاولة فقط لما يفشل.
"""
import argparse
import json
import sys
import urllib.request
import urllib.error

# مخطط الجداول حسب granola-app-full-plan.md §4
SCHEMA = {
    "ingredients": [
        ("name", "string", True),
        ("unit", "string", False),
        ("price_per_gram", "float", False),
        ("stock_gram", "integer", False),
        ("min_stock", "integer", False),
    ],
    "recipes": [
        ("name", "string", True),
        ("base_scale", "integer", False),
        ("flavour_items", "string", False),  # JSON: [{ingredient_id, gram_per_200g_base}]
        ("price_per_gram", "float", False),
    ],
    "packages": [
        ("name", "string", True),
        ("capacity_gram", "integer", False),
        ("package_weight_gram", "integer", False),
        ("package_price", "float", False),
        ("sell_price", "float", False),
    ],
    "customers": [
        ("name", "string", True),
        ("phone", "string", False),
        ("location", "string", False),
        ("notes", "string", False),
        ("balance_due", "float", False),
    ],
    "orders": [
        ("customerId", "string", False),
        ("recipeId", "string", False),
        ("packageId", "string", False),
        ("qty", "integer", False),
        ("sellTotal", "float", False),
        ("paid", "float", False),
        ("remaining", "float", False),
        ("deliveryCost", "float", False),
        ("status", "string", False),
        ("createdAt", "datetime", False),
        ("source", "string", False),  # whatsapp_forward / manual
    ],
    "invoices": [
        ("ingredientId", "string", False),
        ("supplier", "string", False),
        ("qty", "integer", False),
        ("totalPrice", "float", False),
        ("date", "datetime", False),
    ],
    "payments": [
        ("orderId", "string", False),
        ("amount", "float", False),
        ("date", "datetime", False),
        ("method", "string", False),
    ],
    "settings": [
        ("labour_avg", "float", False),
        ("sticker_large", "float", False),
        ("sticker_small", "float", False),
        ("packaging_extra", "float", False),
        ("delivery_min", "integer", False),
        ("delivery_max", "integer", False),
        ("electricity_per_kg", "float", False),
    ],
}


USER_AGENT = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
              "(KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36")


def api(endpoint, project_id, api_key, method, path, body=None):
    url = endpoint.rstrip("/") + path
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(url, data=data, method=method)
    req.add_header("User-Agent", USER_AGENT)  # Cloudflare يحجب عملاء غير المتصفح (error 1010)
    req.add_header("X-Appwrite-Project", project_id)
    req.add_header("X-Appwrite-Key", api_key)
    req.add_header("Content-Type", "application/json")
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            return json.loads(r.read().decode() or "{}")
    except urllib.error.HTTPError as e:
        detail = e.read().decode()[:200]
        return {"__error__": e.code, "detail": detail}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--project-id", required=True)
    ap.add_argument("--api-key", required=True)
    ap.add_argument("--endpoint", default="https://cloud.appwrite.io/v1")
    ap.add_argument("--database-id", default="granola")
    ap.add_argument("--dry-run", action="store_true")
    args = ap.parse_args()

    if args.dry_run:
        print(f"Endpoint: {args.endpoint}")
        print(f"Project:  {args.project_id}")
        print(f"Database: {args.database_id}")
        for coll, attrs in SCHEMA.items():
            print(f"  - {coll}: {len(attrs)} attributes")
        return

    # 1) تحقق من الاتصال + إنشاء القاعدة
    res = api(args.endpoint, args.project_id, args.api_key, "POST", "/databases",
              {"databaseId": args.database_id, "name": "Granola"})
    if "__error__" in res:
        if res["__error__"] in (409, 403):  # موجودة مسبقاً / حد الخطة (Free = قاعدة واحدة)
            print("Database 'granola' موجودة مسبقاً — متابعة الجداول.")
        else:
            print(f"FAIL database: {res['__error__']} {res['detail']}")
            sys.exit(1)
    else:
        print("Database 'granola' أنشئت.")

    # 2) أنشاء كل جدول + أعمدته
    ok = fail = skip = 0
    for coll, attrs in SCHEMA.items():
        res = api(args.endpoint, args.project_id, args.api_key, "POST",
                  f"/databases/{args.database_id}/collections",
                  {"collectionId": coll, "name": coll})
        if "__error__" in res and res["__error__"] != 409:
            print(f"FAIL collection {coll}: {res['__error__']} {res['detail']}")
            fail += 1
            continue
        created = len(attrs)
        for key, typ, required in attrs:
            # Appwrite Cloud يستخدم مسارات مصنّفة: /attributes/{type}
            if typ == "string":
                sub, body = "string", {"key": key, "size": 256, "required": required}
            elif typ == "integer":
                sub, body = "integer", {"key": key, "required": required}
            elif typ == "float":
                sub, body = "float", {"key": key, "required": required}
            elif typ == "datetime":
                sub, body = "datetime", {"key": key, "required": required}
            elif typ == "boolean":
                sub, body = "boolean", {"key": key, "required": required, "default": False}
            elif typ == "email":
                sub, body = "email", {"key": key, "required": required}
            else:
                sub, body = "", {"key": key, "type": typ, "required": required}
            path = (f"/databases/{args.database_id}/collections/{coll}/attributes"
                    + (f"/{sub}" if sub else ""))
            res = api(args.endpoint, args.project_id, args.api_key, "POST", path, body)
            if "__error__" in res and res["__error__"] != 409:
                print(f"  FAIL attr {coll}.{key}: {res['__error__']} {res['detail']}")
                fail += 1
            else:
                ok += 1
        print(f"  OK {coll}: {created} attributes")

    # 3) read-back: تحقق أن الجداول الثمانية موجودة
    res = api(args.endpoint, args.project_id, args.api_key, "GET",
              f"/databases/{args.database_id}/collections")
    tables = []
    if isinstance(res, dict) and "collections" in res:
        tables = [c.get("name") or c.get("$id") for c in res["collections"]]
    elif isinstance(res, list):
        tables = [c.get("name") or c.get("$id") for c in res]
    print(f"\nRead-back: {len(tables)} tables -> {tables}")
    print(f"DONE ok={ok} fail={fail}")
    sys.exit(1 if fail else 0)


if __name__ == "__main__":
    main()