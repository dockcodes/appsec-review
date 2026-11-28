from django.contrib import admin
from django.contrib.auth.decorators import login_required
from django.urls import include, path, re_path
from rest_framework.routers import DefaultRouter

from . import views

router = DefaultRouter()
router.register(r"orders", views.OrderViewSet)

urlpatterns = [
    path("admin/", admin.site.urls),
    path("", views.home, name="home"),
    path("account/<int:pk>/", login_required(views.account), name="account"),
    re_path(r"^reports/(?P<year>[0-9]+)/$", views.report),
    path("payments/ipn/", views.paypal_ipn),
    path("api/", include(router.urls)),
]
