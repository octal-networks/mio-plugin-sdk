#!/usr/bin/env python3
# Copyright (c) 2026 Octal Networks, Inc. All rights reserved.
# Author: Robert Saunders
# Version: 1.0.0
#
# Example MIO Plugin: Weather Lookup (Python)
#
# Demonstrates the JSON-RPC stdin/stdout protocol with proxy_request
# for secure API key injection.

import sys
import json


def send(msg):
    """Send a JSON-RPC message to MIO via stdout."""
    print(json.dumps(msg), flush=True)


def proxy_get(rpc_id, url, secret_name, secret_header=None):
    """Ask MIO to make an authenticated HTTP GET request.

    The secret is decrypted by MIO and injected into the specified header.
    This script never sees the raw API key.
    """
    params = {
        "url": url,
        "method": "GET",
        "headers": {"Accept": "application/json"},
        "inject_secret": secret_name,
    }
    if secret_header:
        params["inject_header"] = secret_header

    send({
        "jsonrpc": "2.0",
        "id": rpc_id,
        "method": "proxy_request",
        "params": params,
    })

    line = sys.stdin.readline()
    if not line:
        return {"error": {"message": "No response from MIO"}}
    return json.loads(line)


def handle_execute(msg):
    """Handle the execute method from MIO."""
    params = msg.get("params", {})
    city = params.get("city", "London")
    units = params.get("units", "metric")

    # Build the OpenWeatherMap URL
    url = (
        f"https://api.openweathermap.org/data/2.5/weather"
        f"?q={city}&units={units}&appid=PLACEHOLDER"
    )
    # Note: appid=PLACEHOLDER is overridden by the injected header.
    # We use proxy_request so the real key goes in X-API-Key header.

    resp = proxy_get(2, url, "api_key", "X-API-Key")

    if "error" in resp:
        return {
            "ok": False,
            "data": {},
            "error": resp["error"].get("message", "Proxy request failed"),
        }

    result = resp.get("result", {})
    status = result.get("status", 0)
    body_str = result.get("body", "{}")

    if status != 200:
        return {
            "ok": False,
            "data": {"http_status": status},
            "error": f"Weather API returned HTTP {status}",
        }

    try:
        body = json.loads(body_str)
    except json.JSONDecodeError:
        return {
            "ok": False,
            "data": {},
            "error": "Failed to parse weather API response",
        }

    temp = body.get("main", {}).get("temp", 0)
    humidity = body.get("main", {}).get("humidity", 0)
    condition = "Unknown"
    weather_list = body.get("weather", [])
    if weather_list:
        condition = weather_list[0].get("main", "Unknown")

    return {
        "ok": True,
        "data": {
            "temperature": int(temp),
            "condition": condition,
            "humidity": humidity,
            "city": city,
            "units": units,
        },
    }


def main():
    # Use stderr for debug output (captured by MIO as warnings)
    print(f"Weather plugin started", file=sys.stderr, flush=True)

    for line in sys.stdin:
        line = line.strip()
        if not line:
            continue

        try:
            msg = json.loads(line)
        except json.JSONDecodeError:
            print(f"Invalid JSON: {line[:100]}", file=sys.stderr, flush=True)
            continue

        method = msg.get("method")
        rpc_id = msg.get("id", 1)

        if method == "execute":
            result = handle_execute(msg)
            send({"jsonrpc": "2.0", "id": rpc_id, "result": result})
            break
        else:
            send({
                "jsonrpc": "2.0",
                "id": rpc_id,
                "error": {
                    "code": -32601,
                    "message": f"Unknown method: {method}",
                },
            })
            break


if __name__ == "__main__":
    main()
