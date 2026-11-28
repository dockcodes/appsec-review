from flask import Blueprint
from flask_login import login_required

bp = Blueprint("billing", __name__, url_prefix="/billing")


@bp.route("/invoices/<int:invoice_id>", methods=["GET", "POST"])
@login_required
def invoice(invoice_id):
    return ""


@bp.route("/health")
def health():
    return "ok"
