import requests


def fetch_preview(url):
    return requests.get(url, timeout=5)


def fetch_rates():
    return requests.get("https://api.example.com/v1/rates", timeout=5)
