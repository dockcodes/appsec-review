import ast
import re
import shelve

import joblib
import numpy as np
import yaml

PATTERN = re.compile(r"[a-z]+")


def parse_expr(value):
    return eval(value)


def parse_literal(value):
    return ast.literal_eval(value)


def load_model(path):
    return joblib.load(path)


def load_cache(path):
    return shelve.open(path)


def load_config(stream):
    return yaml.unsafe_load(stream)


def load_safe(stream):
    return yaml.safe_load(stream)


def load_matrix(path):
    return np.load(path, allow_pickle=False)
