import os

import boto3
from flask import Flask, jsonify, request

app = Flask(__name__)
TABLE_NAME = os.environ.get("PROPERTY_TABLE_NAME", "propertylite-properties")
AWS_REGION = os.environ.get("AWS_REGION", "us-east-1")


def property_table():
    return boto3.resource("dynamodb", region_name=AWS_REGION).Table(TABLE_NAME)


def load_properties():
    return property_table().scan(Limit=50).get("Items", [])


@app.route("/health")
def health():
    return jsonify(status="ok", version="1.1")


@app.route("/properties")
def list_properties():
    city = request.args.get("city")
    rows = load_properties()
    if city:
        rows = [r for r in rows if r.get("L_City", "").lower() == city.lower()]
    return jsonify(rows[:50])


@app.route("/properties/<listing_id>")
def get_property(listing_id):
    match = property_table().get_item(Key={"L_ListingID": listing_id}).get("Item")
    if not match:
        return jsonify(error="not found"), 404
    return jsonify(match)


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8080)
