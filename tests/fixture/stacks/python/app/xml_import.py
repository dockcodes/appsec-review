from lxml import etree


def parse_invoice(data):
    return etree.fromstring(data)
