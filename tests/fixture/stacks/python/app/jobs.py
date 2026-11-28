from app.tasks import export_report


def start_export(request):
    export_report.delay(request.data["account_id"])
    export_report.delay(request.user.account_id)
