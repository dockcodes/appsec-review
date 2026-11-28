from defusedxml import ElementTree as ET


def parse_invoice(data):
    return ET.fromstring(data)
